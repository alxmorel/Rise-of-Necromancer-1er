extends ModalView
## Arbre de talents : 3 branches (Os, Sang, Ombre), 1 point gagné par niveau.

const BRANCH_COLORS := {
	"os": Color(0.85, 0.85, 0.75),
	"sang": Color(0.95, 0.3, 0.35),
	"ombre": Color(0.65, 0.45, 1.0),
}

var _points_label: Label
var _rows: VBoxContainer


func _init() -> void:
	super()
	name = "TalentView"
	title_label.text = "Talents"
	_points_label = make_label("", 16, Color(1.0, 0.85, 0.3))
	content.add_child(_points_label)
	_rows = VBoxContainer.new()
	_rows.add_theme_constant_override("separation", 12)
	content.add_child(_rows)


func _ready() -> void:
	Events.talents_view_requested.connect(_open_view)
	Events.talents_changed.connect(_refresh)


func _open_view() -> void:
	_refresh()
	open()


func _refresh() -> void:
	if not Progression.progress:
		return
	_points_label.text = "Points à dépenser : %d" % Progression.progress.talent_points
	for child in _rows.get_children():
		child.queue_free()
	for talent_id in Progression.TALENT_ORDER:
		_rows.add_child(_make_row(talent_id))


func _make_row(talent_id: String) -> Control:
	var talent: Dictionary = Progression.TALENTS[talent_id]
	var rank := Progression.get_talent_rank(talent_id)
	var max_rank: int = talent.max

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)

	var info := VBoxContainer.new()
	info.custom_minimum_size = Vector2(380, 0)
	var name_label := make_label("%s   %s" % [talent.name, "●".repeat(rank) + "○".repeat(max_rank - rank)], 18, BRANCH_COLORS[talent_id])
	info.add_child(name_label)
	var current := "Actuel : " + (Progression.get_talent_description(talent_id) if rank > 0 else "aucun bonus")
	info.add_child(make_label(current, 12))
	if rank < max_rank:
		info.add_child(make_label("Rang suivant : " + Progression.get_talent_description(talent_id, rank + 1), 12, Color(0.75, 0.7, 0.85)))
	row.add_child(info)

	var button := Button.new()
	button.text = "+1" if rank < max_rank else "Max"
	button.custom_minimum_size = Vector2(60, 36)
	button.disabled = not Progression.can_raise_talent(talent_id)
	button.pressed.connect(func():
		if Progression.raise_talent(talent_id):
			Progression.request_save())
	row.add_child(button)
	return row
