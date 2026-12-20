extends CardState

func enter() -> void:
	if not card_ui.is_node_ready():
		await card_ui.ready
		
	if card_ui.tween and card_ui.tween.is_running():
		card_ui.tween.kill()
		
	card_ui.card_visuals.panel.set("theme_override_styles/panel", card_ui.BASE_STYLEBOX)
	card_ui.reparent_requested.emit(card_ui)
	card_ui.pivot_offset = Vector2.ZERO
	Events.tooltip_hide_requested.emit()
	
func on_gui_input(event: InputEvent) -> void:
	if not card_ui.playable or card_ui.disabled:
		return
	
	if event.is_action_pressed("left_mouse"):
		# Clic possible sur toute la carte agrandie : on garde la prise à l'intérieur de la carte normale
		var grab := card_ui.get_global_mouse_position() - card_ui.global_position
		card_ui.pivot_offset = grab.clamp(Vector2.ZERO, card_ui.size)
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
