extends Control

signal option_selected(option_type: String)

@onready var shop_button = %ShopButton
@onready var close_button = %CloseButton

func _ready() -> void:
	hide()
	shop_button.pressed.connect(_on_shop_button_pressed)
	close_button.pressed.connect(_on_close_button_pressed)

func show_options() -> void:
	print("show options")
	show()

func hide_options() -> void:
	print("hide options")
	hide()

func _on_shop_button_pressed() -> void:
	option_selected.emit("shop")
	hide()

func _on_close_button_pressed() -> void:
	option_selected.emit("close")
	hide() 
