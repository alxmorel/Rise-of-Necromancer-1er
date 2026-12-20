extends ModalView
## Boutique du marchand : cartes à l'unité (arrivage tous les quelques combats),
## boosters, consommables de combat, essence, et vente des cartes hors du deck.

const GRID_COLUMNS := 5
const GOLD_COLOR := Color(1.0, 0.85, 0.3)
const BOOSTER_REVEAL := preload("res://scenes/ui/booster_reveal.gd")

var _resources_label: Label
var _message_label: Label
var _tabs: TabContainer
var _cards_box: VBoxContainer
var _cards_grid: GridContainer
var _restock_label: Label
var _reroll_button: Button
var _boosters_box: VBoxContainer
var _consumables_box: VBoxContainer
var _sell_grid: GridContainer
var _reveal: Control
## Vente d'une carte rare ou mieux en attente de confirmation (second clic)
var _pending_sale := ""


func _init() -> void:
	super()
	name = "ShopView"
	title_label.text = "Boutique du marchand"
	content.custom_minimum_size = Vector2(880, 470)

	_resources_label = make_label("", 14, GOLD_COLOR)
	content.add_child(_resources_label)

	_tabs = TabContainer.new()
	_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(_tabs)

	# Onglet Cartes : étal + renouvellement
	_cards_box = VBoxContainer.new()
	_cards_box.name = "Cartes"
	_tabs.add_child(_cards_box)
	var restock_row := HBoxContainer.new()
	restock_row.add_theme_constant_override("separation", 16)
	_cards_box.add_child(restock_row)
	_restock_label = make_label("", 12, INFO_COLOR)
	_restock_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_restock_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	restock_row.add_child(_restock_label)
	_reroll_button = Button.new()
	_reroll_button.focus_mode = Control.FOCUS_NONE
	_reroll_button.add_theme_font_size_override("font_size", 12)
	_reroll_button.pressed.connect(_on_reroll)
	restock_row.add_child(_reroll_button)
	_cards_grid = make_scroll_grid(_cards_box, "Etal", GRID_COLUMNS)
	_cards_grid.get_parent().get_parent().size_flags_vertical = Control.SIZE_EXPAND_FILL

	_boosters_box = _make_list_tab("Boosters")
	_consumables_box = _make_list_tab("Consommables")
	_sell_grid = make_scroll_grid(_tabs, "Vente", GRID_COLUMNS)

	_message_label = make_label("", 14, OK_COLOR)
	_message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(_message_label)

	_reveal = BOOSTER_REVEAL.new()
	add_child(_reveal)


func _ready() -> void:
	Events.shop_requested.connect(_open_view)
	Events.shop_changed.connect(_refresh_if_visible)
	Events.collection_changed.connect(_refresh_if_visible)


func _input(event: InputEvent) -> void:
	# Échap ferme d'abord l'ouverture de booster, puis la boutique
	if _reveal.visible:
		return
	super(event)


func _make_list_tab(tab_title: String) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.name = tab_title
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_tabs.add_child(scroll)
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side in ["left", "top", "right"]:
		margin.add_theme_constant_override("margin_" + side, 14)
	scroll.add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	margin.add_child(box)
	return box


func _open_view() -> void:
	_message_label.text = ""
	_pending_sale = ""
	_refresh()
	open()


func _refresh_if_visible() -> void:
	if visible:
		_refresh()


func _refresh() -> void:
	if not Progression.is_bound():
		return
	var multiplier := Progression.get_price_multiplier()
	var price_note := "" if multiplier <= 1.0 else "      Prix : +%d %% (niveau %d)" % [roundi((multiplier - 1.0) * 100), Progression.progress.level]
	_resources_label.text = "Or : %d      Essence : %d ✦%s" % [Progression.get_gold(), Progression.progress.essence, price_note]
	_fill_cards()
	_fill_boosters()
	_fill_consumables()
	_fill_sell()


func _fill_cards() -> void:
	clear_children(_cards_grid)
	for offer in Progression.get_shop_stock():
		var card: Card = offer.card
		var sold: bool = offer.sold
		var can_buy: bool = not sold and Progression.get_gold() >= offer.price
		var info: String = Card.RARITY_NAMES[card.rarity]
		if not sold and not can_buy:
			info += "\nPas assez d'or"
		var button_text := "Vendu" if sold else "Acheter (%d or)" % offer.price
		var entry := make_card_entry(card, info, can_buy, button_text, _on_buy_card.bind(offer.index))
		if sold:
			entry.get_child(0).modulate = Color(0.35, 0.35, 0.4)
		_cards_grid.add_child(entry)
	var remaining := Progression.battles_until_restock()
	_restock_label.text = "Nouvel arrivage dans %d combat%s gagné%s." % [remaining, "s" if remaining > 1 else "", "s" if remaining > 1 else ""]
	_reroll_button.text = "Renouveler maintenant (%d or)" % Progression.get_reroll_price()
	_reroll_button.disabled = Progression.get_gold() < Progression.get_reroll_price()


