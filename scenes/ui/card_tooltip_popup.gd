class_name CardTooltipPopup
extends Control
## Affiche une carte en grand avec sa description (clic sur une carte dans les vues de deck).

const CARD_MENU_UI_SCENE := preload("res://scenes/ui/card_menu_ui.tscn")
const ZOOMED_CARD_SIZE := Vector2(280, 373)

@export var background_color: Color = Color("000000b0")

@onready var background = $Background
@onready var tooltip_card: CenterContainer = %TooltipCard
@onready var card_description: RichTextLabel = %CardDescription

func _ready():
	_clear_card()


func show_tooltip(card: Card) -> void:
	_clear_card()
	var new_card := CARD_MENU_UI_SCENE.instantiate() as CardMenuUI
	tooltip_card.add_child(new_card)
	new_card.card = card
	new_card.tooltip_requested.connect(hide_tooltip.unbind(1))
	new_card.show_add_button(false)
	new_card.show_remove_button(false)

	# Carte agrandie : la mise en page suit les ancres, on agrandit les polices en proportion
	var visuals := new_card.get_node("Visuals") as CardVisuals
	visuals.custom_minimum_size = ZOOMED_CARD_SIZE
	visuals.tooltip_label.add_theme_font_size_override("normal_font_size", 20)
	(visuals.get_node("BgDescription/MarginContainer") as MarginContainer).add_theme_constant_override("margin_top", 28)
	_set_font_size(visuals.cost, 34)
	_set_font_size(visuals.title_label, 22)
	_set_font_size(visuals.level_label, 20)
	_set_font_size(visuals.type_label, 20)
	visuals.stars_label.add_theme_font_size_override("normal_font_size", 20)

	# Le texte est déjà lisible sur la carte agrandie : pas de doublon en dessous
	card_description.text = card.tooltip_text
	card_description.hide()
	background.color = card.RARITY_COLORS[card.rarity].darkened(0.3)
	background.color.a = 0.95
	show()
	SFXPlayer.play(card.sound)


func hide_tooltip() -> void:
	if not visible:
		return
	_clear_card()
	hide()


func _clear_card() -> void:
	for card: Node in tooltip_card.get_children():
		card.queue_free()


func _set_font_size(label: Label, size: int) -> void:
	# Copie locale : les LabelSettings sont partagés entre toutes les cartes
	var settings := label.label_settings.duplicate() as LabelSettings if label.label_settings else LabelSettings.new()
	settings.font_size = size
	label.label_settings = settings


func _on_gui_input(event: InputEvent)-> void:
	if event.is_action_pressed("left_mouse"):
		hide_tooltip()
