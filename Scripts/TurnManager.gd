extends Node

const LOOKAHEAD_BUFFER := 24

var queue: Array[Combatant] = []
var base_order: Array[Combatant] = []
var _cycle_index: int = 0
var current_round: int = 1

signal round_started(round_num: int)
signal turn_started(who: Combatant)
signal turn_ended(who: Combatant)
signal queue_changed

func start_combat(combatants: Array[Combatant]) -> void:
	current_round = 1
	base_order = combatants.duplicate()
	base_order.sort_custom(func(a, b): return a.get_effective_speed() > b.get_effective_speed())
	queue.clear()
	_cycle_index = 0
	_refill_queue()
	round_started.emit(current_round)
	queue_changed.emit()

func _refill_queue() -> void:
	var living_base := base_order.filter(func(c): return c.hp > 0)
	if living_base.is_empty():
		return
	while queue.size() < LOOKAHEAD_BUFFER:
		queue.append(living_base[_cycle_index % living_base.size()])
		_cycle_index += 1

func advance() -> Combatant:
	while not queue.is_empty() and queue[0].hp <= 0:
		queue.pop_front()
		_refill_queue()
	if queue.is_empty():
		return null
	var who: Combatant = queue[0]
	turn_started.emit(who)
	queue_changed.emit()
	return who

func finish_current_turn(who: Combatant) -> void:
	if not queue.is_empty() and queue[0] == who:
		queue.pop_front()
		_refill_queue()
	turn_ended.emit(who)
	queue_changed.emit()

func get_upcoming(count: int) -> Array[Combatant]:
	return queue.slice(0, min(count, queue.size()))

func insert_bonus_turn(who: Combatant, count: int = 1) -> void:
	for i in count:
		queue.insert(1, who)
	queue_changed.emit()

func move_turn_up(who: Combatant, slots: int = 1) -> void:
	var idx := _find_next(who)
	if idx == -1:
		return
	queue.remove_at(idx)
	var new_idx: int = max(idx - slots, 1)
	queue.insert(new_idx, who)
	queue_changed.emit()

func delay_turn(who: Combatant, slots: int) -> void:
	var idx := _find_next(who)
	if idx == -1:
		return
	queue.remove_at(idx)
	var new_idx: int = min(idx + slots, queue.size())
	queue.insert(new_idx, who)
	queue_changed.emit()

func remove_combatant(who: Combatant) -> void:
	var new_queue: Array[Combatant] = []
	if not queue.is_empty():
		new_queue.append(queue[0])
	for i in range(1, queue.size()):
		if queue[i] != who:
			new_queue.append(queue[i])
	queue = new_queue
	_refill_queue()
	queue_changed.emit()

func _find_next(who: Combatant) -> int:
	for i in range(1, queue.size()):
		if queue[i] == who:
			return i
	return -1
