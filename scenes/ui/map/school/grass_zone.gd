class_name GrassZone
extends Polygon2D

@export var is_hostile := false
@export var grass_color: Color = Color.WEB_GREEN  # Vert par défaut
@export var hostile_color: Color = Color.DARK_GREEN  # vert foncé pour zone hostile
@export var grass_width := 200.0
@export var grass_height := 100.0

var grass_rect: ColorRect
var grass_material: ShaderMaterial

func _ready() -> void:
	# Créer et configurer le matériau du shader
	setup_grass_material()
	
	# S'assurer que le polygone est rempli
	self.color = Color.WHITE

func setup_grass_material() -> void:
	# Créer le ColorRect pour l'herbe
   
	grass_rect = ColorRect.new()
	add_child(grass_rect)
	
	# Définir la taille
	grass_rect.custom_minimum_size = Vector2(grass_width, grass_height)
	grass_rect.size = grass_rect.custom_minimum_size
	
	#grass_rect.rotation_degrees = 180
	
	# Créer et configurer le matériau
	grass_material = ShaderMaterial.new()
	var shader = load("res://shaders/grass.gdshader")
	grass_material.shader = shader
	
	# Configurer les paramètres du shader
	grass_material.set_shader_parameter("speed", 1.0)
	grass_material.set_shader_parameter("blade_density", 30.0)
	grass_material.set_shader_parameter("blade_width", 0.08)
	grass_material.set_shader_parameter("grass_color", 
	hostile_color if is_hostile else grass_color)
	
	# Appliquer le matériau
	grass_rect.material = grass_material
	self.rotation_degrees = rotation_degrees


func _process(_delta: float) -> void:
	if grass_material:
		# Variation optionnelle de la vitesse du vent
		var wind_variation = sin(Time.get_ticks_msec() * 0.001) * 0.2 + 1.0
		grass_material.set_shader_parameter("speed", 1.0 * wind_variation)
