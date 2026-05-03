extends "res://scripts/core/Building.gd"
## Steam Generator: converts power and water into steam for late-game industry.

@export var water_cost_per_tick: int = 2
@export var steam_output_per_tick: int = 6

func _ready() -> void:
	building_name = "Steam Generator"
	building_type = "energy"
	set_build_cost({
		"Stone": 55,
		"Planks": 18,
		"Wood": 12,
	})
	build_time = 8
	max_workers = 2
	base_efficiency = 1.0
	energy_required = 3
	super._ready()

func _on_tick() -> void:
	super._on_tick()
	if not is_constructed:
		return
	_generate_steam()

func _generate_steam() -> void:
	if assigned_workers == 0:
		return
	if should_throttle_outputs(["Steam"]):
		return
	
	var efficiency = get_efficiency()
	var water_needed = max(1, int(ceil(water_cost_per_tick * efficiency)))
	var power_needed = max(1, int(ceil(energy_required * efficiency)))
	var steam_to_add = max(1, int(steam_output_per_tick * efficiency))
	
	if not ResourceManager.has_resources({"Water": water_needed, "Power": power_needed}):
		return
	
	ResourceManager.remove_resources({
		"Water": water_needed,
		"Power": power_needed,
	})
	ResourceManager.add_resource("Steam", steam_to_add)

func get_detail_lines() -> Array:
	return [
		"Consumes Water: %d/tick" % water_cost_per_tick,
		"Consumes Power: %d/tick" % energy_required,
		"Produces Steam: %d/tick" % steam_output_per_tick,
	]
