extends "res://scripts/core/Building.gd"
## Sawmill: Converts wood into planks.
## Consumes: 10 wood per production cycle
## Produces: 3 planks per production cycle (requires 2+ workers)

@export var wood_cost_per_cycle: int = 10
@export var planks_per_cycle: int = 3
@export var cycle_ticks: int = 2  # Production every 2 ticks

var _cycle_counter: int = 0

func _ready() -> void:
	building_name = "Sawmill"
	building_type = "processor"
	
	# Sawmill costs
	set_build_cost({
		"Wood": 50,
		"Stone": 30,
		"Planks": 5,
	})
	build_time = 8  # 8 ticks to build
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
	
	# Adjust production based on efficiency
	var actual_cost = int(wood_cost_per_cycle / get_efficiency())
	var actual_production = int(planks_per_cycle * get_efficiency())
	
	# Check if we have enough wood
	if not ResourceManager.has_resources({"Wood": actual_cost}):
		return
	
	# Consume wood, produce planks
	ResourceManager.remove_resource("Wood", actual_cost)
	ResourceManager.add_resource("Planks", actual_production)
