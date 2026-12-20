extends EnemyAction

@export var damage := 3
var damage_effect: DamageEffect
var spring_trap_buff: BuffEffect
var trap_active := false

func _ready() -> void:
	damage_effect = DamageEffect.new()
	damage_effect.amount = damage
	
	spring_trap_buff = BuffEffect.new()
	spring_trap_buff.turns_until_active = 0  # Le buff s'active immédiatement
	spring_trap_buff.duration = 1  # Dure 1 tour
	spring_trap_buff.amount = 0  # 0 pour représenter l'immobilisation
	spring_trap_buff.buff_name = "Immobilisé"
	
	# Vous devrez créer ces ressources
	intent.icon = preload("res://art/gobelin_spring_trap.png")  
	sound = preload("res://art/sfx/trap_sound.mp3")

func perform_action():
	if not enemy or not target:
		return
		
	trap_active = true
	var tween = create_tween().set_trans(Tween.TRANS_QUINT)
	
	# Animation de pose du piège
	tween.tween_property(enemy, "modulate:a", 0.5, 0.3)
	tween.tween_property(enemy, "modulate:a", 1.0, 0.3)
	
	# Connecter le signal pour détecter l'attaque du joueur
	if not Events.card_played.is_connected(_on_player_card_played):
		Events.card_played.connect(_on_player_card_played)
	
	tween.finished.connect(
		func():
			Events.enemy_action_completed.emit(enemy)
	)

func _on_player_card_played(card: Card) -> void:
	if not trap_active:
		return
		
	if card.type == Card.Type.ATTACK:  # Assurez-vous que votre classe Card a un enum Type
		# Déclencher le piège
		damage_effect.sound = sound
		damage_effect.set_source(enemy)
		var target_array: Array[Node] = [target]
		damage_effect.execute(target_array)
		
		# Appliquer l'immobilisation
		if target and target.has_method("add_buff"):
			target.add_buff(spring_trap_buff)
		
		# Désactiver le piège
		trap_active = false
		
		# Déconnecter le signal
		if Events.card_played.is_connected(_on_player_card_played):
			Events.card_played.disconnect(_on_player_card_played)
