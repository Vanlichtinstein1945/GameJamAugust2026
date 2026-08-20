extends Control
class_name GameController

const TURN_BUBBLE_SIZE := Vector2(64, 64)
const TURN_ARROW_WIDTH := 40.0
const COMBATANT_PANEL_SIZE := Vector2(200, 300)
const GOBLIN_PORTRAIT_PATH = "res://Assets/Art/Concept/Jew goblin trans.png"

@export_group("Player")
@export var player_deck_composition: Array[CardData] = []
@export var player_max_hp: int = 30

@export_group("Enemies")
@export var enemy_deck_composition: Array[CardData] = []
@export var enemy_count: int = 3
@export var enemy_display_name: String = "Goblin"
@export var enemy_max_hp: int = 10

@onready var _inventory_btn: Button = $Margin/VBox/TopRow/InventoryButton
@onready var _quick_slots: Array[Button] = [
	$Margin/VBox/TopRow/QuickSlot1,
	$Margin/VBox/TopRow/QuickSlot2,
	$Margin/VBox/TopRow/QuickSlot3
]
@onready var _turn_order_row: HBoxContainer = $Margin/VBox/TopRow/TurnOrderRow
@onready var _settings_btn: Button = $Margin/VBox/TopRow/SettingsButton
@onready var _battlefield_row: HBoxContainer = $Margin/VBox/BattlefieldRow
@onready var _battlefield_spacer: Control = $Margin/VBox/BattlefieldRow/Spacer
@onready var _enemy_row: HBoxContainer = $Margin/VBox/BattlefieldRow/EnemyRow
@onready var _deck_label: Label = $Margin/VBox/BottomRow/DeckLabel
@onready var _energy_label: Label = $Margin/VBox/BottomRow/EnergyLabel
@onready var _hand_box: HBoxContainer = $Margin/VBox/BottomRow/HandBox
@onready var _discard_label: Label = $Margin/VBox/BottomRow/DiscardLabel
@onready var _end_turn_btn: Button = $Margin/VBox/BottomRow/EndTurnButton

var player: Combatant
var enemies: Array[Combatant] = []
var player_controller: PlayerController
var encounter: Encounter
var _pending_card: CardData = null
var _combatant_panels: Dictionary = {}
var _bbcode_strip_regex: RegEx

func _ready() -> void:
	_bbcode_strip_regex = RegEx.new()
	_bbcode_strip_regex.compile("\\[.*?\\]")
	
	_end_turn_btn.pressed.connect(_on_end_turn_pressed)
	
	_inventory_btn.pressed.connect(func(): _log("Inventory not implemented yet."))
	for i in _quick_slots.size():
		_quick_slots[i].pressed.connect(func(): _log("Quick slot %d is empty." % (i + 1)))
	_settings_btn.pressed.connect(func(): _log("Settings not implemented yet."))
	
	TurnManager.queue_changed.connect(_refresh_turn_order)
	_turn_order_row.add_theme_constant_override("separation", 0)
	_turn_order_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_turn_order_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	get_viewport().size_changed.connect(_refresh_turn_order)
	
	_battlefield_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	
	player = _build_combatant_from_resources("Player", Combatant.Faction.PLAYER,
		player_max_hp, player_deck_composition)
	enemies = []
	for i in enemy_count:
		var e := _build_combatant_from_resources("%s %d" % [enemy_display_name, i + 1],
			Combatant.Faction.ENEMY, enemy_max_hp, enemy_deck_composition)
		enemies.append(e)
	
	player_controller = PlayerController.new()
	player_controller.combatant = player
	add_child(player_controller)
	player_controller.hand_changed.connect(_on_hand_changed)
	player_controller.energy_changed.connect(func(_c, _m): _refresh_all())
	player_controller.card_play_failed.connect(_on_card_play_failed)
	
	encounter = Encounter.new()
	encounter.player_controller = player_controller
	add_child(encounter)
	encounter.log_message.connect(_log)
	encounter.encounter_won.connect(func(): _log("You win!"))
	encounter.encounter_lost.connect(func(): _log("You lose."))
	
	player.hp_changed.connect(func(_hp, _max): _refresh_all())
	for e in enemies:
		e.hp_changed.connect(func(_hp, _max): _refresh_all())
		e.defeated.connect(func(_who): _refresh_all())
	
	_build_battlefield()
	_refresh_all()
	
	await get_tree().process_frame
	await get_tree().process_frame
	
	var all_combatants: Array[Combatant] = [player]
	all_combatants.append_array(enemies)
	encounter.start(all_combatants)

