extends EnemyAction

@export var block := 6
var block_effect: BlockEffect

	
func perform_action() -> void:
	if not enemy or not target:
		return
	
	block_effect = BlockEffect.new()
	block_effect.amount = block
	block_effect.sound = sound
	block_effect.set_source(enemy)
	block_effect.execute([enemy])
	
	get_tree().create_timer(0.6, false).timeout.connect(
		func():
			Events.enemy_action_completed.emit(enemy)
	)
