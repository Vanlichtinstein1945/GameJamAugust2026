extends CardEffect
class_name ReorderTurnEffect

@export var move_up_slots: int = 1
@export var delay_target_turns: int = 0

func execute(source: Combatant, targets: Array[Combatant]) -> void:
	if move_up_slots > 0:
		TurnManager.move_turn_up(source, move_up_slots)
	for t in targets:
		if delay_target_turns > 0:
			TurnManager.delay_turn(t, delay_target_turns)

func get_target_count() -> int:
	return 0 if delay_target_turns == 0 else 1
