class_name NPCBase
extends Area2D

signal dialogue_started(text: String, npc: NPCBase)
signal dialogue_finished
signal interaction_available(npc: NPCBase)
signal interaction_unavailable(npc: NPCBase)
signal dialogue_state_changed(is_in_dialogue: bool)

const DialogueBoxScene = preload("res://scenes/ui/dialog_box.tscn")

@export var dialogue_data: DialogueData
@export var interaction_distance: float = 100.0
@export var interaction_icon: Sprite2D
@export var sprite: Sprite2D
@export var animation_player: AnimationPlayer

var current_line: int = 0
var player: Node2D
var dialogue_box: DialogueBox

var can_interact: bool = false
var is_in_dialogue: bool = false

func _ready() -> void:
	add_to_group("npcs")
	# Connexions des signaux
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	
	# Configuration visuelle
	if interaction_icon:
		interaction_icon.hide()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") and can_interact:
		if not is_in_dialogue:
			interact()
		else:
			start_dialogue()

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player_rpg"):
		player = body
		can_interact = true
		if interaction_icon:
			interaction_icon.show()
		interaction_available.emit(self)

func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group("player_rpg"):
		player = null
		can_interact = false
		is_in_dialogue = false
		current_line = 0
		if interaction_icon:
			interaction_icon.hide()
		dialogue_state_changed.emit(false)
		dialogue_finished.emit()
		interaction_unavailable.emit(self)
		if dialogue_box:
			dialogue_box.hide_dialogue()

func interact() -> void:
	if not dialogue_data:
		return
	start_dialogue()
	# La boutique s'ouvre via l'option « Voir la boutique » de la dernière réplique
	if dialogue_data.is_quest_giver:
		_handle_quest_interaction()

func start_dialogue() -> void:
	if not dialogue_data :
		current_line = 0
		is_in_dialogue = false
		dialogue_state_changed.emit(false)
		dialogue_finished.emit()
		if dialogue_box:
			dialogue_box.hide_dialogue()
		return
		
	# Dernière réplique déjà affichée : on attend le choix d'une option
	if current_line >= dialogue_data.dialogue_lines.size():
		return

	if not is_in_dialogue:
		is_in_dialogue = true
		dialogue_state_changed.emit(true)
		
	if dialogue_box:
		dialogue_box.show_dialogue(dialogue_data.dialogue_lines[current_line], self)
		
	dialogue_started.emit(dialogue_data.dialogue_lines[current_line], self)
	current_line += 1

func _handle_shop_interaction() -> void:
	# À surcharger dans les classes enfants si nécessaire
	pass

func _handle_quest_interaction() -> void:
	# À surcharger dans les classes enfants si nécessaire
	pass

func play_animation(anim_name: String) -> void:
	if animation_player and animation_player.has_animation(anim_name):
		animation_player.play(anim_name)

func is_last_line() -> bool:
	return current_line >= dialogue_data.dialogue_lines.size() -1
