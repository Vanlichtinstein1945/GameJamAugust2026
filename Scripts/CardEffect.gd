extends Resource
class_name CardEffect

func execute(_source: Combatant, _targets: Array[Combatant]) -> void:
	push_warning("CardEffect.execute() not override by %s" % [get_script()])

func get_target_count() -> int:
	return 1