func _build_combatant_from_resources(p_name: String, faction: Combatant.Faction, max_hp: int, composition: Array[CardData]) -> Combatant:
	var c := Combatant.new(p_name, faction, max_hp)
	for template in composition:
		c.deck.append(template.duplicate(true))
	c.deck.shuffle()
	return c

func _log(text: String) -> void:
	print(_bbcode_strip_regex.sub(text, "", true))

func _build_battlefield() -> void:
	for child in _enemy_row.get_children():
		child.queue_free()
	_combatant_panels.clear()
	
	var goblin_portrait: Texture2D = load(GOBLIN_PORTRAIT_PATH) as Texture2D
	
	var player_panel := _make_combatant_panel(player, false, null)
	_battlefield_row.add_child(player_panel)
	_battlefield_row.move_child(player_panel, 0)
	
	for e in enemies:
		_enemy_row.add_child(_make_combatant_panel(e, true, goblin_portrait))
	
	_refresh_battlefield()

func _make_combatant_panel(c: Combatant, clickable: bool, portrait: Texture2D) -> Control:
	var root: Control
	if clickable:
		var btn := Button.new()
		btn.pressed.connect(_on_enemy_selected.bind(c))
		root = btn
	else:
		root = PanelContainer.new()
	
	root.custom_minimum_size = COMBATANT_PANEL_SIZE
	root.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	root.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	
	var vbox := VBoxContainer.new()
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	vbox.add_theme_constant_override("separation", 4)
	root.add_child(vbox)
	
	var intent_lbl := Label.new()
	intent_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(intent_lbl)
	
	var portrait_rect := TextureRect.new()
	portrait_rect.custom_minimum_size = Vector2(0, 90)
	portrait_rect.size_flags_vertical = Control.SIZE_EXPAND_FILL
	portrait_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if portrait:
		portrait_rect.texture = portrait
	vbox.add_child(portrait_rect)
	
	var hp_wrap := Control.new()
	hp_wrap.custom_minimum_size = Vector2(0, 20)
	hp_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(hp_wrap)
	
	var hp_bar := ProgressBar.new()
	hp_bar.show_percentage = false
	hp_bar.set_anchors_preset(Control.PRESET_FULL_RECT)
	hp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	
	var bg_style := StyleBoxFlat.new()
	bg_style.bg_color = Color(0.15, 0.15, 0.15)
	bg_style.content_margin_left = 0
	bg_style.content_margin_right = 0
	bg_style.content_margin_top = 0
	bg_style.content_margin_bottom = 0
	hp_bar.add_theme_stylebox_override("background", bg_style)
	
	var fill_style := StyleBoxFlat.new()
	fill_style.bg_color = Color(0.75, 0.15, 0.15)
	fill_style.content_margin_left = 0
	fill_style.content_margin_right = 0
	fill_style.content_margin_top = 0
	fill_style.content_margin_bottom = 0
	hp_bar.add_theme_stylebox_override("fill", fill_style)
	
	hp_wrap.add_child(hp_bar)
	
	var hp_lbl := Label.new()
	hp_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	hp_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hp_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hp_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hp_lbl.clip_text = true
	hp_lbl.add_theme_font_size_override("font_size", 13)
	hp_wrap.add_child(hp_lbl)
	
	var name_lbl := Label.new()
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(name_lbl)
	
	var status_lbl := Label.new()
	status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(status_lbl)
	
	_combatant_panels[c] = {
		"panel": root, "intent": intent_lbl, "name": name_lbl,
		"hp_bar": hp_bar, "hp_label": hp_lbl, "status": status_lbl
	}
	return root

func _refresh_battlefield() -> void:
	var all_combatants: Array[Combatant] = [player]
	all_combatants.append_array(enemies)
	
	for c in all_combatants:
		var refs: Dictionary = _combatant_panels.get(c)
		if not refs:
			continue
		
		if c.hp <= 0:
			if refs["panel"] is Button:
				(refs["panel"] as Button).disabled = true
			refs["intent"].text = ""
			refs["name"].text = "%s (dead)" % c.display_name
			refs["hp_bar"].value = 0
			refs["hp_label"].text = "0/%d" % c.max_hp
			refs["status"].text = ""
			continue
		
		if refs["panel"] is Button:
			(refs["panel"] as Button).disabled = false
		refs["intent"].text = "" if c.faction == Combatant.Faction.PLAYER else _describe_intent(c.peek_next_card())
		refs["name"].text = c.display_name
		refs["hp_bar"].max_value = c.max_hp
		refs["hp_bar"].value = c.hp
		refs["hp_label"].text = "%d/%d" % [c.hp, c.max_hp]
		refs["status"].text = _describe_statuses(c)

