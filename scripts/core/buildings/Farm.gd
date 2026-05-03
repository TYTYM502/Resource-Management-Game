extends "res://scripts/core/Building.gd"
## Farm: Produces food from fertile land.
## Production: Workers farm. Fertile tiles provide +50% bonus.

@export var base_production_rate: float = 12.0  # Food per worker per tick

func _ready() -> void:
	building_name = "Farm"
	building_type = "gatherer"
	
	# Farm costs
	set_build_cost({
		"Wood": 15,
		"Stone": 10,
		"Planks": 2,
	})
	build_time = 4  # 4 ticks to build
	max_workers = 4
	base_efficiency = 1.0
	
	super._ready()

func _on_tick() -> void:
	super._on_tick()
	
	if not is_constructed:
		return
	
	_produce_food()

## Produce food based on workers and tile bonus
func _produce_food() -> void:
	if assigned_workers == 0:
		return
	if should_throttle_outputs(["Food"]):
		return
	
	# Get fertility bonus from tile
	var tile_bonus = GridManager.get_tile_bonus(position_on_grid)
	
	# Calculate production: workers * base rate * efficiency * tile bonus
	var production = base_production_rate * assigned_workers * get_efficiency() * tile_bonus
	
	# Add the food
	ResourceManager.add_resource("Food", int(production))
