extends Card

var damage_effect: DamageEffect

@export var optional_sound: AudioStream
@export var explosion_effect_scene: PackedScene = preload("res://effects/explosion_particles.tscn")


func _init():
	damage_effect = DamageEffect.new()
	damage_effect.base_amount = 5

func apply_effects(targets: Array[Node], mates: Array[Node]):
	var effect_containers = []
	var target_refs = []  

	for target in targets:
		if target is Enemy:
			target.animated_sprite_2d.visible = false
			target_refs.append(target)  # Garder une référence à la cible
			
		var effect_container = Node2D.new()
		target.add_child(effect_container)
		effect_containers.append(effect_container)
		
		var explosion = explosion_effect_scene.instantiate()
		effect_container.add_child(explosion)
	
	# Déclencher toutes les explosions simultanément
	for container in effect_containers:
		container.get_child(0).play_effect()
		
	damage_effect.sound = sound
	damage_effect.scale_with_level(level)
	damage_effect.set_source(mates[0])
	damage_effect.execute(targets)
	
	 # Attendre la fin de l'animation
	var timer = targets[0].get_tree().create_timer(3)
	await timer.timeout
			
	# Réafficher les sprites
	for target in target_refs:
		if is_instance_valid(target) and target.animated_sprite_2d:
			target.animated_sprite_2d.visible = true

	
