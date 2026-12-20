extends CardState

func enter() -> void:
	if not card_ui.is_node_ready():
		await card_ui.ready

	if card_ui.tween and card_ui.tween.is_running():
		card_ui.tween.kill()

	card_ui.click_mode = false
	card_ui.card_visuals.panel.set("theme_override_styles/panel", card_ui.BASE_STYLEBOX)
	card_ui.reparent_requested.emit(card_ui)
	card_ui.pivot_offset = Vector2.ZERO
	Events.tooltip_hide_requested.emit()


## Le clic est détecté ici plutôt que via gui_input : toute la carte agrandie est
## cliquable, et la prise ne dépend pas de l'état interne de l'interface de Godot
## (qui pouvait ignorer les clics après qu'une carte a été jouée).
func on_input(event: InputEvent) -> void:
	if not event.is_action_pressed("left_mouse"):
		return
	if CardUI.hovered_card != card_ui or not card_ui.playable or card_ui.disabled:
		return
	if not card_ui.is_inside_tree() or not card_ui._has_point(card_ui.make_input_local(event).position):
		return
	get_viewport().set_input_as_handled()
	# On garde la prise à l'intérieur de la carte normale (la carte agrandie est plus grande)
	var grab: Vector2 = event.position - card_ui.get_global_transform_with_canvas().origin
	card_ui.pivot_offset = grab.clamp(Vector2.ZERO, card_ui.size)
	card_ui.press_position = event.position
	transition_requested.emit(self, CardState.State.CLICKED)

func exit() -> void:
	card_ui.set_hover_zoom(false)

func on_mouse_entered() -> void:
	if card_ui.disabled:
		return
	# Zoom de lecture même si la carte n'est pas jouable
	card_ui.set_hover_zoom(true)
	if not card_ui.playable:
		return

	# Pas de popup de texte en haut de l'écran : la carte agrandie suffit
	card_ui.card_visuals.panel.set("theme_override_styles/panel", card_ui.HOVER_STYLEBOX)

func on_mouse_exited() -> void:
	card_ui.set_hover_zoom(false)
	if not card_ui.playable or card_ui.disabled:
		return

	card_ui.card_visuals.panel.set("theme_override_styles/panel", card_ui.BASE_STYLEBOX)
	Events.tooltip_hide_requested.emit()
