extends Control
## Ouverture de booster : les cartes arrivent face cachée puis se retournent une à une.
## Les rares et mieux ont droit à un éclat de lumière de leur couleur.

const CARD_MENU_UI_SCENE := preload("res://scenes/ui/card_menu_ui.tscn")
const CARD_SIZE := Vector2(130, 190)
const FLIP_DELAY := 0.45
const FLIP_TIME := 0.12

var _title: Label
var _row: HBoxContainer
var _hint: Label
var _continue: Button
var _tween: Tween


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false

	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.01, 0.04, 0.93)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 22)
	center.add_child(box)

	_title = ModalView.make_label("", 26, Color(1.0, 0.85, 0.3))
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_title)
	_row = HBoxContainer.new()
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_row.add_theme_constant_override("separation", 28)
	box.add_child(_row)
	_hint = ModalView.make_label("", 13, Color(0.8, 0.75, 0.9))
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_hint)
	_continue = Button.new()
	_continue.text = "Tout révéler"
	_continue.custom_minimum_size = Vector2(200, 40)
	_continue.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_continue.focus_mode = Control.FOCUS_NONE
	_continue.pressed.connect(_on_continue)
	box.add_child(_continue)


func reveal(booster_name: String, cards: Array[Card]) -> void:
	_title.text = booster_name
	_hint.text = ""
	_continue.text = "Tout révéler"
	ModalView.clear_children(_row)
	var slots: Array[Control] = []
	for card in cards:
		var slot := _make_slot(card)
		_row.add_child(slot)
		slots.append(slot)
	show()

	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_interval(0.35)
	for slot in slots:
		_tween.tween_callback(_flip.bind(slot))
		_tween.tween_interval(FLIP_DELAY)
	_tween.tween_callback(_on_all_revealed.bind(cards))


## Emplacement de carte : un dos de carte posé sur la carte (cachée)
func _make_slot(card: Card) -> Control:
	var slot := Control.new()
	slot.custom_minimum_size = CARD_SIZE
	slot.pivot_offset = CARD_SIZE / 2.0
	slot.set_meta("card", card)
	slot.set_meta("revealed", false)

	var glow := ColorRect.new()
	glow.name = "Glow"
	glow.color = Card.RARITY_COLORS[card.rarity]
	glow.modulate.a = 0.0
	glow.position = Vector2(-14, -14)
	glow.size = CARD_SIZE + Vector2(28, 28)
	slot.add_child(glow)

	var face := CARD_MENU_UI_SCENE.instantiate() as CardMenuUI
	face.name = "Face"
	face.custom_minimum_size = CARD_SIZE
	face.size = CARD_SIZE
	face.visible = false
	slot.add_child(face)
	face.card = card
	face.show_add_button(false)
	face.show_remove_button(false)

	var back := PanelContainer.new()
	back.name = "Back"
	back.size = CARD_SIZE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.16, 0.08, 0.26)
	style.border_color = Color(1.0, 0.85, 0.3)
	style.set_border_width_all(3)
	style.set_corner_radius_all(10)
	back.add_theme_stylebox_override("panel", style)
	var mark := ModalView.make_label("✦", 54, Color(1.0, 0.85, 0.3, 0.8))
	mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	back.add_child(mark)
	slot.add_child(back)
	return slot


func _flip(slot: Control) -> void:
	if not is_instance_valid(slot) or slot.get_meta("revealed"):
		return
	slot.set_meta("revealed", true)
	var card: Card = slot.get_meta("card")
	var flip := create_tween()
	flip.tween_property(slot, "scale:x", 0.0, FLIP_TIME)
	flip.tween_callback(func():
		slot.get_node("Back").hide()
		slot.get_node("Face").show())
	flip.tween_property(slot, "scale:x", 1.0, FLIP_TIME)
	if card.rarity >= Card.Rarity.RARE:
		# Éclat lumineux et petit sursaut pour les belles cartes
		var glow := slot.get_node("Glow") as ColorRect
		flip.tween_property(glow, "modulate:a", 0.85, 0.08)
		flip.parallel().tween_property(slot, "scale", Vector2(1.12, 1.12), 0.1)
		flip.tween_property(glow, "modulate:a", 0.35, 0.4)
		flip.parallel().tween_property(slot, "scale", Vector2.ONE, 0.25)


func _on_all_revealed(cards: Array[Card]) -> void:
	var best := Card.Rarity.COMMON
	for card in cards:
		best = maxi(best, card.rarity) as Card.Rarity
	_hint.text = "Meilleure carte : %s. Les cartes ont rejoint votre collection." % Card.RARITY_NAMES[best]
	_continue.text = "Continuer"


func _on_continue() -> void:
	if _continue.text == "Tout révéler":
		if _tween:
			_tween.kill()
		var cards: Array[Card] = []
		for slot in _row.get_children():
			cards.append(slot.get_meta("card"))
			_flip(slot)
		_on_all_revealed(cards)
		return
	hide()


func _input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_on_continue()
