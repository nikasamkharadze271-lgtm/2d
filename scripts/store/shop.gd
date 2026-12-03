extends Node
## Autoload "Shop": shard wallet (soft currency, called gems in code), owned items, real-money purchases and ads.
## Picks the real Google Play / AdMob backends when their plugins are
## installed and running on a device, otherwise the test backends.

signal changed
signal message(text: String, col: Color)
## Test backends ask the store view to show a fake ad / purchase dialog.
signal test_ad_requested(kind: String, cb: Callable)
signal test_purchase_requested(product: Dictionary, price: String, cb: Callable)

const Cfg = preload("res://scripts/store/store_config.gd")
const SAVE_PATH := "user://shop.cfg"

var gems := 0
var owned := {}              # "remove_ads", "trail_<id>" -> true
var equipped_trail := "none"
var granted_tokens := {}     # purchase tokens already granted (prevents double grants)
var free_ads_day := ""
var free_ads_used := 0
var runs_since_interstitial := 0
var runs_total := 0
var last_interstitial_t := -1000.0

var ads
var billing
var busy := false            # an ad or purchase flow is on screen
var _testing := false        # suppresses automatic interstitials in bot runs
var _no_save := false        # bot runs never read or write user://shop.cfg


static func global_class(class_name_str: String):
	for c in ProjectSettings.get_global_class_list():
		if c.get("class", "") == class_name_str:
			return load(c["path"])
	return null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# --bot = automated test run: never touch the player's real save file.
	_testing = OS.get_cmdline_user_args().has("--bot")
	_no_save = _testing
	if not _no_save:
		_load()
	owned["trail_none"] = true
	var AdsAdmob = load("res://scripts/store/ads_admob.gd")
	var BillingPlay = load("res://scripts/store/billing_play.gd")
	ads = AdsAdmob.new() if AdsAdmob.available() else load("res://scripts/store/ads_test.gd").new()
	billing = BillingPlay.new() if BillingPlay.available() else load("res://scripts/store/billing_test.gd").new()
	ads.setup(self)
	billing.setup(self)


func _process(delta: float) -> void:
	ads.tick(delta)


func is_test_mode() -> bool:
	return not ads.is_real() or not billing.is_real()


func notify(text: String, col := Color("dfe6f2")) -> void:
	message.emit(text, col)


# ---------------------------------------------------------------- catalog

func product(id: String) -> Dictionary:
	for p in Cfg.PRODUCTS:
		if p["id"] == id:
			return p
	return {}


func price_of(id: String) -> String:
	var p: String = billing.price_of(id)
	return p if p != "" else "..."


func is_owned_product(id: String) -> bool:
	var p := product(id)
	if p.is_empty() or p["kind"] != "non_consumable":
		return false
	for g in p["grants"]:
		if not owned.has(g):
			return false
	return true


func ads_allowed() -> bool:
	return not owned.has("remove_ads")


# -------------------------------------------------------------- purchases

func buy(id: String) -> void:
	if busy or is_owned_product(id):
		return
	busy = true
	billing.purchase(id)


func restore_purchases() -> void:
	billing.restore()


func grant_purchase(id: String, token: String) -> void:
	busy = false
	if token != "" and granted_tokens.has(token):
		return  # already delivered (e.g. restore after a crash)
	var p := product(id)
	if p.is_empty():
		return
	var gained: int = p.get("gems", 0)
	var was_owned := is_owned_product(id)
	if p["kind"] == "non_consumable" and was_owned:
		gained = 0
	gems += gained
	for g in p["grants"]:
		owned[g] = true
	if token != "":
		granted_tokens[token] = true
	_save()
	changed.emit()
	if not was_owned:
		var extra := ("  +%d shards" % gained) if gained > 0 else ""
		notify("Thank you!  %s unlocked%s" % [p["title"], extra], Color("f4ce55"))


func purchase_failed(_id: String, why: String) -> void:
	busy = false
	notify(why, Color("ff8a95"))


func purchase_cancelled() -> void:
	busy = false


func purchase_pending(id: String) -> void:
	busy = false
	notify("%s: payment pending. It unlocks once it clears." % product(id).get("title", id), Color("8fd3ff"))


# ------------------------------------------------------------- gems/trails

func trail_info(id: String) -> Dictionary:
	for t in Cfg.TRAILS:
		if t["id"] == id:
			return t
	return {}


func has_trail(id: String) -> bool:
	return owned.has("trail_" + id)


