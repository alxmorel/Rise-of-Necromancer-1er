class_name DialogueBox
extends CanvasLayer

@onready var panel = %Panel
@onready var label = %Label
@onready var dialogue_options = %DialogueOptions


var current_npc: NPCBase
func _ready() -> void:
	hide()
	if dialogue_options:
		dialogue_options.option_selected.connect(_on_option_selected)

func show_dialogue(text: String, npc: NPCBase = null) -> void:
	current_npc = npc
	label.text = text
	show()
	
	if current_npc and current_npc.is_last_line():
		dialogue_options.show_options()
		current_npc.can_interact = false
	else:
		dialogue_options.hide_options()

func hide_dialogue() -> void:
	dialogue_options.hide_options()
	hide()
	if current_npc:
		current_npc.is_in_dialogue = false
	current_npc = null

func _on_option_selected(option_type: String) -> void:
	match option_type:
		"shop":
			var npc := current_npc
			_end_dialogue()
			if npc:
				npc._handle_shop_interaction()
		"close":
			_end_dialogue()


## Termine le dialogue et rend le PNJ de nouveau disponible
func _end_dialogue() -> void:
	if current_npc:
		current_npc.can_interact = true
		current_npc.current_line = 0
		current_npc.dialogue_state_changed.emit(false)
		current_npc.dialogue_finished.emit()
	hide_dialogue()
