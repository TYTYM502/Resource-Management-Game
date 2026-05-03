extends "res://scripts/core/Building.gd"
## Quarry: Gathers stone from stone tiles.
## Production: Workers quarry stone. Stone tiles provide +50% bonus.

@export var base_production_rate: float = 8.0  # Stone per worker per tick
@export var coal_byproduct_rate: float = 0.20  # Coal progress per worker per tick

var _coal_progress: float = 0.0

func _ready() -> void:
	building_name = "Quarry"
	building_type = "gatherer"
	
	# Quarry costs
	set_build_cost({
		"Wood": 25,
		"Stone": 15,
	})
	build_time = 6  # 6 ticks to build
	max_workers = 3
	base_efficiency = 1.0
	
	super._ready()

func _on_tick() -> void:
	super._on_tick()
	
	if not is_constructed:
		return
	
	_produce_stone()

## Produce stone based on workers and tile bonus
func _produce_stone() -> void:
	if assigned_workers == 0:
		return
	if should_throttle_outputs(["Stone", "Coal"]):
		return
	
	# Get stone bonus from tile
	var tile_bonus = GridManager.get_tile_bonus(position_on_grid)
	
	# Calculate production: workers * base rate * efficiency * tile bonus
	var production = base_production_rate * assigned_workers * get_efficiency() * tile_bonus
	
	# Add the stone
	ResourceManager.add_resource("Stone", int(production))
	_produce_coal_byproduct(tile_bonus)

func _produce_coal_byproduct(tile_bonus: float) -> void:
	var coal_bonus = 1.5 if tile_bonus > 1.0 else 0.5
	_coal_progress += assigned_workers * coal_byproduct_rate * get_efficiency() * coal_bonus
	
	var coal_to_add = int(floor(_coal_progress))
	if coal_to_add <= 0:
		return
	
	_coal_progress -= coal_to_add
	ResourceManager.add_resource("Coal", coal_to_add)

func get_additional_save_data() -> Dictionary:
	return {
		"coal_progress": _coal_progress,
	}

func apply_additional_save_data(data: Dictionary) -> void:
	_coal_progress = max(0.0, float(data.get("coal_progress", 0.0)))
