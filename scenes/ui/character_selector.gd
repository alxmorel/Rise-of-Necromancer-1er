extends Control

const RUN_SCENE = preload("res://scenes/run/run.tscn")
const NECROMANCIEN_STATS := preload("res://characters/warrior/warrior.tres")

@export var run_startup: RunStartup

@onready var title: Label = %Title
@onready var description: Label = %Description
@onready var character_portrait: TextureRect = %CharacterPortrait

var current_character: CharacterStats : set = set_current_character

func _ready():
	set_current_character(NECROMANCIEN_STATS)


func set_current_character(new_character: CharacterStats) -> void:
	current_character = new_character
	title.text  = current_character.character_name
	description.text = current_character.description
	character_portrait.texture = current_character.portrait

func _on_start_button_pressed():
	print("Should start a new run")
	run_startup.type = RunStartup.Type.NEW_RUN
	run_startup.picked_character = current_character
	get_tree().change_scene_to_packed(RUN_SCENE)

func _on_necromancien_button_pressed():
	current_character = NECROMANCIEN_STATS
