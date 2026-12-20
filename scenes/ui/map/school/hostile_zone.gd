extends Area2D
## Zone où des combats peuvent se déclencher quand le joueur s'y déplace.
## Elle est rendue visible par un brouillard de nuages qui épouse ses formes de collision.

@export var battle_chance: float = 0.2  # Chance de déclencher un combat par tick
@export var check_interval: float = 1.0  # Intervalle en secondes entre chaque vérification
@export_file("*.tscn") var battle_scene: String
@export var battle_stats: Array[BattleStats]

@export_group("Brouillard")
@export var show_fog := true
@export var fog_texture: Texture2D = preload("res://art/nuage.png")
@export var fog_color := Color(0.85, 0.7, 0.95, 0.45)
## Multiplie le nombre de nuages (calculé d'après la surface de la zone)
@export_range(0.1, 4.0) var fog_density := 1.0
@export var fog_cloud_scale := Vector2(0.8, 1.6)
@export var fog_drift_speed := Vector2(4.0, 12.0)
@export var fog_lifetime := 10.0

const FOG_AREA_PER_CLOUD := 9000.0
const FOG_EMISSION_POINTS := 256


var player_inside: bool = false
var timer: Timer

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

	timer = Timer.new()
	add_child(timer)
	timer.wait_time = check_interval
	timer.timeout.connect(_on_timer_timeout)

	if show_fog:
		_create_fog()


func _create_fog() -> void:
	var points := _sample_points_in_shapes(FOG_EMISSION_POINTS)
	if points.is_empty() or not fog_texture:
		return

	var fog := CPUParticles2D.new()
	fog.name = "Fog"
	fog.texture = fog_texture
	fog.light_mask = 3
	fog.amount = clampi(int(_shapes_area() / FOG_AREA_PER_CLOUD * fog_density), 8, 200)
	fog.lifetime = fog_lifetime
	fog.preprocess = fog_lifetime  # Zone déjà remplie dès l'arrivée dans la salle
	fog.randomness = 1.0
	fog.emission_shape = CPUParticles2D.EMISSION_SHAPE_POINTS
	fog.emission_points = points
	fog.direction = Vector2.RIGHT
	fog.spread = 180.0
	fog.gravity = Vector2.ZERO
	fog.initial_velocity_min = fog_drift_speed.x
	fog.initial_velocity_max = fog_drift_speed.y
	fog.scale_amount_min = fog_cloud_scale.x
	fog.scale_amount_max = fog_cloud_scale.y
	fog.color = fog_color

	# Apparition et disparition en fondu de chaque nuage
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.25, 0.75, 1.0])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)])
	fog.color_ramp = fade

	add_child(fog)


## Tire des points au hasard à l'intérieur des formes de collision de la zone
func _sample_points_in_shapes(count: int) -> PackedVector2Array:
	var points := PackedVector2Array()
	var shapes := _collision_nodes()
	if shapes.is_empty():
		return points

	for i in count:
		var node: Node2D = shapes.pick_random()
		points.append(node.transform * _random_point_in(node))
	return points


func _random_point_in(node: Node2D) -> Vector2:
	if node is CollisionPolygon2D:
		var polygon: PackedVector2Array = node.polygon
		var bounds := Rect2(polygon[0], Vector2.ZERO)
		for p in polygon:
			bounds = bounds.expand(p)
		for attempt in 30:
			var p := bounds.position + Vector2(randf(), randf()) * bounds.size
			if Geometry2D.is_point_in_polygon(p, polygon):
				return p
		return bounds.get_center()

	var shape: Shape2D = node.shape
	if shape is CircleShape2D:
		# sqrt pour une répartition uniforme dans le disque
		return Vector2.from_angle(randf() * TAU) * sqrt(randf()) * shape.radius
	var rect := shape.get_rect()
	return rect.position + Vector2(randf(), randf()) * rect.size


func _shapes_area() -> float:
	var area := 0.0
	for node in _collision_nodes():
		var size: Vector2
		if node is CollisionPolygon2D:
			var bounds := Rect2(node.polygon[0], Vector2.ZERO)
			for p in node.polygon:
				bounds = bounds.expand(p)
			size = bounds.size
		else:
			size = node.shape.get_rect().size
		area += absf(size.x * node.scale.x * size.y * node.scale.y)
	return area


func _collision_nodes() -> Array[Node2D]:
	var nodes: Array[Node2D] = []
	for child in get_children():
		if child is CollisionShape2D and child.shape:
			nodes.append(child)
		elif child is CollisionPolygon2D and child.polygon.size() >= 3:
			nodes.append(child)
	return nodes

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player_rpg"):
		player_inside = true
		timer.start()

func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group("player_rpg"):
		player_inside = false
		timer.stop()

func _on_timer_timeout() -> void:
	if not player_inside:
		return
		
	# Vérifier si le joueur se déplace
	var player = get_tree().get_first_node_in_group("player_rpg")
	if player and player.velocity.length() > 0:
		if randf() < battle_chance:
			trigger_battle()

func trigger_battle() -> void:
	timer.stop()
	var selected_battle = select_battle_scene()
	if selected_battle:
		var player_rpg = get_tree().get_first_node_in_group("player_rpg")
		var run = get_tree().get_first_node_in_group("run")
		
		if player_rpg and run:
			
			await TransitionLayer.transition_in()
			
			# Sauvegarder l'état complet du jeu
			run.save_game("auto_save")
			
			# Préparer l'état pour la transition avec le character
			var current_scene_path = ""
			if run.current_view.get_child_count() > 0:
				current_scene_path = run.current_view.get_child(0).scene_file_path
			
			var saved_state = {
				"scene": current_scene_path,
				"position": player_rpg.global_position,
				"direction": player_rpg.last_direction,
			}
			
			# Créer et configurer la room
			var room = Room.new()
			room.type = Room.Type.MONSTER
			room.battle_stats = selected_battle
			
			# Émettre l'événement avec l'état sauvegardé
			Events.map_exited.emit(room, saved_state)


func select_battle_scene() -> BattleStats:
	var total_weight := 0.0
	var accumulated_weight := 0.0
	
	# Calculer le poids total
	for battle in battle_stats:
		total_weight += battle.weight
	
	# Calculer les poids cumulés
	for battle in battle_stats:
		accumulated_weight += battle.weight
		battle.accumulated_weight = accumulated_weight / total_weight  # Normaliser entre 0 et 1
	
	# Générer un nombre aléatoire entre 0 et 1
	var random_value := randf()
	
	# Sélectionner la bataille en fonction du poids
	for battle in battle_stats:
		if random_value <= battle.accumulated_weight:
			return battle
	
	# Fallback sur la première bataille si rien n'est sélectionné
	return battle_stats[0] if not battle_stats.is_empty() else null
