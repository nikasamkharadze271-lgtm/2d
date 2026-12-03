extends RefCounted
## Real ads through the Poing Studios "AdMob" Godot plugin (Android / iOS).
## The plugin's classes are looked up at runtime so this file also parses in
## projects where the plugin isn't installed (then ads_test.gd is used).

const Cfg = preload("res://scripts/store/store_config.gd")

var shop
var _c := {}                 # plugin class name -> script
var _interstitial = null
var _rewarded = null
var _loading_inter := false
var _loading_reward := false
var _retry_inter := 0.0
var _retry_reward := 0.0
var _reward_earned := false
var _on_close: Callable


static func available() -> bool:
	if not (OS.get_name() == "Android" or OS.get_name() == "iOS"):
		return false
	return Shop.global_class("MobileAds") != null and Shop.global_class("RewardedAdLoader") != null


func is_real() -> bool:
	return true


func setup(s) -> void:
	shop = s
	for n in ["MobileAds", "AdRequest", "InterstitialAdLoader", "RewardedAdLoader",
			"InterstitialAdLoadCallback", "RewardedAdLoadCallback",
			"FullScreenContentCallback", "OnUserEarnedRewardListener", "OnInitializationCompleteListener"]:
		_c[n] = Shop.global_class(n)
	var done := func(_status) -> void:
		_load_interstitial()
		_load_rewarded()
	if _c["OnInitializationCompleteListener"] != null:
		var l = _c["OnInitializationCompleteListener"].new()
		l.on_initialization_complete = done
		_c["MobileAds"].initialize(l)
	else:
		_c["MobileAds"].initialize()
		done.call(null)


func tick(dt: float) -> void:
	# Retry failed loads with a small back-off.
	if _interstitial == null and not _loading_inter:
		_retry_inter -= dt
		if _retry_inter <= 0.0:
			_load_interstitial()
	if _rewarded == null and not _loading_reward:
		_retry_reward -= dt
		if _retry_reward <= 0.0:
			_load_rewarded()


func _unit(kind: String) -> String:
	var ios := OS.get_name() == "iOS"
	if kind == "rewarded":
		return Cfg.ADMOB_REWARDED_IOS if ios else Cfg.ADMOB_REWARDED_ANDROID
	return Cfg.ADMOB_INTERSTITIAL_IOS if ios else Cfg.ADMOB_INTERSTITIAL_ANDROID


func _close_callback():
	var fs = _c["FullScreenContentCallback"].new()
	fs.on_ad_dismissed_full_screen_content = func() -> void:
		_finish()
	fs.on_ad_failed_to_show_full_screen_content = func(_err) -> void:
		_finish()
	return fs


func _finish() -> void:
	var cb := _on_close
	_on_close = Callable()
	if cb.is_valid():
		cb.call(_reward_earned)
	_reward_earned = false


# ------------------------------------------------------------ interstitial

func _load_interstitial() -> void:
	if not shop.ads_allowed():
		return
	_loading_inter = true
	var cb = _c["InterstitialAdLoadCallback"].new()
	cb.on_ad_loaded = func(ad) -> void:
		_loading_inter = false
		_interstitial = ad
	cb.on_ad_failed_to_load = func(_err) -> void:
		_loading_inter = false
		_retry_inter = 30.0
	_c["InterstitialAdLoader"].new().load(_unit("interstitial"), _c["AdRequest"].new(), cb)


func interstitial_ready() -> bool:
	return _interstitial != null


## cb(_unused: bool) runs when the ad is closed.
func show_interstitial(cb: Callable) -> void:
	if _interstitial == null:
		cb.call(false)
		return
	var ad = _interstitial
	_interstitial = null
	_on_close = func(_x) -> void:
		ad.destroy()
		cb.call(false)
		_load_interstitial()
	ad.full_screen_content_callback = _close_callback()
	ad.show()


# ---------------------------------------------------------------- rewarded

func _load_rewarded() -> void:
	_loading_reward = true
	var cb = _c["RewardedAdLoadCallback"].new()
	cb.on_ad_loaded = func(ad) -> void:
		_loading_reward = false
		_rewarded = ad
	cb.on_ad_failed_to_load = func(_err) -> void:
		_loading_reward = false
		_retry_reward = 20.0
	_c["RewardedAdLoader"].new().load(_unit("rewarded"), _c["AdRequest"].new(), cb)


func rewarded_ready() -> bool:
	return _rewarded != null


## cb(earned: bool) runs when the ad is closed; earned = watched to the end.
func show_rewarded(cb: Callable) -> void:
	if _rewarded == null:
		cb.call(false)
		return
	var ad = _rewarded
	_rewarded = null
	_reward_earned = false
	_on_close = func(earned: bool) -> void:
		ad.destroy()
		cb.call(earned)
		_load_rewarded()
	ad.full_screen_content_callback = _close_callback()
	var listener = _c["OnUserEarnedRewardListener"].new()
	listener.on_user_earned_reward = func(_item) -> void:
		_reward_earned = true
	ad.show(listener)
