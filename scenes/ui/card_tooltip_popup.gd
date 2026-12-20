class_name CardTooltipPopup
extends Control

const CARD_MENU_UI_SCENE := preload("res://scenes/ui/card_menu_ui.tscn")

@export var background_color: Color = Color("000000b0")

@onready var background = $Background
@onready var tooltip_card: CenterContainer = %TooltipCard
@onready var card_description: RichTextLabel = %CardDescription

func _ready():
	for card: CardMenuUI in tooltip_card.get_children():
		card.queue_free()
			

func show_tooltip(card: Card) -> void:
	var new_card := CARD_MENU_UI_SCENE.instantiate() as CardMenuUI
	tooltip_card.add_child(new_card)
	new_card.card = card
	new_card.tooltip_requested.connect(hide_tooltip.unbind(1))
	var visuals = new_card.get_node("Visuals") as CardVisuals
	visuals.custom_minimum_size = Vector2(280, 389.2)  # Taille plus grande
	
	var margin_container = visuals.get_node("BgDescription/MarginContainer") as MarginContainer
	if margin_container:
		margin_container.add_theme_constant_override("margin_top", 30)

	var tooltip_label = margin_container.get_node("TooltipLabel") as RichTextLabel
	if tooltip_label:
		tooltip_label.add_theme_font_size_override("normal_font_size", 18)
		
	var card_panel = visuals.get_node("Panel") as Panel
	if card_panel:
		var style = card_panel.get_theme_stylebox("panel") as StyleBoxFlat
		if style:
			style.set_border_width_all(8)		
	
	var bg_cost = visuals.get_node("BgCost") as Panel
	if bg_cost:
		var style = bg_cost.get_theme_stylebox("panel") as StyleBoxFlat
		if style:
			style.set_border_width_all(8)	
	
	var cost_label = visuals.get_node("BgCost/Cost") as Label
	if cost_label:
		var settings = LabelSettings.new()
		settings.font_size = 30
		cost_label.label_settings = settings
		
	var title_label = visuals.get_node("BgTitle/TitleLabel") as Label
	if title_label:
		var settings = LabelSettings.new()
		settings.font_size = 24
		title_label.label_settings = settings
		
	var bg_icon = visuals.get_node("BgIcon") as Panel
	if bg_icon:
		var style = bg_icon.get_theme_stylebox("panel") as StyleBoxFlat
		if style:
			style.set_border_width_all(8)	
		
		
	var bg_lvl = visuals.get_node("BgLvl") as Panel
	if bg_lvl:
		var style = bg_lvl.get_theme_stylebox("panel") as StyleBoxFlat
		if style:
			style.set_border_width_all(8)
		
	var level_label = visuals.get_node("BgLvl/LevelLabel") as Label
	if level_label:
		var settings = LabelSettings.new()
		settings.font_size = 24
		level_label.label_settings = settings
		
	var type_label = visuals.get_node("BgType/TypeLabel") as Label
	if type_label:
		var settings = LabelSettings.new()
		settings.font_size = 24
		type_label.label_settings = settings
		
	var xp_progress = visuals.get_node("XPProgress") as ProgressBar
	if xp_progress:
		xp_progress.add_theme_font_size_override("font_size", 24)
		
	card_description.text = card.tooltip_text
	background.color = card.RARITY_COLORS[card.rarity].darkened(0.3)
	background.color.a = 0.95
	show()
	SFXPlayer.play(card.sound)

func hide_tooltip() -> void:
	if not visible:
		return
		
	var visuals = tooltip_card.get_child(0).get_node("Visuals") as CardVisuals
	if visuals:
		var panel = visuals.get_node("Panel") as Panel
		if panel:
			var style = panel.get_theme_stylebox("panel") as StyleBoxFlat
			if style:
				style.set_border_width_all(5)
		
		var bg_cost = visuals.get_node("BgCost") as Panel
		if bg_cost:
			var style = bg_cost.get_theme_stylebox("panel") as StyleBoxFlat
			if style:
				style.set_border_width_all(3)
		
		var bg_icon = visuals.get_node("BgIcon") as Panel
		if bg_icon:
			var style = bg_icon.get_theme_stylebox("panel") as StyleBoxFlat
			if style:
				style.set_border_width_all(3)
		
		var bg_lvl = visuals.get_node("BgLvl") as Panel
		if bg_lvl:
			var style = bg_lvl.get_theme_stylebox("panel") as StyleBoxFlat
			if style:
				style.set_border_width_all(3)
	
		
	for card: CardMenuUI in tooltip_card.get_children():
		card.queue_free()

	hide()

func _on_gui_input(event: InputEvent)-> void:
	if event.is_action_pressed("left_mouse"):
		hide_tooltip()
