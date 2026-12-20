extends HBoxContainer
## Barre du haut : niveau du joueur, jauge d'XP, essence et accès aux talents.

const XP_COLOR := Color(0.6, 0.4, 1.0)

var _level_label: Label
var _xp_bar: ProgressBar
var _xp_label: Label
var _essence_label: Label
var _talent_button: Button


func _init() -> void:
	name = "PlayerLevelUI"
	add_theme_constant_override("separation", 8)
	alignment = BoxContainer.ALIGNMENT_CENTER

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(16, 0)
	add_child(spacer)

	_level_label = ModalView.make_label("Niv. 1", 18)
	add_child(_level_label)

	_xp_bar = ProgressBar.new()
	_xp_bar.custom_minimum_size = Vector2(110, 14)
	_xp_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_xp_bar.show_percentage = false
	var fill := StyleBoxFlat.new()
	fill.bg_color = XP_COLOR
	fill.set_corner_radius_all(3)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.1, 0.08, 0.15, 0.9)
	bg.border_color = Color(0.4, 0.3, 0.6)
	bg.set_border_width_all(1)
	bg.set_corner_radius_all(3)
	_xp_bar.add_theme_stylebox_override("fill", fill)
	_xp_bar.add_theme_stylebox_override("background", bg)
	_xp_bar.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_xp_bar)

	_xp_label = ModalView.make_label("0/100", 10, Color(0.8, 0.75, 0.9))
	add_child(_xp_label)

	_essence_label = ModalView.make_label("✦ 0", 14, Color(0.5, 0.95, 1.0))
	_essence_label.tooltip_text = "Essence : recyclez des cartes à l'atelier de fusion pour en fabriquer d'autres"
	_essence_label.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_essence_label)

	_talent_button = Button.new()
	_talent_button.text = "Talents"
	_talent_button.focus_mode = Control.FOCUS_NONE
	_talent_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_talent_button.pressed.connect(func(): Events.talents_view_requested.emit())
	add_child(_talent_button)


func _ready() -> void:
	Events.player_xp_changed.connect(_on_xp_changed)
	Events.talents_changed.connect(_update_talents)
	Events.essence_changed.connect(_on_essence_changed)
	if Progression.progress:
		var p := Progression.progress
		_on_xp_changed(p.xp, p.xp_to_next_level(), p.level)
		_on_essence_changed(p.essence)
	_update_talents()


func _on_xp_changed(xp: int, xp_to_next: int, level: int) -> void:
	_level_label.text = "Niv. %d" % level
	_xp_bar.max_value = xp_to_next
	_xp_bar.value = xp
	_xp_label.text = "%d/%d" % [xp, xp_to_next]
	tooltip_text = "Niveau %d - %d XP avant le niveau suivant" % [level, xp_to_next - xp]


func _on_essence_changed(amount: int) -> void:
	_essence_label.text = "✦ %d" % amount


func _update_talents() -> void:
	var points := Progression.progress.talent_points if Progression.progress else 0
	_talent_button.text = "Talents (%d)" % points if points > 0 else "Talents"
	_talent_button.modulate = Color(1.0, 0.9, 0.4) if points > 0 else Color.WHITE
