class_name GoldUI
extends HBoxContainer

@export var run_stats: RunStats : set = set_stats

@onready var label = $Label


func _ready():
	label.text = "0"
	
func set_stats(new_value: RunStats) -> void:
	run_stats = new_value
	
	if not run_stats.gold_changed.is_connected(_update_gold):
		run_stats.gold_changed.connect(_update_gold)
		_update_gold()


func _update_gold() -> void:
	label.text = str(run_stats.gold)
