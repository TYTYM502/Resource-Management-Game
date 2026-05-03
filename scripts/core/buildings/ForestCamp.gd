extends "res://scripts/core/Building.gd"
## Forest Camp: Gathers wood from forest tiles.
## Production: Workers harvest wood. Forest tiles provide +50% bonus.

@export var base_production_rate: float = 10.0  # Wood per worker per tick

func _ready() -> void:
	building_name = "Forest Camp"
	building_type = "gatherer"
	
	# Forest Camp costs
	set_build_cost({
		"Wood": 20,
		"Stone": 10,
	})
	build_time = 5  # 5 ticks to build
	max_workers = 3
	base_efficiency = 1.0
	
	super._ready()

func _on_tick() -> void:
	super._on_tick()
	
	if not is_constructed:
		return
	
	_produce_wood()

## Produce wood based on workers and tile bonus
func _produce_wood() -> void:
	if assigned_workers == 0:
		return
	if should_throttle_outputs(["Wood"]):
		return
	
	# Get forest bonus from tile
	var tile_bonus = GridManager.get_tile_bonus(position_on_grid)
	
	# Calculate production: workers * base rate * efficiency * tile bonus
	var production = base_production_rate * assigned_workers * get_efficiency() * tile_bonus
	
	# Add the wood
	ResourceManager.add_resource("Wood", int(production))
