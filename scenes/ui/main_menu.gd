extends Control

const CHAR_SELECTOR_SCREEN := preload("res://scenes/ui/character_selector.tscn")
const RUN_SCENE := preload("res://scenes/run/run.tscn")

@onready var continue_button: Button = %Continue
@onready var fullscreen_button: Button = %Fullscreen
@onready var necromancien = $Necromancien
@onready var enemy_rock = $EnemyRock
@onready var gobelin = $Gobelin


func _ready():
	get_tree().paused = false
	
	necromancien.play("idle")
	enemy_rock.play("idle")
	gobelin.play("idle")
	
	_update_fullscreen_text(DisplaySettings.is_fullscreen())
	DisplaySettings.fullscreen_changed.connect(_update_fullscreen_text)
	
	# Vérifier si une sauvegarde existe
	var save_state = GameSaveState.load_from_file("auto_save")
	if not save_state:
		continue_button.hide()
	
func _on_continue_pressed():
	
	# Créer un RunStartup pour continuer la partie
	var startup = RunStartup.new()
	startup.type = RunStartup.Type.CONTINUED_RUN
	
	var run_scene = RUN_SCENE.instantiate()
	run_scene.run_startup = startup
	
	# Charger la sauvegarde
	get_tree().root.add_child(run_scene)
	get_tree().current_scene = run_scene

	# Supprimer le menu principal
	queue_free()


func _on_new_run_pressed():
	get_tree().change_scene_to_packed(CHAR_SELECTOR_SCREEN)


func _on_fullscreen_pressed() -> void:
	DisplaySettings.toggle_fullscreen()


func _update_fullscreen_text(enabled: bool) -> void:
	fullscreen_button.text = "Fenêtré" if enabled else "Plein écran"


func _on_exit_pressed():
	get_tree().quit()
