extends "res://scripts/core/Building.gd"
## Library: Generates research points passively.
## Produces research points based on workers and efficiency.

@export var base_production_rate: float = 3.0  # Research points per worker per tick

func _ready() -> void:
	building_name = "Library"
	building_type = "processor"
	
	# Library costs
	set_build_cost({
		"Wood": 28,
		"Stone": 18,
		"Planks": 8,
	})
	build_time = 5
	max_workers = 2
	base_efficiency = 1.0
	
	super._ready()

func _on_tick() -> void:
	super._on_tick()
	
	if not is_constructed:
		return
	
	_produce_research()

## Produce research points based on workers
func _produce_research() -> void:
	if assigned_workers == 0:
		return
	if should_throttle_outputs(["Research_Points"]):
		return
	
	# Calculate production: workers * base rate * efficiency
	var production = base_production_rate * assigned_workers * get_efficiency()
	
	# Add research points
	ResourceManager.add_resource("Research_Points", int(production))