func buy_trail(id: String) -> bool:
	var t := trail_info(id)
	if t.is_empty() or has_trail(id) or t["cost"] < 0 or gems < t["cost"]:
		return false
	gems -= t["cost"]
	owned["trail_" + id] = true
	equipped_trail = id
	_save()
	changed.emit()
	return true


func equip_trail(id: String) -> void:
	if has_trail(id):
		equipped_trail = id
		_save()
		changed.emit()


func add_gems(n: int) -> void:
	if n <= 0:
		return
	gems += n
	_save()
	changed.emit()


func spend_gems(n: int) -> bool:
	if gems < n:
		return false
	gems -= n
	_save()
	changed.emit()
	return true


func gems_for_run(survived_sec: float, bosses: int) -> int:
	return int(floor(survived_sec / Cfg.SECONDS_PER_GEM)) + bosses * Cfg.GEMS_PER_BOSS


# -------------------------------------------------------------------- ads

func rewarded_ready() -> bool:
	return not busy and ads.rewarded_ready()


## cb(earned: bool). Only grant the reward when earned is true.
func show_rewarded(cb: Callable) -> void:
	if busy or not ads.rewarded_ready():
		cb.call(false)
		return
	busy = true
	ads.show_rewarded(func(earned: bool) -> void:
		busy = false
		cb.call(earned))


func free_gem_ads_left() -> int:
	_roll_day()
	return maxi(0, Cfg.FREE_GEM_ADS_PER_DAY - free_ads_used)


func watch_ad_for_gems() -> void:
	if free_gem_ads_left() <= 0:
		return
	show_rewarded(func(earned: bool) -> void:
		if earned:
			free_ads_used += 1
			add_gems(Cfg.FREE_GEMS_PER_AD)
			notify("+%d shards" % Cfg.FREE_GEMS_PER_AD, Color("6fe3ff")))


func _roll_day() -> void:
	var today := Time.get_date_string_from_system()
	if today != free_ads_day:
		free_ads_day = today
		free_ads_used = 0


## Call when a run ends. Then call maybe_interstitial() before the next run.
func on_run_finished() -> void:
	runs_total += 1
	runs_since_interstitial += 1
	_save()


## Shows an interstitial if pacing allows, then calls cb() either way.
func maybe_interstitial(cb: Callable) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	var ok: bool = ads_allowed() and not busy and not _testing \
		and runs_total > Cfg.INTERSTITIAL_GRACE_RUNS \
		and runs_since_interstitial >= Cfg.INTERSTITIAL_EVERY_RUNS \
		and now - last_interstitial_t >= Cfg.INTERSTITIAL_MIN_GAP_SEC \
		and ads.interstitial_ready()
	if not ok:
		cb.call()
		return
	busy = true
	runs_since_interstitial = 0
	last_interstitial_t = now
	ads.show_interstitial(func(_x) -> void:
		busy = false
		cb.call())


# ---------------------------------------------------------- test dialogs

func request_test_ad(kind: String, cb: Callable) -> void:
	if test_ad_requested.get_connections().is_empty():
		cb.call(kind == "rewarded")
		return
	test_ad_requested.emit(kind, cb)


func request_test_purchase(id: String, cb: Callable) -> void:
	if test_purchase_requested.get_connections().is_empty():
		cb.call(false)
		return
	test_purchase_requested.emit(product(id), billing.price_of(id), cb)


# ---------------------------------------------------------------- saving

func _save() -> void:
	if _no_save:
		return
	var cfg := ConfigFile.new()
	cfg.set_value("wallet", "gems", gems)
	cfg.set_value("wallet", "owned", owned.keys())
	cfg.set_value("wallet", "trail", equipped_trail)
	cfg.set_value("wallet", "tokens", granted_tokens.keys())
	cfg.set_value("ads", "free_day", free_ads_day)
	cfg.set_value("ads", "free_used", free_ads_used)
	cfg.set_value("ads", "since_inter", runs_since_interstitial)
	cfg.set_value("ads", "runs", runs_total)
	cfg.save(SAVE_PATH)


func _load() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	gems = int(cfg.get_value("wallet", "gems", 0))
	for k in cfg.get_value("wallet", "owned", []):
		owned[str(k)] = true
	equipped_trail = str(cfg.get_value("wallet", "trail", "none"))
	for k in cfg.get_value("wallet", "tokens", []):
		granted_tokens[str(k)] = true
	free_ads_day = str(cfg.get_value("ads", "free_day", ""))
	free_ads_used = int(cfg.get_value("ads", "free_used", 0))
	runs_since_interstitial = int(cfg.get_value("ads", "since_inter", 0))
	runs_total = int(cfg.get_value("ads", "runs", 0))
