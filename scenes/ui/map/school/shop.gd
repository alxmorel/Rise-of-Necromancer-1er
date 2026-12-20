extends BaseRoom

@onready var shop_keeper = $ShopKeeper
@onready var dialog_box = $DialogBox

func _ready() -> void:
	shop_keeper.shop_opened.connect(_on_shop_opened)
	shop_keeper.shop_closed.connect(_on_shop_closed)
	shop_keeper.dialogue_started.connect(_on_dialogue_started)
	shop_keeper.dialogue_finished.connect(_on_dialogue_finished)

func initialize_room_type() -> void:
	room_type = Room.Type.SHOP

func _on_shop_opened() -> void:
	# Ouvrir l'interface de la boutique
	print("Boutique ouverte")

func _on_shop_closed() -> void:
	# Fermer l'interface de la boutique
	print("Boutique fermée")
	
func _on_dialogue_started(text: String, npc: NPCBase) -> void:
	dialog_box.show_dialogue(text, npc)

func _on_dialogue_finished() -> void:
	dialog_box.hide_dialogue()
 
