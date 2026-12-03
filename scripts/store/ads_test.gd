extends RefCounted
## Fake ads for PC and for builds without the AdMob plugin.
## Shows an in-game "TEST AD" screen (drawn by store_view.gd) instead of a real ad.

var shop


func is_real() -> bool:
	return false


func setup(s) -> void:
	shop = s


func tick(_dt: float) -> void:
	pass


func interstitial_ready() -> bool:
	return true


func rewarded_ready() -> bool:
	return true


func show_interstitial(cb: Callable) -> void:
	shop.request_test_ad("interstitial", cb)


func show_rewarded(cb: Callable) -> void:
	shop.request_test_ad("rewarded", cb)
