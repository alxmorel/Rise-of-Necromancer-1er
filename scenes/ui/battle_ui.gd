class_name BattleUI
extends CanvasLayer

@export var char_stats: CharacterStats : set = _set_char_stats

@onready var hand: Hand = $Hand as Hand
@onready var mana_ui: ManaUI = $ManaUI as ManaUI
@onready var end_turn_button : Button = %EndTurnButton
@onready var draw_pile_button = %DrawPileButton
@onready var discard_pile_button = %DiscardPileButton
@onready var draw_pile_view = %DrawPileView
@onready var discard_pile_view = %DiscardPileView

var consumable_bar := ConsumableBar.new()


func _ready()-> void:
	add_child(consumable_bar)
	Events.player_hand_drawn.connect(_on_player_hand_drawn)
	end_turn_button.pressed.connect(_on_end_turn_button_pressed)
	draw_pile_button.pressed.connect(draw_pile_view.show_current_view.bind("Cartes restant à piocher", true, false, false))
	discard_pile_button.pressed.connect(discard_pile_view.show_current_view.bind("Cartes défaussées", false, false, false))
	draw_pile_button.add_to_group("draw_pile_button")

func initializ_card_pile_ui() -> void:
	# Configuration de la pile de pioche
	draw_pile_button.card_pile = char_stats.draw_pile
	draw_pile_view.card_pile = char_stats.draw_pile
	draw_pile_view.deck_pile = char_stats.draw_pile
	
	# Configuration de la pile de défausse
	discard_pile_button.card_pile = char_stats.discard
	discard_pile_view.card_pile = char_stats.discard
	discard_pile_view.deck_pile = char_stats.discard

func _set_char_stats(value: CharacterStats) -> void:
	char_stats = value
	mana_ui.char_stats = char_stats
	consumable_bar.char_stats = char_stats
	hand.char_stats = char_stats

func _on_player_hand_drawn() -> void:
	end_turn_button.disabled = false
	
func _on_end_turn_button_pressed() -> void:
		end_turn_button.disabled = true
		Events.player_turn_ended.emit()
