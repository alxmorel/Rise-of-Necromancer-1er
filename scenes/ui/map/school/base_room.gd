class_name BaseRoom
extends Node2D

@export var room_type: Room.Type = Room.Type.NOT_ASSIGNED

func _ready() -> void:
	initialize_room_type()

func initialize_room_type() -> void:
	pass 
