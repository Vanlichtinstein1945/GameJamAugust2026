extends Node
class_name Encounter

var combatants: Array[Combatant] = []
var player_controller: PlayerController
var _finished: bool = false

signal encounter_won
signal encounter_lost
signal log_message(text: String)

func get_by_faction(faction: Combatant.Faction) -> Array[Combatant]:
	return combatants.filter(func(c): return c.faction == faction and c.hp > 0)

func start(p_combatants: Array[Combatant]) -> void:
	combatants = p_combatants
	for c in combatants:
		c.defeated.connect(_on_combatant_defeated)
	TurnManager.build_round(combatants)
	_run_round()

func _run_round() -> void:
	while not _finished:
		var who := TurnManager.advance()
		if who == null:
			TurnManager.build_round(get_by_faction(Combatant.Faction.PLAYER) \
				+ get_by_faction(Combatant.Faction.ALLY) \
				+ get_by_faction(Combatant.Faction.ENEMY))
			continue
		if who.hp <= 0:
			continue
		
		if who.faction == Combatant.Faction.PLAYER:
			who.tick_statuses_end_of_turn()
			player_controller.start_turn()
			log_message.emit("%s's turn." % who.display_name)
			await player_controller.turn_finished
		else:
			who.tick_statuses_end_of_turn()
			log_message.emit("%s's turn." % who.display_name)
			await _run_simple_ai_turn(who)
		
		TurnManager.finish_current_turn(who)
		_check_win_loss()

func _run_simple_ai_turn(who: Combatant) -> void:
	if who.hand.is_empty():
		who.draw_card()
	if who.hand.is_empty():
		return
	var card: CardData = who.hand[0]
	var players := get_by_faction(Combatant.Faction.PLAYER)
	if players.is_empty():
		return
	who.play_card(card, [players[0]])
	log_message.emit("%s uses %s." % [who.display_name, card.display_name])
	await get_tree().create_timer(0.4).timeout

func _on_combatant_defeated(who: Combatant) -> void:
	log_message.emit("%s is defeated." % who.display_name)
	_check_win_loss()

func _check_win_loss() -> void:
	if _finished:
		return
	if get_by_faction(Combatant.Faction.ENEMY).is_empty():
		_finished = true
		encounter_won.emit()
	elif get_by_faction(Combatant.Faction.PLAYER).is_empty():
		_finished = true
		encounter_lost.emit()
