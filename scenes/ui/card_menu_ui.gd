class_name CardMenuUI
extends CenterContainer

signal tooltip_requested(card: Card)
signal add_to_deck_requested(card: Card)
signal remove_from_deck_requested(card: Card)


const BASE_STYLEBOX := preload("res://scenes/card_ui/card_base_stylebox.tres")
const HOVER_STYLEBOX := preload("res://scenes/card_ui/card_hover_stylebox.tres")

@export var card: Card : set = set_card

@onready var visuals = $Visuals
@onready var count_label = $Control/CountLabel

@onready var remove_button = %RemoveButton
@onready var add_button = %AddButton

func _ready() -> void:
	if add_button:
		add_button.pressed.connect(_on_add_button_pressed)
	if remove_button:
		remove_button.pressed.connect(_on_remove_button_pressed)


func show_add_button(show: bool) -> void:
	if add_button:
		add_button.visible = show

func show_remove_button(show: bool) -> void:
	if remove_button:
		remove_button.visible = show

func _on_add_button_pressed() -> void:
	add_to_deck_requested.emit(card)

func _on_remove_button_pressed() -> void:
	remove_from_deck_requested.emit(card)
	

func set_count(value: int) -> void:
	if value <= 1:
		count_label.text = ""
	else:
		count_label.text = "x%d" % value

func _on_visuals_gui_input(event):
	if event.is_action_pressed("left_mouse"):
		tooltip_requested.emit(card)

func _on_visuals_mouse_entered():
	visuals.panel.set("theme_override_styles/panel", HOVER_STYLEBOX)


func _on_visuals_mouse_exited():
	visuals.panel.set("theme_override_styles/panel", BASE_STYLEBOX)

func set_card(value: Card)-> void:
	if not is_node_ready():
		await ready
	
	card = value
	visuals.card = card	
		
