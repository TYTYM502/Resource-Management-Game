extends "res://scripts/core/Building.gd"
## Central Engine: final structure. Sustain full operation to win the game.

@export var steam_cost_per_tick: int = 2
@export var power_cost_per_tick: int = 5

func _ready() -> void:
	building_name = "Central Engine"
	building_type = "endgame"
	set_build_cost({
		"Stone": 90,
		"Planks": 28,
		"Steam": 20,
		"Research_Points": 80,
	})
	build_time = 10
	max_workers = 3
	base_efficiency = 1.0
	energy_required = power_cost_per_tick
	super._ready()

func _on_tick() -> void:
	super._on_tick()
	if not is_constructed:
		return
	_run_engine()

func _run_engine() -> void:
	var efficiency = get_efficiency()
	var is_active = false
	
	if assigned_workers == max_workers:
		if ResourceManager.has_resources({
			"Power": power_cost_per_tick,
			"Steam": steam_cost_per_tick,
		}):
			ResourceManager.remove_resources({
				"Power": power_cost_per_tick,
				"Steam": steam_cost_per_tick,
			})
			is_active = efficiency >= 1.0
	
	GameManager.report_central_engine_status(is_active, efficiency)

func get_detail_lines() -> Array:
	var progress = GameManager.get_central_engine_progress()
	return [
		"Consumes Power: %d/tick" % power_cost_per_tick,
		"Consumes Steam: %d/tick" % steam_cost_per_tick,
		"Needs Workers: %d/%d" % [assigned_workers, max_workers],
		"Stability: %d/%d" % [progress["current"], progress["required"]],
	]
