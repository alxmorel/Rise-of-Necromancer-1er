class_name Hand
extends HBoxContainer

@export var char_stats: CharacterStats

@onready var card_ui := preload("res://scenes/card_ui/card_ui.tscn")

## Largeur max occupée par la main (entre la pioche et la défausse)
const MAX_HAND_WIDTH := 570.0
const DEFAULT_SEPARATION := 20


func _ready() -> void:
	child_order_changed.connect(_update_separation)


## Resserre les cartes (chevauchement) quand la main est trop large
func _update_separation() -> void:
	if not is_inside_tree():
		return
	var cards := get_children().filter(func(c): return c is Control and not c.is_queued_for_deletion())
	var count := cards.size()
	if count < 2:
		add_theme_constant_override("separation", DEFAULT_SEPARATION)
		return
	var card_width: float = (cards[0] as Control).custom_minimum_size.x
	var fit := floori((MAX_HAND_WIDTH - card_width * count) / float(count - 1))
	add_theme_constant_override("separation", mini(DEFAULT_SEPARATION, fit))


func add_card(card: Card) -> void:
	var new_card_ui := card_ui.instantiate()
	add_child(new_card_ui)
	new_card_ui.reparent_requested.connect(_on_card_ui_reparent_requested)
	new_card_ui.card = card
	new_card_ui.parent = self
	new_card_ui.char_stats = char_stats


func discard_card(card: CardUI) -> void:
	card.queue_free()
	_update_separation.call_deferred()
	
func disable_hand() -> void:
	for card in get_children():
		card.disabled = true

func _on_card_ui_reparent_requested(child: CardUI) -> void:
	child.disabled = true
	child.reparent(self)
	var new_index := clampi(child.original_index, 0, get_child_count())
	move_child.call_deferred(child, new_index)
	child.set_deferred("disabled", false)
