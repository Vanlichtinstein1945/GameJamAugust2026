extends Resource
class_name CardData

enum Rarity { COMMON, UNCOMMON, RARE, LEGENDARY }
enum CardType { ATTACK, DEFENSE, UTILITY }

@export var id: StringName
@export var display_name: String = "Unnamed Card"
@export var rarity: Rarity = Rarity.COMMON
@export var card_type: CardType = CardType.ATTACK

@export_group("Costs & Stats")
@export var energy_cost: int = 1
@export var speed_mod: int = 0
@export var base_power: int = 4

@export_group("Effect")
@export var effect: CardEffect

@export_group("Progression")
@export var play_count: int = 0
@export var level: int = 0
@export var plays_per_level: int = 4
@export var mutation_rate: float = 0.1
@export var mutation_table: Array[CardData] = []

@export_group("Shifting")
@export var is_shifted: bool = false
@export var shifted_form: CardData

func register_play() -> void:
	play_count += 1
	if play_count % plays_per_level == 0:
		level += 1
		leveled_up.emit(self)

func get_shifted_or_self() -> CardData:
	return shifted_form if (is_shifted and shifted_form) else self

signal leveled_up(card: CardData)
