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
var automation_priority: int = 0
var automation_mode: String = "NORMAL"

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

func change_automation_priority(delta: int) -> void:
	automation_priority = clamp(automation_priority + delta, -3, 3)

func get_automation_priority() -> int:
	return automation_priority

func cycle_automation_mode() -> void:
	if automation_mode == "NORMAL":
		automation_mode = "THROTTLE"
	else:
		automation_mode = "NORMAL"

func get_automation_mode() -> String:
	return automation_mode

func should_throttle_outputs(resource_names: Array) -> bool:
	if not PopulationManager.is_automation_enabled():
		return false
	if automation_mode != "THROTTLE":
		return false
	
	for resource_name_variant in resource_names:
		var resource_name = String(resource_name_variant)
		var current_amount = ResourceManager.get_resource(resource_name)
		var max_amount = ResourceManager.get_resource_max(resource_name)
		if max_amount <= 0:
			continue
		if float(current_amount) / float(max_amount) < 0.80:
			return false
	
	return not resource_names.is_empty()

func get_save_data() -> Dictionary:
	var script_path: String = ""
	if get_script() != null:
		script_path = get_script().resource_path
	var type_name = script_path.get_file().get_basename() if script_path != "" else name
	var save_data = {
		"type": type_name,
		"grid_x": position_on_grid.x,
		"grid_y": position_on_grid.y,
		"construction_progress": _construction_progress,
		"is_constructed": is_constructed,
		"assigned_workers": assigned_workers,
		"efficiency_multiplier": efficiency_multiplier,
		"automation_priority": automation_priority,
		"automation_mode": automation_mode,
	}
	var extra_state = get_additional_save_data()
	if not extra_state.is_empty():
		save_data["extra_state"] = extra_state
	return save_data

func apply_save_data(data: Dictionary) -> void:
	position_on_grid = Vector2i(int(data.get("grid_x", 0)), int(data.get("grid_y", 0)))
	_construction_progress = int(data.get("construction_progress", 0))
	is_constructed = bool(data.get("is_constructed", false))
	assigned_workers = int(data.get("assigned_workers", 0))
	efficiency_multiplier = float(data.get("efficiency_multiplier", 1.0))
	automation_priority = clamp(int(data.get("automation_priority", 0)), -3, 3)
	automation_mode = String(data.get("automation_mode", "NORMAL"))
	if is_constructed:
		_construction_progress = max(_construction_progress, build_time)
	apply_additional_save_data(data.get("extra_state", {}))
	update_efficiency()
	_on_loaded_state()

func _on_loaded_state() -> void:
	pass

func get_additional_save_data() -> Dictionary:
	return {}

func apply_additional_save_data(_data: Dictionary) -> void:
	pass

func on_removed_from_world() -> void:
	pass
