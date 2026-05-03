extends Node
## Manages population, housing, worker assignment, and consumption.

signal population_changed(total: int, assigned: int, idle: int)
signal housing_changed(current: int, max_capacity: int)
signal automation_state_changed(enabled: bool)

var total_population: int = 10
var assigned_workers: int = 0
var idle_workers: int = 10

var base_housing_capacity: int = 10
var housing_capacity: int = 10
var current_housing: int = 0  # Number of completed housing buildings

## Consumption rates per tick
var food_consumption_per_capita: float = 0.4  # Food per person per tick
var water_consumption_per_capita: float = 0.2

## Population growth settings
var growth_threshold_food_surplus: float = 35.0  # Need this much food surplus to grow
var growth_chance_per_tick: float = 0.03  # 3% chance per tick if conditions met

var _housing_buildings: Array = []
var _automation_enabled: bool = false

func _ready() -> void:
	GameManager.tick.connect(_on_game_tick)
	_recalculate_housing_capacity()
	_refresh_automation_state()
	_update_population_signal()
	housing_changed.emit(current_housing, housing_capacity)
	print("[PopulationManager] Ready - Population: %d" % total_population)

## Add a housing building to the list
func register_housing(building: Node) -> void:
	if building in _housing_buildings:
		return
	_housing_buildings.append(building)
	current_housing = _housing_buildings.size()
	_recalculate_housing_capacity()
	housing_changed.emit(total_population, housing_capacity)
	print("[PopulationManager] Housing registered - Capacity now: %d" % housing_capacity)

func unregister_housing(building: Node) -> void:
	if not (building in _housing_buildings):
		return
	_housing_buildings.erase(building)
	current_housing = _housing_buildings.size()
	_recalculate_housing_capacity()
	housing_changed.emit(total_population, housing_capacity)
	print("[PopulationManager] Housing removed - Capacity now: %d" % housing_capacity)

## Handle each game tick
func _on_game_tick() -> void:
	_refresh_automation_state()
	_auto_assign_workers()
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
	idle_workers = min(idle_workers, total_population - assigned_workers)
	_update_population_signal()
	print("[PopulationManager] Population +%d (Total: %d)" % [amount, total_population])

## Remove population
func remove_population(amount: int) -> void:
	var to_remove = min(amount, total_population)
	total_population -= to_remove
	
	# If assigned workers exceed the remaining population, free enough workers to recover.
	if assigned_workers > total_population:
		var to_unassign = assigned_workers - total_population
		assigned_workers -= to_unassign
		idle_workers += to_unassign
	
	idle_workers = clamp(idle_workers, 0, max(0, total_population - assigned_workers))
	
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
		assigned_workers = max(0, assigned_workers)
		idle_workers = clamp(idle_workers, 0, max(0, total_population - assigned_workers))
		_update_population_signal()
		return count
	
	return 0

func release_all_workers_from_building(building: Node) -> int:
	if building == null:
		return 0
	var worker_count = int(building.assigned_workers)
	if worker_count <= 0:
		return 0
	return unassign_workers_from_building(building, worker_count)

## Add idle workers (from demolition, etc.)
func add_idle_workers(count: int) -> void:
	idle_workers += count
	idle_workers = clamp(idle_workers, 0, max(0, total_population - assigned_workers))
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
		"automation_enabled": _automation_enabled,
	}

func get_save_state() -> Dictionary:
	return {
		"total": total_population,
		"assigned": assigned_workers,
		"idle": idle_workers,
	}

## Internal: emit population change signal
func _update_population_signal() -> void:
	population_changed.emit(total_population, assigned_workers, idle_workers)

func _recalculate_housing_capacity() -> void:
	housing_capacity = base_housing_capacity + current_housing * 5

func reset_for_load() -> void:
	_housing_buildings.clear()
	current_housing = 0
	housing_capacity = base_housing_capacity
	assigned_workers = 0
	idle_workers = total_population
	_update_population_signal()
	housing_changed.emit(current_housing, housing_capacity)

func apply_save_state(state: Dictionary) -> void:
	total_population = int(state.get("total", 10))
	assigned_workers = 0
	idle_workers = total_population
	_housing_buildings.clear()
	current_housing = 0
	_recalculate_housing_capacity()
	_update_population_signal()
	housing_changed.emit(current_housing, housing_capacity)

func apply_worker_totals(total_assigned: int) -> void:
	assigned_workers = clamp(total_assigned, 0, total_population)
	idle_workers = max(0, total_population - assigned_workers)
	_update_population_signal()

func is_automation_enabled() -> bool:
	return _automation_enabled

func refresh_automation_state() -> void:
	_refresh_automation_state()

func _refresh_automation_state() -> void:
	var enabled = TechTreeManager.is_tech_researched("Automation")
	if enabled == _automation_enabled:
		return
	_automation_enabled = enabled
	automation_state_changed.emit(_automation_enabled)
	if _automation_enabled and not GameManager.is_restoring_save():
		EventSystem.event_notice.emit("Automation online: idle workers now auto-assign", "good")

func _auto_assign_workers() -> void:
	if not _automation_enabled or idle_workers <= 0:
		return
	
	while idle_workers > 0:
		var candidate = _get_best_automation_target()
		if candidate == null:
			break
		if assign_workers_to_building(candidate, 1) <= 0:
			break

func _get_best_automation_target() -> Node:
	var buildings = GridManager.get_all_buildings()
	var best_building: Node = null
	var best_priority := -9999
	
	for building in buildings:
		if building == null or not is_instance_valid(building):
			continue
		if not building.is_constructed:
			continue
		if building.max_workers <= 0:
			continue
		if building.assigned_workers >= building.max_workers:
			continue
		
		var priority = _get_automation_priority(building)
		if priority > best_priority:
			best_priority = priority
			best_building = building
	
	return best_building

func _get_automation_priority(building: Node) -> int:
	var priority: int
	match String(building.building_name):
		"Central Engine":
			priority = 1000
		"Steam Generator":
			priority = 900 if ResourceManager.get_resource("Steam") < 15 else 780
		"Coal Plant":
			priority = 880 if ResourceManager.get_resource("Power") < 20 else 760
		"Farm":
			priority = 860 if ResourceManager.get_resource("Food") < 40 else 700
		"Sawmill":
			priority = 620 if ResourceManager.get_resource("Planks") < 20 else 560
		"Quarry":
			priority = 610 if ResourceManager.get_resource("Stone") < 35 else 540
		"Forest Camp":
			priority = 600 if ResourceManager.get_resource("Wood") < 35 else 530
		"Library":
			priority = 500
		_:
			priority = 100
	
	# Manual priority lets the player steer automation without replacing the base logic.
	priority += int(building.get_automation_priority()) * 100
	return priority
