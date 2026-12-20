extends ModalView
## Atelier de fusion (salle d'alchimie) : fusionner des doublons, recycler en essence,
## fabriquer des cartes découvertes (codex).

const CARD_MENU_UI_SCENE := preload("res://scenes/ui/card_menu_ui.tscn")
const ENTRY_WIDTH := 150
const MENU_CARD_SIZE := Vector2(130, 190)
const GRID_COLUMNS := 5
const OK_COLOR := Color(0.55, 1.0, 0.6)
const INFO_COLOR := Color(0.8, 0.75, 0.9)
const BLOCKED_COLOR := Color(1.0, 0.55, 0.5)

var _resources_label: Label
var _message_label: Label
var _tabs: TabContainer
var _fusion_grid: GridContainer
var _recycle_grid: GridContainer
var _craft_grid: GridContainer
## Recyclage d'une carte rare ou mieux en attente de confirmation (second clic)
var _pending_recycle := ""


func _init() -> void:
	super()
	name = "AtelierView"
	title_label.text = "Atelier de fusion"
	content.custom_minimum_size = Vector2(880, 470)

	_resources_label = make_label("", 14, Color(1.0, 0.85, 0.3))
	content.add_child(_resources_label)

	_tabs = TabContainer.new()
	_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(_tabs)
	_fusion_grid = _add_tab("Fusion")
	_recycle_grid = _add_tab("Recyclage")
	_craft_grid = _add_tab("Fabrication (codex)")

	_message_label = make_label("", 14, OK_COLOR)
	_message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(_message_label)


func _ready() -> void:
	Events.atelier_requested.connect(_open_view)


func _add_tab(tab_title: String) -> GridContainer:
	var scroll := ScrollContainer.new()
	scroll.name = tab_title
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_tabs.add_child(scroll)
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left", 8)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_right", 16)
	scroll.add_child(margin)
	var grid := GridContainer.new()
	grid.columns = GRID_COLUMNS
	grid.add_theme_constant_override("h_separation", 22)
	grid.add_theme_constant_override("v_separation", 22)
	margin.add_child(grid)
	return grid


func _open_view() -> void:
	_message_label.text = ""
	_pending_recycle = ""
	_refresh()
	open()


func _refresh() -> void:
	if not Progression.is_bound():
		return
	var gold := Progression.run_stats.gold if Progression.run_stats else 0
	_resources_label.text = "Or : %d      Essence : %d ✦      Fusion : %d exemplaires identiques = 1 niveau de plus (max %d)" % [
		gold, Progression.progress.essence, Card.FUSION_COPIES, Card.MAX_LEVEL]
	_fill_fusion()
	_fill_recycle()
	_fill_craft()


func _clear(grid: GridContainer) -> void:
	for child in grid.get_children():
		grid.remove_child(child)
		child.queue_free()


func _fill_fusion() -> void:
	_clear(_fusion_grid)
	var stacks := Progression.get_stacks()
	# Les fusions possibles d'abord
	stacks.sort_custom(func(a, b):
		return Progression.get_fusion_block_reason(a) == "" and Progression.get_fusion_block_reason(b) != "")
	for stack in stacks:
		var card: Card = stack.card
		var reason := Progression.get_fusion_block_reason(stack)
		var info := "x%d / %d   Niv. %d → %d" % [stack.cards.size(), Card.FUSION_COPIES, card.level, mini(card.level + 1, Card.MAX_LEVEL)]
		if reason != "":
			info += "\n" + reason
		var button_text := "Fusionner (%d or)" % Progression.get_fusion_cost(card)
		_add_entry(_fusion_grid, card, info, reason == "", button_text, _on_fuse.bind(stack.key))


func _fill_recycle() -> void:
	_clear(_recycle_grid)
	for stack in Progression.get_stacks():
		if not Progression.can_recycle(stack):
			continue
		var card: Card = stack.card
		var spare: int = stack.cards.size() - stack.in_deck
		var info := "%d hors du deck" % spare
		var button_text := "Recycler (+%d ✦)" % Progression.get_recycle_value(card)
		if _pending_recycle == stack.key:
			button_text = "Confirmer ?"
		_add_entry(_recycle_grid, card, info, true, button_text, _on_recycle.bind(stack.key))
	if _recycle_grid.get_child_count() == 0:
		_recycle_grid.add_child(make_label("Aucune carte hors du deck à recycler.", 14, INFO_COLOR))


func _fill_craft() -> void:
	_clear(_craft_grid)
	for template: Card in Progression.get_codex():
		var discovered := Progression.is_discovered(template)
		var reason := Progression.get_craft_block_reason(template)
		var info: String = Card.RARITY_NAMES[template.rarity] if discovered else "??? (pas encore découverte)"
		if discovered and reason != "":
			info += "\n" + reason
		var entry := _add_entry(_craft_grid, template, info, reason == "", "Fabriquer (%d ✦)" % Progression.get_craft_cost(template), _on_craft.bind(template))
		if not discovered:
			# Silhouette : la carte reste mystérieuse tant qu'elle n'a pas été obtenue
			entry.get_child(0).modulate = Color.BLACK


func _add_entry(grid: GridContainer, card: Card, info: String, enabled: bool, button_text: String, action: Callable) -> VBoxContainer:
	var entry := VBoxContainer.new()
	entry.custom_minimum_size = Vector2(ENTRY_WIDTH, 0)
	entry.add_theme_constant_override("separation", 6)
	grid.add_child(entry)

	var menu_card := CARD_MENU_UI_SCENE.instantiate() as CardMenuUI
	menu_card.custom_minimum_size = MENU_CARD_SIZE
	entry.add_child(menu_card)
	menu_card.card = card
	menu_card.show_add_button(false)
	menu_card.show_remove_button(false)

	var label := make_label(info, 11, INFO_COLOR if enabled else BLOCKED_COLOR)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(ENTRY_WIDTH, 0)
	entry.add_child(label)

	var button := Button.new()
	button.text = button_text
	button.disabled = not enabled
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 12)
	button.pressed.connect(action)
	entry.add_child(button)
	return entry


func _on_fuse(key: String) -> void:
	var result := Progression.fuse(key)
	if result:
		_show_message("Fusion réussie : %s passe au niveau %d !" % [result.title, result.level], OK_COLOR)
		Progression.request_save()
	_refresh()


func _on_recycle(key: String) -> void:
	var stack := Progression.get_card_stack(key)
	if not stack.is_empty() and (stack.card as Card).rarity >= Card.Rarity.RARE and _pending_recycle != key:
		_pending_recycle = key
		_show_message("Carte précieuse : cliquez à nouveau pour confirmer le recyclage.", Color(1.0, 0.8, 0.4))
		_refresh()
		return
	_pending_recycle = ""
	var gained := Progression.recycle(key)
	if gained > 0:
		_show_message("+%d essence" % gained, Color(0.5, 0.95, 1.0))
		Progression.request_save()
	_refresh()


func _on_craft(template: Card) -> void:
	var card := Progression.craft(template)
	if card:
		_show_message("%s rejoint votre collection !" % card.title, OK_COLOR)
		Progression.request_save()
	_refresh()


func _show_message(text: String, color: Color) -> void:
	_message_label.text = text
	_message_label.add_theme_color_override("font_color", color)
	_message_label.pivot_offset = _message_label.size / 2.0
	_message_label.scale = Vector2(1.3, 1.3)
	create_tween().tween_property(_message_label, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK)
