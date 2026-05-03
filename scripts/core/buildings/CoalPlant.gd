extends "res://scripts/core/Building.gd"
## Coal Plant: burns coal to generate power for the settlement.

@export var coal_cost_per_tick: int = 2
@export var power_output_per_tick: int = 10

func _ready() -> void:
	building_name = "Coal Plant"
	building_type = "energy"
	set_build_cost({
		"Stone": 60,
		"Planks": 16,
		"Wood": 16,
	})
	build_time = 8
	max_workers = 2
	base_efficiency = 1.0
	super._ready()

func _on_tick() -> void:
	super._on_tick()
	if not is_constructed:
		return
	_generate_power()

func _generate_power() -> void:
	if assigned_workers == 0:
		return
	if should_throttle_outputs(["Power"]):
		return
	
	var efficiency = get_efficiency()
	var coal_needed = max(1, int(ceil(coal_cost_per_tick * efficiency)))
	var power_to_add = max(1, int(power_output_per_tick * efficiency))
	
	if not ResourceManager.has_resources({"Coal": coal_needed}):
		return
	
	ResourceManager.remove_resource("Coal", coal_needed)
	ResourceManager.add_resource("Power", power_to_add)

func get_detail_lines() -> Array:
	return [
		"Consumes Coal: %d/tick" % coal_cost_per_tick,
		"Produces Power: %d/tick" % power_output_per_tick,
	]
