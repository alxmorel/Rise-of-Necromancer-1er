class_name CardVisuals
extends Control

const STAR := "★"
const STAR_ON_COLOR := "#ffd84d"
const STAR_OFF_COLOR := "#4a4058"
const LEVEL_BONUS_COLOR := "#c9a6ff"

@export var card: Card : set = set_card

@onready var panel = $Panel
## Jauge en haut de la carte : sert maintenant à afficher le niveau de fusion (étoiles)
@onready var xp_progress: ProgressBar = $XPProgress
@onready var tooltip_label = $BgDescription/MarginContainer/TooltipLabel
@onready var level_label = $BgLvl/LevelLabel
@onready var cost = $BgCost/Cost
@onready var icon = $BgIcon/Icon
@onready var type_label = $BgType/TypeLabel
@onready var title_label = $BgTitle/TitleLabel
@onready var bg_title = $BgTitle

var stars_label: RichTextLabel
var _glow_tween: Tween


func _ready() -> void:
	xp_progress.show_percentage = false
	# Étoiles de niveau : dorées jusqu'au niveau atteint, grisées ensuite
	stars_label = RichTextLabel.new()
	stars_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stars_label.bbcode_enabled = true
	stars_label.scroll_active = false
	stars_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	stars_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stars_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	stars_label.add_theme_font_size_override("normal_font_size", 10)
	stars_label.add_theme_color_override("font_shadow_color", Color.BLACK)
	stars_label.add_theme_constant_override("shadow_offset_x", 1)
	stars_label.add_theme_constant_override("shadow_offset_y", 1)
	stars_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	xp_progress.add_child(stars_label)


func set_card(value: Card) -> void:
	if not is_node_ready():
		await ready
	card = value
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
	tooltip_label.text = _get_description()
	level_label.text = "Niv. %d" % card.level
	type_label.text = _get_type_text(card.type)
	xp_progress.max_value = Card.MAX_LEVEL
	xp_progress.value = card.level
	stars_label.text = "[color=%s]%s[/color][color=%s]%s[/color]" % [
		STAR_ON_COLOR, STAR.repeat(card.level), STAR_OFF_COLOR, STAR.repeat(Card.MAX_LEVEL - card.level)]
	_update_glow()


## Description de la carte, avec le bonus de niveau si elle a été fusionnée
func _get_description() -> String:
	var text: String = card.tooltip_text
	if card.level > 1:
		var bonus := "[color=%s]Niv. %d : effets +%d%%[/color]" % [LEVEL_BONUS_COLOR, card.level, card.get_level_bonus_percent()]
		if text.ends_with("[/center]"):
			text = text.trim_suffix("[/center]") + "\n" + bonus + "[/center]"
		else:
			text += "\n" + bonus
	return text


## Les cartes épiques et légendaires « respirent » pour se démarquer
func _update_glow() -> void:
	if _glow_tween:
		_glow_tween.kill()
		_glow_tween = null
	panel.self_modulate = Color.WHITE
	if card.rarity < Card.Rarity.EPIC:
		return
	_glow_tween = create_tween().set_loops()
	_glow_tween.tween_property(panel, "self_modulate", Color(1.6, 1.6, 1.6), 0.8).set_trans(Tween.TRANS_SINE)
	_glow_tween.tween_property(panel, "self_modulate", Color.WHITE, 0.8).set_trans(Tween.TRANS_SINE)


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