func _describe_intent(card: CardData) -> String:
	if card == null or card.effect == null:
		return "???"
	if card.effect is DamageEffect:
		return "ATK %d" % card.base_power
	if card.effect is BuffEffect:
		return "DEF"
	if card.effect is ReorderTurnEffect:
		return "SPD"
	return "???"

func _describe_statuses(c: Combatant) -> String:
	var parts: Array[String] = []
	if c.statuses.has(BuffEffect.Stat.BLOCK):
		parts.append("Block %d" % c.statuses[BuffEffect.Stat.BLOCK]["amount"])
	if c.statuses.has(BuffEffect.Stat.ATK_UP):
		parts.append("ATK+%d" % c.statuses[BuffEffect.Stat.ATK_UP]["amount"])
	if c.statuses.has(BuffEffect.Stat.SPEED_UP):
		parts.append("SPD+%d" % c.statuses[BuffEffect.Stat.SPEED_UP]["amount"])
	return " ".join(parts)

func _refresh_turn_order() -> void:
	for child in _turn_order_row.get_children():
		_turn_order_row.remove_child(child)
		child.free()
	
	var slot_width: float = TURN_BUBBLE_SIZE.x + TURN_ARROW_WIDTH
	var available: float = _turn_order_row.size.x
	var look_ahead: int = max(1, int(available / slot_width))
	
	var upcoming := TurnManager.get_upcoming(look_ahead)
	for i in upcoming.size():
		_turn_order_row.add_child(_make_turn_bubble(upcoming[i]))
		if i < upcoming.size() - 1:
			_turn_order_row.add_child(_make_turn_arrow())

func _make_turn_bubble(c: Combatant) -> Control:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = TURN_BUBBLE_SIZE
	
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.25, 0.65, 0.85) if c.faction == Combatant.Faction.PLAYER else Color(0.35, 0.35, 0.35)
	style.set_corner_radius_all(int(TURN_BUBBLE_SIZE.x / 2))
	panel.add_theme_stylebox_override("panel", style)
	
	var lbl := Label.new()
	lbl.text = "PL" if c.faction == Combatant.Faction.PLAYER else c.display_name
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	panel.add_child(lbl)
	return panel

func _make_turn_arrow() -> Control:
	var lbl := Label.new()
	lbl.text = "->"
	lbl.custom_minimum_size = Vector2(TURN_ARROW_WIDTH, TURN_BUBBLE_SIZE.y)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return lbl

func _refresh_all() -> void:
	_update_hud()
	_refresh_battlefield()

func _update_hud() -> void:
	_deck_label.text = "Deck\n%d" % player.deck.size()
	_energy_label.text = "Energy\n%d/%d" % [player_controller.energy_current, player_controller.energy_max]
	_discard_label.text = "Discard\n%d" % player.discard.size()

func _on_hand_changed(hand: Array[CardData]) -> void:
	for child in _hand_box.get_children():
		child.queue_free()
	for card in hand:
		var btn := Button.new()
		btn.text = "%s (%d)" % [card.display_name, card.energy_cost]
		btn.pressed.connect(_on_card_button_pressed.bind(card))
		_hand_box.add_child(btn)
	_update_hud()

func _on_card_button_pressed(card: CardData) -> void:
	var needs_pick := card.effect is DamageEffect and not (card.effect as DamageEffect).hits_all_targets
	
	if needs_pick:
		_pending_card = card
		_log("Choose a target for %s." % card.display_name)
		return
	
	var targets: Array[Combatant] = []
	if card.effect is DamageEffect:
		targets = enemies.filter(func(e): return e.hp > 0)
	elif card.effect is BuffEffect or card.effect is ReorderTurnEffect:
		targets = [player]
	
	if not player_controller.try_play_card(card, targets):
		return
	_log("You play %s." % card.display_name)
	_refresh_all()

func _on_enemy_selected(enemy: Combatant) -> void:
	if _pending_card == null or enemy.hp <= 0:
		return
	var card := _pending_card
	_pending_card = null
	if not player_controller.try_play_card(card, [enemy]):
		return
	_log("You play %s on %s." % [card.display_name, enemy.display_name])
	_refresh_all()

func _on_card_play_failed(card: CardData, reason: String) -> void:
	_pending_card = null
	_log("[color=orange]Can't play %s: %s[/color]" % [card.display_name, reason])

func _on_end_turn_pressed() -> void:
	_pending_card = null
	player_controller.end_turn()
