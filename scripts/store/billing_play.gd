extends RefCounted
## Real purchases through the official "GodotGooglePlayBilling" plugin
## (godot-sdk-integrations, BillingClient API, Godot 4.2+).
## The BillingClient class is looked up at runtime so this file parses even
## when the plugin isn't installed (then billing_test.gd is used).

const Cfg = preload("res://scripts/store/store_config.gd")

var shop
var client = null
var _cls = null
var ready := false
var prices := {}             # product id -> localized price string from Google Play
var _queried := false


static func available() -> bool:
	return OS.get_name() == "Android" and Shop.global_class("BillingClient") != null


func is_real() -> bool:
	return true


func setup(s) -> void:
	shop = s
	_cls = Shop.global_class("BillingClient")
	client = _cls.new()
	client.connected.connect(_on_connected)
	client.disconnected.connect(_on_disconnected)
	client.connect_error.connect(_on_connect_error)
	client.query_product_details_response.connect(_on_product_details)
	client.query_purchases_response.connect(_on_purchases_list)
	client.on_purchase_updated.connect(_on_purchases_list)
	client.consume_purchase_response.connect(_on_consumed)
	client.acknowledge_purchase_response.connect(_on_acknowledged)
	client.start_connection()


func tick(_dt: float) -> void:
	pass


func _enum(enum_name: String, key: String, fallback: int) -> int:
	var m: Dictionary = _cls.get_script_constant_map()
	if m.has(enum_name) and typeof(m[enum_name]) == TYPE_DICTIONARY and m[enum_name].has(key):
		return int(m[enum_name][key])
	return fallback


func _inapp() -> int:
	return _enum("ProductType", "INAPP", 0)


func _ok(resp: Dictionary) -> bool:
	return int(resp.get("response_code", -99)) == _enum("BillingResponseCode", "OK", 0)


# -------------------------------------------------------------- connection

func _on_connected() -> void:
	ready = true
	var ids := PackedStringArray()
	for p in Cfg.PRODUCTS:
		ids.append(p["id"])
	client.query_product_details(ids, _inapp())
	restore()


func _on_disconnected() -> void:
	ready = false
	_queried = false


func _on_connect_error(code: int, msg: String) -> void:
	ready = false
	push_warning("Billing connect error %d: %s" % [code, msg])


func _on_product_details(resp: Dictionary) -> void:
	if not _ok(resp):
		push_warning("Billing product query failed: %s" % resp.get("debug_message", ""))
		return
	_queried = true
	for d in resp.get("product_details", []):
		if typeof(d) != TYPE_DICTIONARY:
			continue
		var id := str(d.get("product_id", d.get("productId", "")))
		var price := ""
		for key in ["one_time_purchase_offer_details", "oneTimePurchaseOfferDetails"]:
			var offer = d.get(key)
			if typeof(offer) == TYPE_DICTIONARY:
				price = str(offer.get("formatted_price", offer.get("formattedPrice", "")))
		if id != "" and price != "":
			prices[id] = price
	shop.changed.emit()


# ---------------------------------------------------------------- purchase

func price_of(id: String) -> String:
	return prices.get(id, "")


func can_purchase() -> bool:
	return ready and _queried


func purchase(id: String) -> void:
	if not can_purchase():
		shop.purchase_failed(id, "Store not available. Check your connection.")
		if not ready:
			client.start_connection()
		return
	var r = client.purchase(id)
	if typeof(r) == TYPE_DICTIONARY and not _ok(r):
		shop.purchase_failed(id, "Couldn't open the store (%s)." % r.get("debug_message", "error"))


func restore() -> void:
	if ready:
		client.query_purchases(_inapp())


## Both "purchase finished" and "list of owned purchases" arrive here.
func _on_purchases_list(resp: Dictionary) -> void:
	if not _ok(resp):
		var code := int(resp.get("response_code", -1))
		if code == _enum("BillingResponseCode", "USER_CANCELED", 1):
			shop.purchase_cancelled()
		elif code == _enum("BillingResponseCode", "ITEM_ALREADY_OWNED", 7):
			restore()
		else:
			shop.purchase_failed("", "Purchase failed (%s)." % resp.get("debug_message", str(code)))
		return
	var purchased := _enum("PurchaseState", "PURCHASED", 1)
	var pending := _enum("PurchaseState", "PENDING", 2)
	for p in resp.get("purchases", []):
		if typeof(p) != TYPE_DICTIONARY:
			continue
		var token := str(p.get("purchase_token", ""))
		var state := int(p.get("purchase_state", 0))
		for id in p.get("product_ids", []):
			id = str(id)
			var prod: Dictionary = shop.product(id)
			if prod.is_empty():
				continue
			if state == pending:
				shop.purchase_pending(id)
				continue
			if state != purchased:
				continue
			# Grant first (idempotent per token), then confirm with Google.
			shop.grant_purchase(id, token)
			if prod["kind"] == "consumable":
				client.consume_purchase(token)
			elif not bool(p.get("is_acknowledged", false)):
				client.acknowledge_purchase(token)


func _on_consumed(resp: Dictionary) -> void:
	if not _ok(resp):
		push_warning("Consume failed: %s" % resp.get("debug_message", ""))


func _on_acknowledged(resp: Dictionary) -> void:
	if not _ok(resp):
		push_warning("Acknowledge failed: %s" % resp.get("debug_message", ""))
