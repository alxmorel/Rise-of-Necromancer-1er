extends Node2D

@export var background_music: AudioStream

func _ready():
	MusicPlayer.stop()
	MusicPlayer.play(background_music, true)
