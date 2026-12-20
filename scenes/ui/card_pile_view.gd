class_name CardPileView
extends Control

const CARD_MENU_UI_SCENE := preload("res://scenes/ui/card_menu_ui.tscn")
const DECK_SIZE := 10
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
		# Même vérification que le bouton Retour (deck de 10 cartes obligatoire)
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

func _update_view_deck(randomized: bool) -> void:
	if not card_pile or not deck_pile:
		return
		
	# Synchroniser l'XP des cartes
	for deck_card in deck_pile.cards:
		for all_card in card_pile.cards:
			if deck_card.id == all_card.id:
				# Synchroniser les données d'XP
				all_card.level = deck_card.level
				all_card.current_xp = deck_card.current_xp
				all_card.xp_to_next_level = deck_card.xp_to_next_level
				all_card.times_played = deck_card.times_played
				# Mettre à jour le dictionnaire statique
				Card.cards_xp[all_card.id] = {
					"current_xp": deck_card.current_xp,
					"level": deck_card.level,
					"xp_to_next_level": deck_card.xp_to_next_level,
					"times_played": deck_card.times_played
				}
				break

	# Compter d'abord toutes les cartes disponibles
	var card_counts := {}
	var all_cards := card_pile.cards.duplicate()
	if randomized:
		all_cards.shuffle()
		
	for card in all_cards:
		if card.id not in card_counts:
			card_counts[card.id] = {"card": card, "count": 1}
		else:
			card_counts[card.id]["count"] += 1
	
	# Retirer les cartes présentes dans le deck du compteur
	var _deck_cards := deck_pile.cards.duplicate()
	for card in _deck_cards:
		if card.id in card_counts:
			card_counts[card.id]["count"] -= 1
			# Si plus aucune carte disponible, retirer l'entrée
			if card_counts[card.id]["count"] <= 0:
				card_counts.erase(card.id)
	
	# Afficher les cartes du deck individuellement
	for card in _deck_cards:
		var new_card := CARD_MENU_UI_SCENE.instantiate() as CardMenuUI
		deck_cards.add_child(new_card)
		new_card.custom_minimum_size = MENU_CARD_SIZE
		new_card.card = card
		new_card.tooltip_requested.connect(card_tooltip_popup.show_tooltip)
		new_card.set_count(0)
		new_card.show_remove_button(true)
		new_card.show_add_button(false)
		new_card.remove_from_deck_requested.connect(_on_remove_from_deck_requested)


	deck_label.text = "Deck (%d/%d) - cliquez sur - pour retirer une carte" % [_deck_cards.size(), DECK_SIZE]
	if card_counts.is_empty():
		collection_label.text = "Collection - aucune autre carte (gagnez-en en combat)"
	else:
		collection_label.text = "Collection - cliquez sur + pour ajouter au deck"

	# Afficher les cartes restantes avec leur compte
	for card_data in card_counts.values():
		var new_card := CARD_MENU_UI_SCENE.instantiate() as CardMenuUI
		cards.add_child(new_card)
		new_card.custom_minimum_size = MENU_CARD_SIZE
		new_card.card = card_data["card"]
		new_card.tooltip_requested.connect(card_tooltip_popup.show_tooltip)
		new_card.set_count(card_data["count"])
		new_card.show_add_button(true)
		new_card.show_remove_button(false)
		new_card.add_to_deck_requested.connect(_on_add_to_deck_requested)
	
	show()
	
	
func _on_remove_from_deck_requested(card: Card) -> void:
	# Trouver et retirer la carte spécifique du deck
	var card_index = deck_pile.cards.find(card)
	if card_index != -1:
		# Retirer la carte du deck
		deck_pile.cards.remove_at(card_index)
		deck_pile.card_pile_size_changed.emit(deck_pile.cards.size())
		
		# Nettoyer l'affichage actuel
		for child in deck_cards.get_children():
			child.queue_free()
		for child in cards.get_children():
			child.queue_free()
			
		# Mettre à jour l'affichage
		_update_view_deck(false)

func _on_add_to_deck_requested(card: Card) -> void:
	if deck_pile.cards.size() >= DECK_SIZE:
		warning_popup.show_message("Le deck ne peut pas contenir plus de %d cartes !" % DECK_SIZE)
		return
		
	# Ajouter la carte au deck
	deck_pile.add_card(card)
	deck_pile.card_pile_size_changed.emit(deck_pile.cards.size())
	
	# Nettoyer l'affichage actuel
	for child in deck_cards.get_children():
		child.queue_free()
	for child in cards.get_children():
		child.queue_free()
		
	# Mettre à jour l'affichage
	_update_view_deck(false)


func _on_back_button_pressed() -> void:
	if deck_pile and deck_section.visible:
		if deck_pile.cards.size() < DECK_SIZE:
			warning_popup.show_message("Votre deck doit contenir %d cartes !" % DECK_SIZE)
			return
	
	# Si le deck est complet ou si on n'est pas en mode deck (draw_pile/discard_pile)
	
	hide()
