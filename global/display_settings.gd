extends Node
## Réglages d'affichage (autoload DisplaySettings).
## Plein écran / fenêtré avec F11 ou Alt+Entrée, depuis n'importe quel écran.
## Le choix est mémorisé dans user://settings.cfg.

signal fullscreen_changed(enabled: bool)

const SETTINGS_PATH := "user://settings.cfg"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) == OK and config.get_value("display", "fullscreen", false):
		set_fullscreen(true, false)


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_fullscreen"):
		toggle_fullscreen()
		get_viewport().set_input_as_handled()


func is_fullscreen() -> bool:
	var mode := DisplayServer.window_get_mode()
	return mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN


func toggle_fullscreen() -> void:
	set_fullscreen(not is_fullscreen())


func set_fullscreen(enabled: bool, save := true) -> void:
	var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if enabled else DisplayServer.WINDOW_MODE_WINDOWED
	DisplayServer.window_set_mode(mode)
	if save:
		var config := ConfigFile.new()
		config.load(SETTINGS_PATH)
		config.set_value("display", "fullscreen", enabled)
		config.save(SETTINGS_PATH)
	fullscreen_changed.emit(enabled)
