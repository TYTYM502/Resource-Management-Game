extends Node
## Manages population, housing, worker assignment, and consumption.

signal population_changed(total: int, assigned: int, idle: int)
signal housing_changed(current: int, max_capacity: int)

var total_population: int = 10
var assigned_workers: int = 0
var idle_workers: int = 0

var housing_capacity: int = 10
var current_housing: int = 10  # Number of housing buildings

## Consumption rates per tick
var food_consumption_per_capita: float = 0.5  # Food per person per tick
var water_consumption_per_capita: float = 0.3

## Population growth settings
var growth_threshold_food_surplus: float = 50.0  # Need this much food surplus to grow
var growth_chance_per_tick: float = 0.02  # 2% chance per tick if conditions met

var _housing_buildings: Array = []

func _ready() -> void:
	GameManager.tick.connect(_on_game_tick)
	print("[PopulationManager] Ready - Population: %d" % total_population)

## Add a housing building to the list
func register_housing(building: Node) -> void:
	_housing_buildings.append(building)
	current_housing = _housing_buildings.size()
	housing_capacity = current_housing * 5  # Each house = 5 capacity
	housing_changed.emit(total_population, housing_capacity)
	print("[PopulationManager] Housing registered - Capacity now: %d" % housing_capacity)

## Handle each game tick
func _on_game_tick() -> void:
	_consume_resources()
	_attempt_population_growth()
	_check_population_limits()

## Consume food and water each tick
func _consume_resources() -> void:
	# Get event multipliers
	var food_multiplier = EventSystem.get_consumption_multiplier("Food")
	var water_multiplier = EventSystem.get_consumption_multiplier("Water")
	
	var food_needed = int(total_population * food_consumption_per_capita * food_multiplier)
	var water_needed = int(total_population * water_consumption_per_capita * water_multiplier)
	
	ResourceManager.remove_resource("Food", food_needed)
	ResourceManager.remove_resource("Water", water_needed)

## Attempt to grow population if conditions are met
func _attempt_population_growth() -> void:
	# Check if we have housing space
	if total_population >= housing_capacity:
		return
	
	# Check if we have food surplus
	var food_stored = ResourceManager.get_resource("Food")
	var food_needed = int(total_population * food_consumption_per_capita)
	var food_surplus = food_stored - food_needed
	
	if food_surplus < growth_threshold_food_surplus:
		return
	
	# Attempt to add a citizen
	if randf() < growth_chance_per_tick:
		add_population(1)

## Check population limits (starvation)
func _check_population_limits() -> void:
	var food = ResourceManager.get_resource("Food")
	
	# If critical starvation, lose population
	if food == 0 and total_population > 0:
		remove_population(1)

## Add population
func add_population(amount: int) -> void:
	total_population += amount
	idle_workers += amount
	_update_population_signal()
	print("[PopulationManager] Population +%d (Total: %d)" % [amount, total_population])

## Remove population
func remove_population(amount: int) -> void:
	var to_remove = min(amount, total_population)
	total_population -= to_remove
	
	# Unassign workers if needed
	if idle_workers < 0:
		var to_unassign = min(-idle_workers, assigned_workers)
		assigned_workers -= to_unassign
		idle_workers = 0
	else:
		idle_workers = min(idle_workers, total_population - assigned_workers)
	
	_update_population_signal()
	
	if total_population == 0:
		GameManager.end_game("Population reached 0")

## Assign workers to a building
func assign_workers_to_building(building: Node, count: int) -> int:
	var can_assign = min(count, idle_workers)
	if can_assign <= 0:
		return 0
	
	if building.assign_workers(can_assign):
		assigned_workers += can_assign
		idle_workers -= can_assign
		_update_population_signal()
		return can_assign
	
	return 0

## Unassign workers from a building
func unassign_workers_from_building(building: Node, count: int) -> int:
	if building.unassign_workers(count):
		assigned_workers -= count
		idle_workers += count
		_update_population_signal()
		return count
	
	return 0

## Add idle workers (from demolition, etc.)
func add_idle_workers(count: int) -> void:
	idle_workers += count
	_update_population_signal()

## Get population stats
func get_population_stats() -> Dictionary:
	return {
		"total": total_population,
		"assigned": assigned_workers,
		"idle": idle_workers,
		"housing_capacity": housing_capacity,
		"housing_used": total_population,
		"starving": ResourceManager.get_resource("Food") == 0,
	}

## Internal: emit population change signal
func _update_population_signal() -> void:
	population_changed.emit(total_population, assigned_workers, idle_workers)
