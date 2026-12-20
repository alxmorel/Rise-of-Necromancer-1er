extends Node2D

@onready var heal_particles = $HealParticles

func _ready():
	heal_particles.emitting = false
	
func play_effect():
	heal_particles.emitting = true
	
	await get_tree().create_timer(heal_particles.lifetime).timeout
	queue_free()
