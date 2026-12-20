class_name StatsUI
extends VBoxContainer

@onready var block: HBoxContainer = $VBoxContainer/Block
@onready var block_label: Label = %BlockLabel
@onready var health: HBoxContainer = $Health
@onready var health_progress = %HealthProgress
@onready var health_label: Label = %HealthLabel
@onready var buff: HBoxContainer = $VBoxContainer/Buff
@onready var buff_label: Label = %BuffLabel
@onready var vulnerable = $VBoxContainer/Vulnerable
@onready var vulnerable_label = %VulnerableLabel


const COLOR_HEALTHY := Color(0.0, 0.715, 0.411)  # Vert
const COLOR_SMALL_DAMAGE := Color(0.721, 0.886, 0.298) # Jaune
const COLOR_CAUTION := Color(0.9, 0.6, 0.0)      # Orange
const COLOR_DANGER := Color(0.922, 0.337, 0.294)  # Rouge

var health_style: StyleBoxFlat

func _ready() -> void:
	# Créer une nouvelle instance du style pour cette barre spécifique
	health_style = StyleBoxFlat.new()
	health_style.bg_color = COLOR_HEALTHY
	health_style.corner_radius_top_left = 2
	health_style.corner_radius_top_right = 2
	health_style.corner_radius_bottom_right = 2
	health_style.corner_radius_bottom_left = 2
	health_progress.add_theme_stylebox_override("fill", health_style)

func update_stats(stats: Stats)-> void:
	block_label.text = str(stats.block)
	#health_label.text = str(stats.health)
	
	health_progress.max_value = stats.max_health
	health_progress.value = stats.health
	health_label.text = str(stats.health) + "/" + str(stats.max_health)
		
	var parent = get_parent()
	if parent is Player or parent is Enemy:
		var mult = parent.get_damage_multiplier()
		buff_label.text = "x" + str(mult)
		buff.visible = mult > 1.0
		
		var has_vulnerable = false
		if parent.active_debuffs:
			for debuff in parent.active_debuffs:
				if debuff is DebuffEffect and debuff.buff_name == "Vulnérable":
					vulnerable_label.text = str(debuff.duration)
					has_vulnerable = true
					break
		
		vulnerable.visible = has_vulnerable
	
	 # Calculer le pourcentage de vie
	var health_percent := float(stats.health) / float(stats.max_health)
	
	# Mettre à jour la couleur de la barre
	if health_percent <= 0.2:
		health_style.bg_color = COLOR_DANGER
	elif health_percent <= 0.5:
		health_style.bg_color = COLOR_CAUTION
	elif health_percent <= 0.8:
		health_style.bg_color = COLOR_SMALL_DAMAGE
	else:
		health_style.bg_color = COLOR_HEALTHY
	
	block.visible = stats.block > 0
	health.visible = stats.health > 0
