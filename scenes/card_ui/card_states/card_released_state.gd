extends CardState

var played: bool

func enter() -> void:
	played = false
	
	if not card_ui.targets.is_empty() and card_ui.char_stats.can_play_card(card_ui.card):
		Events.tooltip_hide_requested.emit()
		played = true
		card_ui.play()

func on_input(_event: InputEvent) -> void:
	if played:
		return
		
	transition_requested.emit(self, CardState.State.BASE)
