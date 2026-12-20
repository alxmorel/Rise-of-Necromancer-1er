extends Node

#Card-related events
signal card_drag_started(card_ui: CardUI)
signal card_drag_ended(card_ui: CardUI)
signal card_aim_started(card_ui: CardUI)
signal card_aim_ended(card_ui: CardUI)
signal card_played(card: Card)
signal card_tooltip_requested(icon: Texture, text: String)
signal tooltip_hide_requested

# Player-related events
signal player_hand_drawn
signal player_hand_discarded
signal player_turn_ended
signal player_hit
signal player_died

# Enemy-related events
signal enemy_action_completed(enemy: Enemy)
signal enemy_turn_ended

# Battle-related events
signal battle_over_screen_requested(text: String, type: BattleOverPanel.Type)
signal battle_won

# Map-related events
signal map_exited(room: Room, saved_state: Dictionary)

# Shop-related events
signal shop_exited

# Campfire-related events
signal campfire_exited

# Battle Reward-related events
signal battle_reward_exited

# Treasure Room-related events
signal treasure_room_exited

# Progression-related events
signal player_xp_changed(xp: int, xp_to_next: int, level: int)
signal player_leveled_up(new_level: int, bonuses: Array[String])
signal talents_changed
signal essence_changed(amount: int)
signal collection_changed
signal card_discovered(card: Card)

# School interactions
signal talents_view_requested
signal atelier_requested
signal shop_requested
signal shop_changed
signal consumables_changed

# Portal related events
signal room_transition_requested(target_scene: String, direction: Vector2, spawn_point: String)
