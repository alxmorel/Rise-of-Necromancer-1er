extends Card

var damage_effect: DamageEffect
var heal_effect: HealEffect

@export var heal_particles_scene: PackedScene = preload("res://effects/heal_particles.tscn")


func _init():
	damage_effect = DamageEffect.new()
	damage_effect.base_amount = 4
	
	heal_effect = HealEffect.new()
	heal_effect.base_amount = 3

func apply_effects(targets: Array[Node], mates: Array[Node]):
	if mates.size() > 0 and mates[0].animated_sprite_2d:
		mates[0].animated_sprite_2d.play("sort1")
	
		var timer = mates[0].get_tree().create_timer(0.3)
		await timer.timeout
	
	damage_effect.sound = sound
	damage_effect.scale_with_level(level)
	damage_effect.set_source(mates[0])
	damage_effect.execute(targets, 0.3)
	
	if mates.size() > 0 and mates[0]:
		var timer = mates[0].get_tree().create_timer(0.5)
		await timer.timeout

		var heal_particles = heal_particles_scene.instantiate()
		mates[0].add_child(heal_particles)
		heal_particles.play_effect()

		heal_effect.scale_with_level(level)
		heal_effect.set_source(mates[0])
		heal_effect.execute(mates)
	
