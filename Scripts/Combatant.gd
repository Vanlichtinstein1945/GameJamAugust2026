extends RefCounted
class_name Combatant

enum Faction { PLAYER, ALLY, ENEMY }

var display_name: String
var faction: Faction
var max_hp: int
var hp: int
var base_speed: int = 1
var statuses: Dictionary = {}

var deck: Array[CardData] = []
var hand: Array[CardData] = []
var discard: Array[CardData] = []

var _active_card: CardData

signal hp_changed(new_hp: int, max_hp: int)
signal defeated(who: Combatant)

func _init(p_name: String, p_faction: Faction, p_max_hp: int) -> void:
	display_name = p_name
	faction = p_faction
	max_hp = p_max_hp
	hp = p_max_hp

func take_damage(amount: int) -> void:
	var block: int = statuses.get(BuffEffect.Stat.BLOCK, {}).get("amount", 0)
	var mitigated: int = max(amount - block, 0)
	hp = max(hp - mitigated, 0)
	hp_changed.emit(hp, max_hp)
	if hp == 0:
		defeated.emit(self)

func apply_status(stat: int, amount: int, duration_turns: int) -> void:
	statuses[stat] = {"amount": amount, "turns_left": duration_turns}

func tick_statuses_end_of_turn() -> void:
	for stat in statuses.keys():
		var s: Dictionary = statuses[stat]
		if s["turns_left"] > 0:
			s["turns_left"] -= 1
			if s["turns_left"] == 0:
				statuses.erase(stat)

func get_effective_speed() -> int:
	return base_speed + statuses.get(BuffEffect.Stat.SPEED_UP, {}).get("amount", 0)

func get_active_card() -> CardData:
	return _active_card

func play_card(card: CardData, targets: Array[Combatant]) -> void:
	_active_card = card
	if card.effect:
		card.effect.execute(self, targets)
	card.register_play()
	hand.erase(card)
	discard.append(card)
	_active_card = null

func draw_card() -> void:
	if deck.is_empty():
		_reshuffle_or_penalty_card()
	if not deck.is_empty():
		hand.append(deck.pop_back())

func _reshuffle_or_penalty_card() -> void:
	if not discard.is_empty():
		deck = discard.duplicate()
		discard.clear()
		deck.shuffle()
	else:
		var fallback := load("res://Assets/Cards/basic_attack.tres")
		if fallback:
			hand.append(fallback.duplicate(true))
