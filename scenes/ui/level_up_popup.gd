extends ModalView
## Popup affichée à chaque montée de niveau du joueur, avec la liste des bonus obtenus.

const GOLD := Color(1.0, 0.85, 0.3)

var _queue: Array[Dictionary] = []
var _bonus_box: VBoxContainer


func _init() -> void:
	super()
	name = "LevelUpPopup"
	pause_game = false
	close_button.text = "Super !"
	title_label.add_theme_color_override("font_color", GOLD)
	title_label.add_theme_font_size_override("font_size", 30)
	_bonus_box = VBoxContainer.new()
	_bonus_box.add_theme_constant_override("separation", 6)
	content.add_child(_bonus_box)
	content.add_child(make_label("Dépensez vos points de talent avec le bouton « Talents » en haut de l'écran.", 11, Color(0.75, 0.7, 0.85)))
	closed.connect(_show_next)


func _ready() -> void:
	Events.player_leveled_up.connect(_on_player_leveled_up)


func _on_player_leveled_up(new_level: int, bonuses: Array[String]) -> void:
	_queue.append({"level": new_level, "bonuses": bonuses})
	# Plusieurs niveaux gagnés d'un coup : une seule popup, affichée en fin de frame
	if not visible and _queue.size() == 1:
		_show_next.call_deferred()


func _show_next() -> void:
	if _queue.is_empty():
		return
	var first_level: int = _queue[0].level
	var last_level: int = _queue[-1].level
	var counts := {}
	var order: Array[String] = []
	for entry: Dictionary in _queue:
		for bonus: String in entry.bonuses:
			if not counts.has(bonus):
				counts[bonus] = 0
				order.append(bonus)
			counts[bonus] += 1
	_queue.clear()
	if first_level == last_level:
		title_label.text = "Niveau %d !" % last_level
	else:
		title_label.text = "Niveau %d → %d !" % [first_level - 1, last_level]
	for child in _bonus_box.get_children():
		child.queue_free()
	for bonus in order:
		var suffix := "  ×%d" % counts[bonus] if counts[bonus] > 1 else ""
		_bonus_box.add_child(make_label("✦ " + bonus + suffix, 16))
	open()
	# Petit effet d'apparition
	panel.scale = Vector2(0.6, 0.6)
	await get_tree().process_frame
	panel.pivot_offset = panel.size / 2.0
	var tween := create_tween()
	tween.tween_property(panel, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
