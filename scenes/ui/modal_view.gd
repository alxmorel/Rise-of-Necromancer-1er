class_name ModalView
extends Control
## Fenêtre modale construite en code : fond assombri, panneau centré avec titre et bouton Fermer.
## Met le jeu en pause tant qu'elle est ouverte (le joueur ne peut ni bouger ni déclencher de combat).

signal closed

const PANEL_BG := Color(0.07, 0.05, 0.1, 0.97)
const PANEL_BORDER := Color(0.55, 0.4, 0.85)
const CARD_MENU_UI_SCENE := preload("res://scenes/ui/card_menu_ui.tscn")
const ENTRY_WIDTH := 150
const MENU_CARD_SIZE := Vector2(130, 190)
const OK_COLOR := Color(0.55, 1.0, 0.6)
const INFO_COLOR := Color(0.8, 0.75, 0.9)
const BLOCKED_COLOR := Color(1.0, 0.55, 0.5)

var pause_game := true
var panel: PanelContainer
var content: VBoxContainer
var title_label: Label
var close_button: Button


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.75)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	panel = PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = PANEL_BG
	style.border_color = PANEL_BORDER
	style.set_border_width_all(3)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(16)
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)

	content = VBoxContainer.new()
	content.add_theme_constant_override("separation", 10)
	panel.add_child(content)

	var header := HBoxContainer.new()
	content.add_child(header)
	title_label = Label.new()
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_label.add_theme_font_size_override("font_size", 24)
	header.add_child(title_label)
	close_button = Button.new()
	close_button.text = "Fermer"
	close_button.pressed.connect(close)
	header.add_child(close_button)


func open() -> void:
	show()
	if pause_game:
		get_tree().paused = true


func close() -> void:
	if not visible:
		return
	hide()
	if pause_game:
		get_tree().paused = false
	closed.emit()


func _input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


static func make_label(text: String, size: int = 14, color: Color = Color.WHITE) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	return label


## Carte miniature avec une ligne d'information et un bouton d'action en dessous
static func make_card_entry(card: Card, info: String, enabled: bool, button_text: String, action: Callable) -> VBoxContainer:
	var entry := VBoxContainer.new()
	entry.custom_minimum_size = Vector2(ENTRY_WIDTH, 0)
	entry.add_theme_constant_override("separation", 6)

	var menu_card := CARD_MENU_UI_SCENE.instantiate() as CardMenuUI
	menu_card.custom_minimum_size = MENU_CARD_SIZE
	entry.add_child(menu_card)
	menu_card.card = card
	menu_card.show_add_button(false)
	menu_card.show_remove_button(false)

	var label := make_label(info, 11, INFO_COLOR if enabled else BLOCKED_COLOR)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(ENTRY_WIDTH, 0)
	entry.add_child(label)

	var button := Button.new()
	button.text = button_text
	button.disabled = not enabled
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 12)
	button.pressed.connect(action)
	entry.add_child(button)
	return entry


## Grille défilante (une par onglet), ajoutée au conteneur donné
static func make_scroll_grid(parent: Control, tab_title: String, columns: int) -> GridContainer:
	var scroll := ScrollContainer.new()
	scroll.name = tab_title
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	parent.add_child(scroll)
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left", 8)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_right", 16)
	scroll.add_child(margin)
	var grid := GridContainer.new()
	grid.columns = columns
	grid.add_theme_constant_override("h_separation", 22)
	grid.add_theme_constant_override("v_separation", 22)
	margin.add_child(grid)
	return grid


static func clear_children(node: Node) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()