func _fill_boosters() -> void:
	clear_children(_boosters_box)
	for booster_id in Progression.BOOSTER_ORDER:
		var booster: Dictionary = Progression.BOOSTERS[booster_id]
		var reason := Progression.get_booster_block_reason(booster_id)
		_boosters_box.add_child(_make_row(
			booster.name, booster.desc, reason,
			"Ouvrir (%d or)" % Progression.get_booster_price(booster_id),
			_on_buy_booster.bind(booster_id), Color(0.75, 0.55, 1.0)))
	_boosters_box.add_child(make_label("Les doublons obtenus servent à la fusion dans la salle d'alchimie.", 11, INFO_COLOR))


func _fill_consumables() -> void:
	clear_children(_consumables_box)
	for consumable_id in Progression.CONSUMABLE_ORDER:
		var item: Dictionary = Progression.CONSUMABLES[consumable_id]
		var description := "%s   Possédé : %d / %d" % [
			Progression.get_consumable_description(consumable_id),
			Progression.get_consumable_count(consumable_id), Progression.MAX_CONSUMABLE]
		_consumables_box.add_child(_make_row(
			item.name, description, Progression.get_consumable_block_reason(consumable_id),
			"Acheter (%d or)" % Progression.get_consumable_price(consumable_id),
			_on_buy_consumable.bind(consumable_id), Color(0.5, 0.95, 0.6)))
	var essence_reason := "" if Progression.get_gold() >= Progression.get_essence_pack_price() else "Pas assez d'or"
	_consumables_box.add_child(_make_row(
		"Fiole d'essence", "+%d essence pour fabriquer des cartes à l'atelier." % Progression.ESSENCE_PACK_AMOUNT,
		essence_reason, "Acheter (%d or)" % Progression.get_essence_pack_price(),
		_on_buy_essence, Color(0.5, 0.95, 1.0)))
	_consumables_box.add_child(make_label("Les consommables s'utilisent pendant votre tour de combat (boutons à gauche de l'écran).", 11, INFO_COLOR))


func _fill_sell() -> void:
	clear_children(_sell_grid)
	for stack in Progression.get_stacks():
		if not Progression.can_recycle(stack):
			continue
		var card: Card = stack.card
		var spare: int = stack.cards.size() - stack.in_deck
		var button_text := "Confirmer ?" if _pending_sale == stack.key else "Vendre (+%d or)" % Progression.get_sell_value(card)
		_sell_grid.add_child(make_card_entry(card, "%d hors du deck" % spare, true, button_text, _on_sell.bind(stack.key)))
	if _sell_grid.get_child_count() == 0:
		_sell_grid.add_child(make_label("Aucune carte hors du deck à vendre.", 14, INFO_COLOR))


## Ligne d'article : nom, description, raison du blocage éventuelle et bouton
func _make_row(item_name: String, description: String, reason: String, button_text: String, action: Callable, name_color: Color) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.add_child(make_label(item_name, 18, name_color))
	var desc := make_label(description, 12, INFO_COLOR)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texts.add_child(desc)
	if reason != "":
		texts.add_child(make_label(reason, 11, BLOCKED_COLOR))
	row.add_child(texts)
	var button := Button.new()
	button.text = button_text
	button.disabled = reason != ""
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(190, 40)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.pressed.connect(action)
	row.add_child(button)
	return row


func _on_buy_card(index: int) -> void:
	var card := Progression.buy_shop_card(index)
	if card:
		_show_message("%s rejoint votre collection !" % card.title, OK_COLOR)
		Progression.request_save()


func _on_reroll() -> void:
	if Progression.reroll_shop():
		_show_message("Le marchand déballe de nouvelles cartes.", OK_COLOR)
		Progression.request_save()


func _on_buy_booster(booster_id: String) -> void:
	var cards := Progression.buy_booster(booster_id)
	if cards.is_empty():
		return
	Progression.request_save()
	_reveal.reveal(Progression.BOOSTERS[booster_id].name, cards)


func _on_buy_consumable(consumable_id: String) -> void:
	if Progression.buy_consumable(consumable_id):
		_show_message("%s achetée." % Progression.CONSUMABLES[consumable_id].name, OK_COLOR)
		Progression.request_save()


func _on_buy_essence() -> void:
	if Progression.buy_essence_pack():
		_show_message("+%d essence" % Progression.ESSENCE_PACK_AMOUNT, Color(0.5, 0.95, 1.0))
		Progression.request_save()


func _on_sell(key: String) -> void:
	var stack := Progression.get_card_stack(key)
	if not stack.is_empty() and (stack.card as Card).rarity >= Card.Rarity.RARE and _pending_sale != key:
		_pending_sale = key
		_show_message("Carte précieuse : cliquez à nouveau pour confirmer la vente.", Color(1.0, 0.8, 0.4))
		_refresh()
		return
	_pending_sale = ""
	var gained := Progression.sell(key)
	if gained > 0:
		_show_message("+%d or" % gained, GOLD_COLOR)
		Progression.request_save()


func _show_message(text: String, color: Color) -> void:
	_message_label.text = text
	_message_label.add_theme_color_override("font_color", color)
	_message_label.pivot_offset = _message_label.size / 2.0
	_message_label.scale = Vector2(1.3, 1.3)
	create_tween().tween_property(_message_label, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK)
