extends RefCounted
## Fake store for PC and for builds without the Google Play Billing plugin.
## Shows a "TEST PURCHASE" confirmation (drawn by store_view.gd). No money moves.

var shop
var _n := 0


func is_real() -> bool:
	return false


func setup(s) -> void:
	shop = s


func tick(_dt: float) -> void:
	pass


func price_of(id: String) -> String:
	return str(shop.product(id).get("test_price", "$?"))


func can_purchase() -> bool:
	return true


func purchase(id: String) -> void:
	shop.request_test_purchase(id, func(ok: bool) -> void:
		if ok:
			_n += 1
			shop.grant_purchase(id, "test-%d-%d" % [Time.get_ticks_msec(), _n])
		else:
			shop.purchase_cancelled())


func restore() -> void:
	shop.notify("Test mode: purchases are kept in the local save.", Color("8fd3ff"))
