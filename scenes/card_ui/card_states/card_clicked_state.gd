extends CardState

func enter() -> void:
	card_ui.drop_point_detector.monitoring = true
	card_ui.original_index = card_ui.get_index()

func on_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		# Un vrai déplacement : glisser-déposer
		if (event as InputEventMouseMotion).position.distance_to(card_ui.press_position) > CardUI.DRAG_START_DISTANCE:
			transition_requested.emit(self, CardState.State.DRAGGING)
	elif event.is_action_released("left_mouse"):
		# Simple clic : la carte est sélectionnée et suit le curseur jusqu'au clic suivant
		get_viewport().set_input_as_handled()
		card_ui.click_mode = true
		transition_requested.emit(self, CardState.State.DRAGGING)
	elif event.is_action_pressed("right_mouse"):
		transition_requested.emit(self, CardState.State.BASE)
