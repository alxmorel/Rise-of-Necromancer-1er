class_name ModalView
extends Control
## Fenêtre modale construite en code : fond assombri, panneau centré avec titre et bouton Fermer.
## Met le jeu en pause tant qu'elle est ouverte (le joueur ne peut ni bouger ni déclencher de combat).

signal closed

const PANEL_BG := Color(0.07, 0.05, 0.1, 0.97)
const PANEL_BORDER := Color(0.55, 0.4, 0.85)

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
