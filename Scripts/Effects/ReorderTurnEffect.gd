extends CardEffect
class_name ReorderTurnEffect

@export var extra_turns_for_source: int = 1
@export var delay_target_turns: int = 0

func execute(source: Combatant, targets: Array[Combatant]) -> void:
	if extra_turns_for_source > 0:
		TurnManager.insert_bonus_turn(source, extra_turns_for_source)
	for t in targets:
		if delay_target_turns > 0:
			TurnManager.delay_turn(t, delay_target_turns)

func get_target_count() -> int:
	return 0 if delay_target_turns == 0 else 1
