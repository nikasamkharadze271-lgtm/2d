extends Node
## Automated check of the shop / ads flows in test mode.
## Run:  godot --headless --path . res://tests/shop_test.tscn -- --bot
## (--bot keeps the game from reading or writing the real save files.)

var game
var view
var fails := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		fails += 1


func wait(sec: float) -> void:
	await get_tree().create_timer(sec, true, false, true).timeout


func die() -> void:
	game.player.alive = false
	game.player.died.emit("test death")
	await wait(0.6)


func _ready() -> void:
	if not OS.get_cmdline_user_args().has("--bot"):
		push_error("Run with -- --bot so the real saves are never touched.")
		get_tree().quit(2)
		return
	view = StoreUI.view
	check(Shop.is_test_mode(), "test backends active without plugins")

	# Clean slate (nothing is loaded or saved in --bot mode).
	Shop.gems = 0
	Shop.owned = {"trail_none": true}
	Shop.equipped_trail = "none"
	Shop.granted_tokens = {}

	# 1. Buy a shard pack through the test purchase dialog.
	Shop.buy("shards_small")
	check(view.modal_active() and view.buy_product.get("id") == "shards_small", "test purchase dialog opens")
	view._press("buy_ok")
	check(Shop.gems == 250, "Shard Cell grants 250 (have %d)" % Shop.gems)
	check(not Shop.busy, "shop not busy after purchase")

	# 2. Cancel a purchase.
	Shop.buy("shards_large")
	view._press("buy_cancel")
	check(Shop.gems == 250 and not Shop.busy and not view.modal_active(), "cancel grants nothing")

	# 3. Starter pack: non-consumable bundle.
	Shop.buy("starter_pack")
	view._press("buy_ok")
	check(Shop.gems == 1450, "Starter Pack adds 1200 shards (have %d)" % Shop.gems)
	check(not Shop.ads_allowed(), "Starter Pack removes forced ads")
	check(Shop.has_trail("prism"), "Starter Pack unlocks Prism trail")
	check(Shop.is_owned_product("starter_pack") and Shop.is_owned_product("remove_ads"), "both packs show OWNED")
	Shop.buy("starter_pack")
	check(not view.modal_active(), "owned non-consumable can't be bought again")

	# 4. Same purchase token delivered twice (restore after a crash) grants once.
	Shop.grant_purchase("shards_small", "tok-1")
	Shop.grant_purchase("shards_small", "tok-1")
	check(Shop.gems == 1700, "duplicate token granted once (have %d)" % Shop.gems)

	# 5. Trails with shards.
	check(Shop.buy_trail("comet") and Shop.gems == 1400 and Shop.equipped_trail == "comet", "buy + auto-equip Comet for 300")
	check(not Shop.buy_trail("comet"), "can't buy an owned trail twice")
	check(not Shop.buy_trail("prism") or Shop.has_trail("prism"), "Prism not sold for shards")
	Shop.gems = 10
	check(not Shop.buy_trail("rainbow") and Shop.gems == 10, "can't buy a trail without enough shards")
	Shop.equip_trail("prism")
	check(Shop.equipped_trail == "prism", "equip owned trail")

	# 6. Interstitial is skipped once ads are removed.
	var called := [false]
	Shop.maybe_interstitial(func() -> void: called[0] = true)
	check(called[0] and not view.modal_active(), "no interstitial with Remove Ads")

	# 7. Free shards ad: close early = no reward, watch fully = reward, daily cap.
	Shop.gems = 0
	Shop.watch_ad_for_gems()
	check(view.ad_kind == "rewarded", "free-shards test ad opens")
	view.ad_t = 1.0
	view._press("ad_close_x")
	check(Shop.gems == 0 and not Shop.busy, "closing ad early gives no reward")
	Shop.watch_ad_for_gems()
	view.ad_t = 6.0
	view._press("ad_close")
	check(Shop.gems == 15, "watched ad gives +15 shards (have %d)" % Shop.gems)
	Shop.free_ads_used = 5
	Shop.watch_ad_for_gems()
	check(not view.modal_active() and Shop.free_gem_ads_left() == 0, "daily cap stops free-shard ads")

	# 8. In the arena: earn shards, revive by rewarded ad.
	game = load("res://scenes/Main.tscn").instantiate()
	add_child(game)
	await wait(0.4)
	game.survival_time = 52.0
	var g_before: int = Shop.gems
	await die()
	check(game.game_over and game.end_layer.visible, "run ends, end screen shows")
	check(game.run_shards == 10 and Shop.gems == g_before + 10, "52 s survived = 10 shards (run %d)" % game.run_shards)
	check(not game.revive_ad_button.disabled and not game.double_button.disabled, "revive and x2 buttons enabled")
	game._on_revive_ad()
	check(view.ad_kind == "rewarded", "revive ad opens")
	view.ad_t = 1.0
	view._press("ad_close_x")
	check(game.game_over and not game.revived, "revive ad closed early: still game over")
	game._on_revive_ad()
	view.ad_t = 6.0
	view._press("ad_close")
	check(not game.game_over and game.revived and game.player.alive, "player revived")
	check(game.player.is_shielded(), "revive shield active")
	game.survival_time = 104.0
	await die()
	check(game.run_shards == 20 and Shop.gems == g_before + 20, "second death pays only the new shards (run %d)" % game.run_shards)
	game._on_revive_ad()
	game._on_revive_shards()
	check(not view.modal_active() and game.game_over, "only one revive per run")

	# 9. Double shards.
	var w: int = Shop.gems
	game._on_double_ad()
	view.ad_t = 6.0
	view._press("ad_close")
	check(game.shards_doubled and Shop.gems == w + 20 and game.run_shards == 40, "x2 ad doubles the run's shards")
	game._on_double_ad()
	check(not view.modal_active(), "x2 only once")

	# 10. Restart (no interstitial: Remove Ads owned), then revive with shards.
	var runs: int = Shop.runs_total
	game._end_restart()
	await wait(0.2)
	check(not game.game_over and Shop.runs_total == runs + 1, "restart counts a finished run")
	await die()
	Shop.gems = 35
	game._on_revive_shards()
	check(not game.game_over and Shop.gems == 5, "revive for 30 shards")
	await die()

	# 11. Interstitial pacing when ads are allowed.
	Shop.owned.erase("remove_ads")
	Shop.owned.erase("trail_prism")
	Shop._testing = false
	Shop.runs_total = 10
	Shop.runs_since_interstitial = 2
	Shop.last_interstitial_t = -1000.0
	called[0] = false
	game._leave_end_screen(func() -> void: called[0] = true)
	check(view.ad_kind == "interstitial" and not called[0], "interstitial shows on the 3rd finished run")
	view.ad_t = 3.0
	view._press("ad_close")
	check(called[0] and not Shop.busy, "game continues after interstitial")
	called[0] = false
	Shop.runs_since_interstitial = 3
	Shop.maybe_interstitial(func() -> void: called[0] = true)
	check(called[0] and not view.modal_active(), "no second interstitial within the time gap")
	Shop.runs_total = 1
	Shop.runs_since_interstitial = 5
	Shop.last_interstitial_t = -1000.0
	called[0] = false
	Shop.maybe_interstitial(func() -> void: called[0] = true)
	check(called[0] and not view.modal_active(), "no interstitial in the first runs (grace)")
	Shop._testing = true

	# 12. No save file was written by this run.
	check(Shop._no_save, "bot run never saves the shop")

	print("RESULT: %d failures" % fails)
	get_tree().quit(1 if fails > 0 else 0)
