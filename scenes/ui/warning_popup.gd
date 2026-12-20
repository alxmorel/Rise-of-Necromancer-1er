class_name WarningPopup
extends PopupPanel

@onready var label = %Label
@onready var timer = $Timer

func show_message(text: String, duration: float = 2.0) -> void:
	label.text = text
	popup_centered()
	timer.start(duration)

func _on_timer_timeout() -> void:
	hide() 
