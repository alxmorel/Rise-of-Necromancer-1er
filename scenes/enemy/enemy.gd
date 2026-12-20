class_name Enemy
extends Area2D

const ARROW_OFFSET := 5
const WHITE_SPRITE_MATERIAL := preload("res://art/white_sprite_material.tres")

@export var stats: EnemyStats : set = set_enemy_stats

@onready var animated_sprite_2d : AnimatedSprite2D = $AnimatedSprite2D
#@onready var sprite_2d: Sprite2D = $Sprite2D
@onready var arrow: Sprite2D = $Arrow
@onready var stats_ui: StatsUI = $StatsUI
@onready var intent_ui : IntentUI = $IntentUI

var active_buffs: Array[BuffEffect] = []
var pending_buffs: Array[BuffEffect] = []
var active_debuffs: Array[DebuffEffect] = []
var pending_debuffs: Array[DebuffEffect] = []

var enemy_action_picker: EnemyActionPicker
var current_action: EnemyAction : set = set_current_action

func add_buff(buff: Effect) -> void:
	if buff is BuffEffect:
		if buff.turns_until_active > 0:
			pending_buffs.append(buff)
		else:
			active_buffs.append(buff)
	elif buff is DebuffEffect: 
		if buff.turns_until_active > 0:
			pending_debuffs.append(buff)
		else:
			active_debuffs.append(buff)


func update_buffs() -> void:
	# Mettre à jour les buffs actifs
	for buff in active_buffs:
		buff.on_turn_start()
		
		if buff is BuffEffect and buff.active_this_turn:
			if has_node("HitMarkerContainer"):
				var hit_marker = preload("res://effects/hit_marker.tscn").instantiate()
				get_node("HitMarkerContainer").add_child(hit_marker)
				hit_marker.show_value(int(buff.amount * 100), Color(0.8, 0.4, 0.9))
	
	# Mettre à jour les debuffs actifs
	for debuff in active_debuffs:
		debuff.on_turn_start()
		
		if debuff is DebuffEffect and debuff.active_this_turn:
			if has_node("HitMarkerContainer"):
				var hit_marker = preload("res://effects/hit_marker.tscn").instantiate()
				get_node("HitMarkerContainer").add_child(hit_marker)
				hit_marker.show_value(int(debuff.amount * 100), Color(0.89, 0.31, 0.31))
	
	# Vérifier les buffs en attente
	var buffs_to_activate = []
	for buff in pending_buffs:
		buff.on_turn_start()
		if buff.turns_until_active <= 0:
			buffs_to_activate.append(buff)
	
	# Vérifier les debuffs en attente
	var debuffs_to_activate = []
	for debuff in pending_debuffs:
		debuff.on_turn_start()
		if debuff.turns_until_active <= 0:
			debuffs_to_activate.append(debuff)
	
	# Activer les buffs prêts
	for buff in buffs_to_activate:
		pending_buffs.erase(buff)
		active_buffs.append(buff)
		
	# Activer les debuffs prêts
	for debuff in debuffs_to_activate:
		pending_debuffs.erase(debuff)
		active_debuffs.append(debuff)
	
	# Retirer les buffs terminés
	active_buffs = active_buffs.filter(func(buff): return not buff.is_finished())
	# Retirer les debuffs terminés
	active_debuffs = active_debuffs.filter(func(debuff): return not debuff.is_finished())
	
	update_stats()
	

func get_damage_multiplier() -> float:
	var total_multiplier := 1.0
	for buff in active_buffs:
		if buff is BuffEffect and buff.active_this_turn:
			total_multiplier *= buff.amount		
	return total_multiplier
	
func get_vulnerability_multiplier() -> float:
	var vulnerability_multiplier := 1.0
	for debuff in active_debuffs:
		if debuff is DebuffEffect and debuff.active_this_turn and debuff.buff_name == "Vulnérable":
			vulnerability_multiplier = debuff.amount_effect
	return vulnerability_multiplier

func set_current_action(value: EnemyAction) -> void:
	current_action = value
	if current_action:
		intent_ui.update_intent(current_action.intent)


func set_enemy_stats(value: EnemyStats) -> void :
	stats = value.create_instance()
	
	if not stats.stats_changed.is_connected(update_stats):
		stats.stats_changed.connect(update_stats)
		stats.stats_changed.connect(update_action)
	
	update_enemy()
	

func setup_ai() -> void:
	if enemy_action_picker:
		enemy_action_picker.queue_free()
		
	var new_action_picker: EnemyActionPicker = stats.ai.instantiate()
	add_child(new_action_picker)
	enemy_action_picker = new_action_picker
	enemy_action_picker.enemy = self
	
	
func update_stats() -> void:
	stats_ui.update_stats(stats)
	
	
func update_action() -> void:
	if not enemy_action_picker:
		return
	
	if not current_action:
		current_action = enemy_action_picker.get_action()
		return
	
	var new_conditional_action := enemy_action_picker.get_first_conditional_action()
	if new_conditional_action and current_action != new_conditional_action:
		current_action = new_conditional_action
	
	
func update_enemy() -> void:
	if not stats is Stats:
		return
		
	if not is_inside_tree():
		await ready
	
	if animated_sprite_2d and animated_sprite_2d is AnimatedSprite2D:
		# Assignez les frames d'animation et démarrez l'animation si le nœud est valide
		animated_sprite_2d.frames = stats.animated_art
		animated_sprite_2d.play("idle")

		if animated_sprite_2d.sprite_frames:
			var frame_size = animated_sprite_2d.sprite_frames.get_frame_texture("idle", 0).get_size()
			arrow.position = Vector2.RIGHT * (frame_size.x / 2 + ARROW_OFFSET)
	
	setup_ai()
	update_stats()
	
	
func do_turn() -> void:
	stats.block = 0
	
	update_buffs()
	
	if not current_action:
		return
	
	current_action.perform_action()
	
	
func take_damage(damage: int, ignore_block: bool = false) -> void:
	if stats.health <= 0:
		return
	
	animated_sprite_2d.material = WHITE_SPRITE_MATERIAL
	
	var tween := create_tween()
	tween.tween_callback(Shaker.shake.bind(self, 16, 0.15))
	tween.tween_callback(stats.take_damage.bind(damage, ignore_block))
	tween.tween_interval(0.17)
	
	tween.finished.connect(
		func():
			
			animated_sprite_2d.material = null
			if stats.health <= 0:
				queue_free()
	)

func _on_area_entered(_area: Area2D) -> void:
	arrow.show()


func _on_area_exited(_area: Area2D) -> void:
	arrow.hide()
