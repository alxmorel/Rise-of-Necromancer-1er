class_name CardPileView
extends Control

const CARD_MENU_UI_SCENE := preload("res://scenes/ui/card_menu_ui.tscn")
const MENU_CARD_SIZE := Vector2(130, 190)

@export var deck_pile: CardPile
@export var card_pile: CardPile

@onready var title = %Title
@onready var cards = %Cards
@onready var card_tooltip_popup = %CardTooltipPopup
@onready var back_button = %BackButton
@onready var deck_cards = %DeckCards
@onready var deck_section = %DeckSection
@onready var deck_label: Label = %DeckLabel
@onready var collection_label: Label = %CollectionLabel
@onready var warning_popup: WarningPopup = $WarningPopup

func _ready():
	back_button.pressed.connect(_on_back_button_pressed)
			
	for card: Node in deck_cards.get_children():
		card.queue_free()
		
	for card: Node in cards.get_children():
		card.queue_free()

	card_tooltip_popup.hide_tooltip()
	
	if warning_popup:
		warning_popup.hide()
	
func _input(event: InputEvent) -> void:
	if not visible or not event.is_action_pressed("ui_cancel"):
		return
	if card_tooltip_popup.visible:
		card_tooltip_popup.hide_tooltip()
	else:
		# Même vérification que le bouton Retour (deck complet obligatoire)
		_on_back_button_pressed()


func show_current_view(new_title: String, randomized: bool = false, show_deck: bool = true, editable: bool = false)-> void:
	for card: Node in deck_cards.get_children():
		card.queue_free()
	
	for card: Node in cards.get_children():
		card.queue_free()
		
	card_tooltip_popup.hide_tooltip()
	title.text = new_title
	
	deck_section.visible = show_deck
	
	if not show_deck:
	# Mode simple pour draw_pile et discard_pile
		_update_view.call_deferred(randomized)
	else:
		_update_view_deck.call_deferred(randomized)

func _update_view(randomized: bool) -> void:
	if not card_pile:
		return
		
	for card in card_pile.cards:
		var new_card := CARD_MENU_UI_SCENE.instantiate() as CardMenuUI
		cards.add_child(new_card)
		#new_card.custom_minimum_size = Vector2(0, 250)
		new_card.card = card
		new_card.tooltip_requested.connect(card_tooltip_popup.show_tooltip)
		new_card.set_count(1)
		new_card.show_add_button(false)
		new_card.show_remove_button(false)
		show()

func _update_view_deck(_randomized: bool) -> void:
	if not card_pile or not deck_pile:
		return

	var deck_size := Progression.get_deck_size()

	# Deck : chaque exemplaire séparément
	for card: Card in deck_pile.cards:
		var new_card := _add_menu_card(deck_cards, card)
		new_card.show_remove_button(true)
		new_card.remove_from_deck_requested.connect(_on_remove_from_deck_requested)

	# Collection : exemplaires hors du deck, regroupés par carte et par niveau
	var groups := {}
	var group_order: Array[String] = []
	for card: Card in card_pile.cards:
		if deck_pile.cards.has(card):
			continue
		var key := card.get_stack_key()
		if not groups.has(key):
			groups[key] = []
			group_order.append(key)
		groups[key].append(card)
	group_order.sort_custom(func(a: String, b: String):
		var ca: Card = groups[a][0]
		var cb: Card = groups[b][0]
		if ca.rarity != cb.rarity:
			return ca.rarity > cb.rarity
		return ca.title < cb.title if ca.title != cb.title else ca.level > cb.level)

	for key in group_order:
		var copies: Array = groups[key]
		var new_card := _add_menu_card(cards, copies[0])
		new_card.set_count(copies.size())
		new_card.show_add_button(true)
		new_card.add_to_deck_requested.connect(_on_add_to_deck_requested)

	deck_label.text = "Deck (%d/%d) - cliquez sur - pour retirer une carte" % [deck_pile.cards.size(), deck_size]
	if group_order.is_empty():
		collection_label.text = "Collection - aucune autre carte (gagnez-en en combat)"
	else:
		collection_label.text = "Collection - cliquez sur + pour ajouter au deck"
	show()


func _add_menu_card(container: Control, card: Card) -> CardMenuUI:
	var new_card := CARD_MENU_UI_SCENE.instantiate() as CardMenuUI
	container.add_child(new_card)
	new_card.custom_minimum_size = MENU_CARD_SIZE
	new_card.card = card
	new_card.tooltip_requested.connect(card_tooltip_popup.show_tooltip)
	new_card.set_count(0)
	new_card.show_remove_button(false)
	new_card.show_add_button(false)
	return new_card


func _refresh_deck_view() -> void:
	for child in deck_cards.get_children():
		child.queue_free()
	for child in cards.get_children():
		child.queue_free()
	_update_view_deck(false)


func _on_remove_from_deck_requested(card: Card) -> void:
	# Comparaison par identité : on retire exactement cet exemplaire
	var card_index := deck_pile.cards.find(card)
	if card_index == -1:
		return
	deck_pile.cards.remove_at(card_index)
	deck_pile.card_pile_size_changed.emit(deck_pile.cards.size())
	_refresh_deck_view()


func _on_add_to_deck_requested(card: Card) -> void:
	var deck_size := Progression.get_deck_size()
	if deck_pile.cards.size() >= deck_size:
		warning_popup.show_message("Le deck ne peut pas contenir plus de %d cartes !" % deck_size)
		return
	if deck_pile.cards.has(card):
		return
	deck_pile.add_card(card)
	_refresh_deck_view()


## Nombre de cartes exigé : un deck complet, sauf si la collection est trop petite
func _get_required_deck_size() -> int:
	return mini(Progression.get_deck_size(), card_pile.cards.size()) if card_pile else 0


func _on_back_button_pressed() -> void:
	if deck_pile and deck_section.visible:
		var required := _get_required_deck_size()
		if deck_pile.cards.size() < required:
			warning_popup.show_message("Votre deck doit contenir %d cartes !" % required)
			return
	hide()
