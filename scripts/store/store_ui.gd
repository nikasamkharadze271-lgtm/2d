extends CanvasLayer
## Autoload "StoreUI": a CanvasLayer above every scene that holds the shop
## screen, the TEST AD / TEST PURCHASE dialogs and toasts. Any scene can call
## StoreUI.open() and must check StoreUI.blocking() before reacting to input.

const StoreView = preload("res://scripts/store/store_view.gd")

var view: Control


func _ready() -> void:
	layer = 90
	process_mode = Node.PROCESS_MODE_ALWAYS
	view = StoreView.new()
	view.name = "StoreView"
	add_child(view)


func open() -> void:
	view.open()


func close() -> void:
	view.close()


func blocking() -> bool:
	return view.blocking()
