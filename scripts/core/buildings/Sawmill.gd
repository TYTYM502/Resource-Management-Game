extends "res://scripts/core/Building.gd"
## Sawmill: Converts wood into planks.
## Consumes: 8 wood per production cycle
## Produces: 4 planks per production cycle

@export var wood_cost_per_cycle: int = 8
@export var planks_per_cycle: int = 4
@export var cycle_ticks: int = 2  # Production every 2 ticks

var _cycle_counter: int = 0

func _ready() -> void:
	building_name = "Sawmill"
	building_type = "processor"
	
	# Sawmill costs
	set_build_cost({
		"Wood": 35,
		"Stone": 20,
		"Planks": 4,
	})
	build_time = 7
	max_workers = 2
	base_efficiency = 1.0
	
	super._ready()

func _on_tick() -> void:
	super._on_tick()
	
	if not is_constructed:
		return
	
	_cycle_counter += 1
	
	if _cycle_counter >= cycle_ticks:
		_cycle_counter = 0
		_process_wood()

## Convert wood to planks
func _process_wood() -> void:
	if assigned_workers < 1:  # Need at least 1 worker
		return
	if should_throttle_outputs(["Planks"]):
		return
	
	var efficiency = get_efficiency()
	var actual_cost = wood_cost_per_cycle
	var actual_production = max(1, int(round(planks_per_cycle * efficiency)))
	
	# Check if we have enough wood
	if not ResourceManager.has_resources({"Wood": actual_cost}):
		return
	
	# Consume wood, produce planks
	ResourceManager.remove_resource("Wood", actual_cost)
	ResourceManager.add_resource("Planks", actual_production)

func get_additional_save_data() -> Dictionary:
	return {
		"cycle_counter": _cycle_counter,
	}

func apply_additional_save_data(data: Dictionary) -> void:
	_cycle_counter = clamp(int(data.get("cycle_counter", 0)), 0, cycle_ticks)
