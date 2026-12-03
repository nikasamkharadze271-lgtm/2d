extends Node
## Saves screenshots of the shop, the test dialogs and the end screen.
## Run windowed:  godot --path . res://tests/shop_shots.tscn -- --bot --out=C:/some/folder

var out := "user://shots"
var view


func wait(sec: float) -> void:
	await get_tree().create_timer(sec, true, false, true).timeout


func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out.path_join(name + ".png"))
	print("saved ", name)


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	if not OS.get_cmdline_user_args().has("--bot"):
		get_tree().quit(2)
		return
	DirAccess.make_dir_recursive_absolute(out)
	view = StoreUI.view
	Shop.gems = 420
	Shop.owned["trail_sparkle"] = true
	Shop.equipped_trail = "sparkle"

	var menu = load("res://scenes/MainMenu.tscn").instantiate()
	add_child(menu)
	await wait(0.4)
	menu._dismiss_opening()
	await wait(1.0)
	await shot("01_menu")
	StoreUI.open()
	await wait(0.6)
	await shot("02_shop")
	Shop.buy("starter_pack")
	await wait(0.3)
	await shot("03_test_purchase")
	view._press("buy_ok")
	await wait(0.4)
	await shot("04_shop_after_starter")
	Shop.watch_ad_for_gems()
	await wait(1.2)
	await shot("05_test_rewarded_ad")
	view.ad_t = 6.0
	view._press("ad_close")
	StoreUI.close()
	menu.queue_free()

	var game = load("res://scenes/Main.tscn").instantiate()
	add_child(game)
	await wait(1.0)
	game.survival_time = 47.0
	game.player.alive = false
	game.player.died.emit("Touched Red while you were Blue.")
	await wait(2.0)
	await shot("06_end_screen")
	Shop.owned.erase("remove_ads")
	Shop.ads.show_interstitial(func(_x): pass)
	await wait(2.5)
	await shot("07_test_interstitial")
	get_tree().quit()
