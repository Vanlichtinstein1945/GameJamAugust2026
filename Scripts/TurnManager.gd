extends Node

var queue: Array[Combatant] = []
var current_round: int = 0

signal round_started(round_num: int)
signal turn_started(who: Combatant)
signal turn_ended(who: Combatant)

func build_round(combatants: Array[Combatant]) -> void:
	current_round += 1
	queue = combatants.duplicate()
	queue.sort_custom(func(a, b): return a.get_effective_speed() > b.get_effective_speed())
	round_started.emit(current_round)

func advance() -> Combatant:
	if queue.is_empty():
		return null
	var who: Combatant = queue.pop_front()
	if who.hp > 0:
		turn_started.emit(who)
	return who

func finish_current_turn(who: Combatant) -> void:
	turn_ended.emit(who)

func insert_bonus_turn(who: Combatant, count: int) -> void:
	for i in count:
		queue.push_front(who)

func delay_turn(who: Combatant, slots: int) -> void:
	var idx := queue.find(who)
	if idx == -1:
		return
	queue.remove_at(idx)
	var new_idx: int = min(idx + slots, queue.size())
	queue.insert(new_idx, who)
