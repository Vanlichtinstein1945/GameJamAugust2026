extends CardEffect
class_name DamageEffect

@export var multiplier: float = 1.0
@export var hits_all_targets: bool = false

func execute(source: Combatant, targets: Array[Combatant]) -> void:
	var amount := int(source.get_active_card().base_power * multiplier)
	for t in targets:
		t.take_damage(amount)

func get_target_count() -> int:
	return -1 if hits_all_targets else 1
