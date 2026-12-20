class_name CardVisuals
extends Control

@export var card: Card : set = set_card

@onready var panel = $Panel
@onready var xp_progress = $XPProgress
@onready var tooltip_label = $BgDescription/MarginContainer/TooltipLabel
@onready var level_label = $BgLvl/LevelLabel
@onready var cost = $BgCost/Cost
@onready var icon = $BgIcon/Icon
@onready var type_label = $BgType/TypeLabel
@onready var title_label = $BgTitle/TitleLabel
@onready var bg_title = $BgTitle


func set_card(value: Card) -> void:
	if not is_node_ready():
		await ready
		
	if card:
		if card.xp_updated.is_connected(_on_card_xp_updated):
			card.xp_updated.disconnect(_on_card_xp_updated)
	
	card = value
	if card: 
		card.xp_updated.connect(_on_card_xp_updated)
		update_card_display()

func update_card_display() -> void:
	if not card:
		return
		
	cost.text = str(card.cost)
	icon.texture = card.icon
	title_label.text = card.title
	# La rareté colore le cadre et le titre ; le texte reste sur fond sombre pour la lisibilité
	var rarity_color: Color = card.RARITY_COLORS[card.rarity]
	panel.modulate = rarity_color
	title_label.label_settings = title_label.label_settings.duplicate()
	title_label.label_settings.font_color = rarity_color.lightened(0.55)
	tooltip_label.text = card.tooltip_text
	level_label.text = "Niv. %d" % card.level
	type_label.text = _get_type_text(card.type)
	xp_progress.max_value = card.xp_to_next_level
	xp_progress.value = card.current_xp
	

func _on_card_xp_updated(current_xp: int, xp_to_next: int, level: int) -> void:
	xp_progress.max_value = xp_to_next
	xp_progress.value = current_xp
	level_label.text = "Niv. %d" % level
	
func _get_type_text(type: Card.Type) -> String:
	match type:
		Card.Type.ATTACK:
			return "Attaque"
		Card.Type.DEFEND:
			return "Défense"
		Card.Type.SKILL:
			return "Compétence"
		Card.Type.POWER:
			return "Pouvoir"
		_:
			return "Inconnu"
