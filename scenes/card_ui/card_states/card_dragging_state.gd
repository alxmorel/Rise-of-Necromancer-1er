extends CardState
## La carte suit le curseur. En glisser-déposer, relâcher le clic la joue ;
## en mode clic, c'est le clic suivant. Clic droit : la carte revient en main.

func enter() -> void:
	var ui_layer := get_tree().get_first_node_in_group("ui_layer")
	if ui_layer:
		card_ui.reparent(ui_layer)

	card_ui.card_visuals.panel.set("theme_override_styles/panel", card_ui.DRAG_STYLEBOX)
	_follow_mouse()
	Events.card_drag_started.emit(card_ui)


func on_input(event: InputEvent) -> void:
	var mouse_motion := event is InputEventMouseMotion

	# La visée commence quand la souris a quitté la main (sinon elle s'annulerait aussitôt)
	var mouse_above_hand := CardUI.mouse_position.y < card_ui.parent.global_position.y
	if card_ui.card.is_single_targeted() and mouse_motion and mouse_above_hand and card_ui.targets.size() > 0:
		transition_requested.emit(self, CardState.State.AIMING)
		return

	if mouse_motion:
		_follow_mouse()
	elif event.is_action_pressed("right_mouse"):
		get_viewport().set_input_as_handled()
		transition_requested.emit(self, CardState.State.BASE)
	elif event.is_action_pressed("left_mouse") and card_ui.click_mode:
		get_viewport().set_input_as_handled()
		transition_requested.emit(self, CardState.State.RELEASED)
	elif event.is_action_released("left_mouse") and not card_ui.click_mode:
		get_viewport().set_input_as_handled()
		transition_requested.emit(self, CardState.State.RELEASED)


func _follow_mouse() -> void:
	# La carte est dans la couche d'interface : ses coordonnées sont celles de l'écran de jeu
	card_ui.global_position = CardUI.mouse_position - card_ui.pivot_offset


func exit() -> void:
	Events.card_drag_ended.emit(card_ui)
