extends CardEffect
class_name BuffEffect

enum Stat { BLOCK, ATK_UP, SPEED_UP }

@export var stat: Stat = Stat.BLOCK
@export var amount: int = 4
@export var duration_turns: int = 1

func execute(_source: Combatant, targets: Array[Combatant]) -> void:
	for t in targets:
		t.apply_status(stat, amount, duration_turns)
