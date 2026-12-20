class_name CardUI
extends Control

signal reparent_requested(which_card_ui: CardUI)

const BASE_STYLEBOX := preload("res://scenes/card_ui/card_base_stylebox.tres")
const DRAG_STYLEBOX := preload("res://scenes/card_ui/card_dragging_stylebox.tres")
const HOVER_STYLEBOX := preload("res://scenes/card_ui/card_hover_stylebox.tres")
const HOVER_SCALE := 1.6
const HOVER_LIFT := 45.0
const HOVER_DURATION := 0.12

@export var card: Card : set = _set_card
@export var char_stats: CharacterStats : set = _set_char_stats

@onready var card_visuals = $CardVisuals

@onready var drop_point_detector: Area2D = $DropPointDetector
@onready var card_state_machine: CardStateMachine = $CardStateMachine as CardStateMachine
@onready var targets: Array[Node] = []

var original_index := 0
var parent: Control
var tween: Tween
var hover_tween: Tween

## Carte actuellement agrandie au survol (une seule à la fois)
static var hovered_card: CardUI
## Au-delà de cette distance (pixels) depuis le clic, la carte est glissée ;
## en dessous, c'est un simple clic qui sélectionne la carte (mode clic).
const DRAG_START_DISTANCE := 8.0
## Mode clic : la carte suit le curseur après un clic, un second clic la joue
var click_mode := false
var press_position := Vector2.ZERO
## Dernière position connue de la souris (coordonnées de l'écran de jeu), lue dans les événements
static var mouse_position := Vector2.ZERO
var playable := true : set = _set_playable
var disabled := false

func _ready() -> void:
	Events.card_aim_started.connect(_on_card_drag_or_aiming_started)
	Events.card_drag_started.connect(_on_card_drag_or_aiming_started)
	Events.card_aim_ended.connect(_on_card_drag_or_aim_ended)
	Events.card_drag_ended.connect(_on_card_drag_or_aim_ended)
	# Toute la souris passe par CardUI (voir _has_point) : les visuels ne la captent pas
	_ignore_mouse(card_visuals)
	card_state_machine.init(self)


func _ignore_mouse(node: Node) -> void:
	if node is Control:
		node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child in node.get_children():
		_ignore_mouse(child)


## Zone cliquable : la carte agrandie entière quand elle est survolée, et les cartes
## voisines laissent passer la souris là où la carte agrandie les recouvre.
func _has_point(point: Vector2) -> bool:
	var own_rect := Rect2(Vector2.ZERO, size)
	if hovered_card == self:
		return own_rect.has_point(point) or get_visual_rect().has_point(point)
	if is_instance_valid(hovered_card) and hovered_card.is_inside_tree():
		var point_in_hovered := hovered_card.get_global_transform().affine_inverse() * (get_global_transform() * point)
		if hovered_card.get_visual_rect().has_point(point_in_hovered):
			return false
	return own_rect.has_point(point)


## Rectangle réellement affiché par la carte (zoom compris), en coordonnées locales
func get_visual_rect() -> Rect2:
	return card_visuals.get_transform() * Rect2(Vector2.ZERO, card_visuals.size)
	
	
func _input(event: InputEvent) -> void:
	if event is InputEventMouse:
		mouse_position = event.position
	card_state_machine.on_input(event)
	
	
func animate_to_position(new_position: Vector2, duration: float) -> void:
	tween = create_tween().set_trans(Tween.TRANS_CIRC).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "global_position", new_position, duration)
	
## Agrandit la carte au survol pour lire son texte (grossit vers le haut)
func set_hover_zoom(enabled: bool) -> void:
	if not is_node_ready():
		return
	if hover_tween and hover_tween.is_running():
		hover_tween.kill()

	z_index = 10 if enabled else 0
	if enabled:
		hovered_card = self
	elif hovered_card == self:
		hovered_card = null
	card_visuals.pivot_offset = Vector2(card_visuals.size.x / 2, card_visuals.size.y)
	hover_tween = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	hover_tween.tween_property(card_visuals, "scale", Vector2.ONE * (HOVER_SCALE if enabled else 1.0), HOVER_DURATION)
	hover_tween.tween_property(card_visuals, "position:y", -HOVER_LIFT if enabled else 0.0, HOVER_DURATION)


func play() -> void:
	if not card or not char_stats.can_play_card(card):
		return
	card.play(targets, char_stats)
	queue_free()
	
func _on_gui_input(event: InputEvent) -> void:
	card_state_machine.on_gui_input(event)


func _on_mouse_entered() -> void:
	card_state_machine.on_mouse_entered()

	
func _on_mouse_exited() -> void:
	card_state_machine.on_mouse_exited()


func _set_card(value: Card) -> void:
	if not is_node_ready():
		await ready
	
	card = value
	card_visuals.card = card
	_update_playable()

func _set_playable(value: bool) -> void:
	playable = value
	if not playable:
		card_visuals.cost.add_theme_color_override("font_color", Color.RED)
		card_visuals.icon.modulate = Color(1, 1, 1, 0.5)
	else:
		card_visuals.cost.remove_theme_color_override("font_color")
		card_visuals.icon.modulate = Color(1, 1, 1, 1)


func _set_char_stats(value: CharacterStats) -> void:
	char_stats = value
	char_stats.stats_changed.connect(_on_char_stats_changed)
	_update_playable()


## Une carte piochée doit tout de suite savoir si les PA suffisent
func _update_playable() -> void:
	if card and char_stats and is_node_ready():
		playable = char_stats.can_play_card(card)
	
	
func _on_drop_point_detector_area_entered(area):
	if not targets.has(area):
		targets.append(area)


func _on_drop_point_detector_area_exited(area):
	targets.erase(area)

func _on_card_drag_or_aiming_started(user_card: CardUI) -> void:
	if user_card == self:
		return
	disabled = true

func _on_card_drag_or_aim_ended(_card: CardUI) -> void:
	disabled = false
	_update_playable()

func _on_char_stats_changed() -> void:
	_update_playable()
