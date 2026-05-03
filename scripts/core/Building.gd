extends Node2D
## Base class for all buildings. Handles costs, stats, efficiency, and upgrades.

signal efficiency_changed(new_efficiency: float)
signal workers_changed(assigned: int, max_workers: int)

## Building metadata
@export var building_name: String = "Building"
@export var building_type: String = "generic"  # gatherer, processor, storage, housing, etc
@export var position_on_grid: Vector2i = Vector2i.ZERO

## Cost to build (multi-resource dictionary)
var build_cost: Dictionary = {}

## Building time in ticks
var build_time: int = 10
var _construction_progress: int = 0
var is_constructed: bool = false

## Worker system
var max_workers: int = 1
var assigned_workers: int = 0
var idle_workers: int = 0

## Efficiency system (0.0 to 1.0+)
var base_efficiency: float = 1.0
var _current_efficiency: float = 1.0

## Energy requirement (0 = no energy needed)
var energy_required: int = 0

## Storage building: tracks internal resources
var _internal_storage: Dictionary = {}  # For storage buildings

## Signals for efficiency changes
@export var efficiency_multiplier: float = 1.0  # Modified by upgrades/adjacency

func _ready() -> void:
	if building_name == "Building":
		push_warning("[Building] Building not properly initialized: %s" % name)
	print("[Building] %s spawned at %s" % [building_name, position_on_grid])

## Set building cost (used during instantiation)
func set_build_cost(cost: Dictionary) -> void:
	build_cost = cost

## Get build progress (0.0 to 1.0)
func get_construction_progress() -> float:
	if build_time == 0:
		return 1.0
	return float(_construction_progress) / float(build_time)

## Advance construction progress
func tick_construction() -> void:
	if is_constructed:
		return
	
	_construction_progress += 1
	
	if _construction_progress >= build_time:
		_on_construction_complete()

## Called when construction finishes
func _on_construction_complete() -> void:
	is_constructed = true
	print("[Building] %s construction complete" % building_name)
	EventManager.building_constructed.emit(self)
	_on_tick()  # Start operating

## Assign workers to this building
func assign_workers(count: int) -> bool:
	var to_assign = min(count, max_workers - assigned_workers)
	if to_assign <= 0:
		return false
	
	assigned_workers += to_assign
	idle_workers -= to_assign
	workers_changed.emit(assigned_workers, max_workers)
	EventManager.workers_assigned.emit(self, to_assign)
	return true

## Unassign workers
func unassign_workers(count: int) -> bool:
	var to_unassign = min(count, assigned_workers)
	if to_unassign <= 0:
		return false
	
	assigned_workers -= to_unassign
	idle_workers += to_unassign
	workers_changed.emit(assigned_workers, max_workers)
	EventManager.workers_unassigned.emit(self, to_unassign)
	return true

## Get actual efficiency with modifiers
func get_efficiency() -> float:
	var eff = base_efficiency * efficiency_multiplier
	
	# Reduce efficiency if not fully staffed
	if assigned_workers < max_workers:
		var staff_ratio = float(assigned_workers) / float(max_workers)
		eff *= staff_ratio
	
	# Active events can either boost or disrupt specific buildings.
	var event_modifier = EventSystem.get_production_modifier(self, building_type, building_name)
	eff = max(0.0, eff + event_modifier)
	
	return eff

## Update efficiency (called when modifiers change)
func update_efficiency() -> void:
	var new_eff = get_efficiency()
	if new_eff != _current_efficiency:
		_current_efficiency = new_eff
		efficiency_changed.emit(_current_efficiency)

## Called every game tick - override in subclasses for production
func _on_tick() -> void:
	if not is_constructed:
		tick_construction()
		return
	
	update_efficiency()
	# Subclasses override this for production logic

## Destroy this building
func destroy() -> void:
	EventManager.building_destroyed.emit(self)
	queue_free()

## Get building stats (for UI)
func get_stats() -> Dictionary:
	return {
		"name": building_name,
		"type": building_type,
		"efficiency": _current_efficiency,
		"workers_assigned": assigned_workers,
		"workers_max": max_workers,
		"construction_progress": get_construction_progress(),
		"is_constructed": is_constructed,
		"energy_required": energy_required,
	}

## Upgrade this building (override in subclasses)
func upgrade(upgrade_name: String) -> bool:
	print("[Building] %s does not support upgrade: %s" % [building_name, upgrade_name])
	return false

## Utility: check if can afford build cost
static func can_afford_cost(cost: Dictionary) -> bool:
	return ResourceManager.has_resources(cost)
