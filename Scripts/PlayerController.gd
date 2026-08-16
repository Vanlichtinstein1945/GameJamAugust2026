extends Node
class_name PlayerController

@export var energy_max: int = 3
@export var hand_size: int = 5

var combatant: Combatant
var energy_current: int = 0

signal energy_changed(current: int, max: int)
signal hand_changed(hand: Array[CardData])
signal card_play_failed(card: CardData, reason: String)
signal turn_finished

func start_turn() -> void:
	energy_current = energy_max
	energy_changed.emit(energy_current, energy_max)
	while combatant.hand.size() < hand_size:
		var before := combatant.hand.size()
		combatant.draw_card()
		if combatant.hand.size() == before:
			break
	hand_changed.emit(combatant.hand)

func try_play_card(card: CardData, targets: Array[Combatant]) -> bool:
	if not combatant.hand.has(card):
		card_play_failed.emit(card, "not_in_hand")
		return false
	if card.energy_cost > energy_current:
		card_play_failed.emit(card, "not_enough_energy")
		return false
	
	var needed := card.effect.get_target_count() if card.effect else 0
	if needed > 0 and targets.size() < needed:
		card_play_failed.emit(card, "needs_target")
		return false
	
	energy_current -= card.energy_cost
	combatant.play_card(card, targets)
	energy_changed.emit(energy_current, energy_max)
	hand_changed.emit(combatant.hand)
	return true

func end_turn() -> void:
	turn_finished.emit()
