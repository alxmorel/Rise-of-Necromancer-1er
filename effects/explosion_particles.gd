extends Node2D

@onready var bone_explosion = $BoneExplosion
@onready var smoke_explosion = $SmokeExplosion
@onready var explosion = $Explosion

func _ready():
	bone_explosion.emitting = false
	smoke_explosion.emitting = false
	explosion.emitting = false
	
func play_effect():
	bone_explosion.emitting = true
	smoke_explosion.emitting = true
	explosion.emitting = true
	
	# Utiliser la durée la plus longue des trois systèmes de particules
	var max_lifetime = max(bone_explosion.lifetime, smoke_explosion.lifetime, explosion.lifetime)
	await get_tree().create_timer(max_lifetime).timeout
	queue_free()
