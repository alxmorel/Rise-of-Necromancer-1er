class_name ShopKeeper
extends NPCBase

signal shop_opened
signal shop_closed

func _ready() -> void:
	super()
	assert(dialogue_data and dialogue_data.is_shop_keeper, "ShopKeeper needs DialogueData with is_shop_keeper=true")

func _handle_shop_interaction() -> void:
	if current_line == 0:
		shop_opened.emit()
