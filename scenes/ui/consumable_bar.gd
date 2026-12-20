class_name ConsumableBar
extends VBoxContainer
## Consommables utilisables pendant le tour du joueur (achetés chez le marchand).

var char_stats: CharacterStats
var _buttons := {}
var _player_turn := false


func _init() -> void:
	name = "ConsumableBar"
	position = Vector2(12, 64)
	add_theme_constant_override("separation", 6)
	for consumable_id in Progression.CONSUMABLE_ORDER:
		var button := Button.new()
		button.focus_mode = Control.FOCUS_NONE
		button.custom_minimum_size = Vector2(150, 30)
		button.add_theme_font_size_override("font_size", 11)
		button.tooltip_text = Progression.get_consumable_description(consumable_id)
		button.pressed.connect(_use.bind(consumable_id))
		add_child(button)
		_buttons[consumable_id] = button


func _ready() -> void:
	Events.consumables_changed.connect(_refresh)
	Events.player_hand_drawn.connect(_set_player_turn.bind(true))
	Events.player_turn_ended.connect(_set_player_turn.bind(false))
	Events.battle_won.connect(_set_player_turn.bind(false))
	_refresh()


func _set_player_turn(value: bool) -> void:
	_player_turn = value
	_refresh()


func _refresh() -> void:
	for consumable_id in _buttons:
		var button: Button = _buttons[consumable_id]
		var count := Progression.get_consumable_count(consumable_id)
		button.text = "%s  ×%d" % [Progression.CONSUMABLES[consumable_id].name, count]
		button.visible = count > 0
		button.disabled = not _player_turn or not char_stats


func _use(consumable_id: String) -> void:
	if not _player_turn or not char_stats or not Progression.consume(consumable_id):
		return
	var amount: int = Progression.CONSUMABLES[consumable_id].amount
	match consumable_id:
		"potion_soin":
			char_stats.heal(amount)
		"parchemin_pa":
			char_stats.mana += amount
		"elixir_garde":
			char_stats.block += amount
