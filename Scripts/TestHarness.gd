extends Control

var player: Combatant
var enemy: Combatant
var player_controller: PlayerController
var encounter: Encounter

var _hand_box: HBoxContainer
var _log: RichTextLabel
var _status_label: Label
var _end_turn_btn: Button

func _ready() -> void:
	_build_ui()
	player = _build_player()
	enemy = _build_enemy()
	
	player_controller = PlayerController.new()
	player_controller.combatant = player
	add_child(player_controller)
	player_controller.hand_changed.connect(_on_hand_changed)
	player_controller.energy_changed.connect(_on_energy_changed)
	player_controller.card_play_failed.connect(_on_card_play_failed)
	
	encounter = Encounter.new()
	encounter.player_controller = player_controller
	add_child(encounter)
	encounter.log_message.connect(_append_log)
	encounter.encounter_won.connect(func(): _append_log("[b]You win![/b]"))
	encounter.encounter_lost.connect(func(): _append_log("[b]You lose.[/b]"))
	
	player.hp_changed.connect(func(_hp, _max): _update_status())
	enemy.hp_changed.connect(func(_hp, _max): _update_status())
	
	_update_status()
	encounter.start([player, enemy])

func _make_card(_name: String, cost: int, power: int, effect: CardEffect) -> CardData:
	var c := CardData.new()
	c.id = _name.to_snake_case()
	c.display_name = _name
	c.energy_cost = cost
	c.base_power = power
	c.effect = effect
	return c

func _build_player() -> Combatant:
	var atk_effect := DamageEffect.new()
	var atk_card := _make_card("Basic Attack", 1, 4, atk_effect)
	
	var block_effect := BuffEffect.new()
	block_effect.stat = BuffEffect.Stat.BLOCK
	block_effect.amount = 4
	block_effect.duration_turns = 1
	var block_card := _make_card("Basic Block", 1, 0, block_effect)
	
	var reorder_effect := ReorderTurnEffect.new()
	reorder_effect.extra_turns_for_source = 1
	var quickstep_card := _make_card("Quick Step", 1, 0, reorder_effect)
	
	var p := Combatant.new("Player", Combatant.Faction.PLAYER, 30)
	for i in 4: p.deck.append(atk_card.duplicate(true))
	for i in 4: p.deck.append(block_card.duplicate(true))
	for i in 2: p.deck.append(quickstep_card.duplicate(true))
	p.deck.shuffle()
	return p

func _build_enemy() -> Combatant:
	var claw_effect := DamageEffect.new()
	var claw_card := _make_card("Goblin Claw", 0, 3, claw_effect)
	
	var e := Combatant.new("Goblin", Combatant.Faction.ENEMY, 10)
	for i in 6: e.deck.append(claw_card.duplicate(true))
	return e

func _build_ui() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_bottom", 16)
	add_child(margin)
	
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	margin.add_child(vbox)
	
	_status_label = Label.new()
	_status_label.add_theme_color_override("font_color", Color(0, 0, 0))
	vbox.add_child(_status_label)
	
	_log = RichTextLabel.new()
	_log.bbcode_enabled = true
	_log.custom_minimum_size = Vector2(0, 200)
	_log.scroll_following = true
	_log.push_color(Color(0, 0, 0))
	vbox.add_child(_log)
	
	_hand_box = HBoxContainer.new()
	_hand_box.add_theme_constant_override("separation", 0)
	vbox.add_child(_hand_box)
	
	_end_turn_btn = Button.new()
	_end_turn_btn.text = "End Turn"
	_end_turn_btn.pressed.connect(_on_end_turn_pressed)
	vbox.add_child(_end_turn_btn)

func _update_status() -> void:
	_status_label.text = "Player HP: %d/%d    Energy: %d/%d    Goblin HP: %d/%d" % [player.hp, player.max_hp, player_controller.energy_current, player_controller.energy_max, enemy.hp, enemy.max_hp]

func _append_log(text: String) -> void:
	_log.append_text(text + "\n")

func _on_energy_changed(_current: int, _max_e: int) -> void:
	_update_status()

func _on_hand_changed(hand: Array[CardData]) -> void:
	for child in _hand_box.get_children():
		child.queue_free()
	for card in hand:
		var btn := Button.new()
		btn.text = "%s (%d)" % [card.display_name, card.energy_cost]
		btn.pressed.connect(_on_card_button_pressed.bind(card))
		_hand_box.add_child(btn)

func _on_card_button_pressed(card: CardData) -> void:
	var targets: Array[Combatant] = []
	if card.effect is DamageEffect:
		targets = [enemy]
	elif card.effect is BuffEffect or card.effect is ReorderTurnEffect:
		targets = [player]
	
	if not player_controller.try_play_card(card, targets):
		return
	_append_log("You play %s." % card.display_name)
	_update_status()

func _on_card_play_failed(card: CardData, reason: String) -> void:
	_append_log("[color=orange]Can't play %s: %s[/color]" % [card.display_name, reason])

func _on_end_turn_pressed() -> void:
	player_controller.end_turn()
