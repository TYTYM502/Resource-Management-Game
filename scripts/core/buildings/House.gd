extends "res://scripts/core/Building.gd"
## House: Provides housing for population. No production, only storage.

func _ready() -> void:
	building_name = "House"
	building_type = "housing"
	
	# House costs
	set_build_cost({
		"Wood": 30,
		"Stone": 20,
		"Planks": 5,
	})
	build_time = 3  # Quick to build
	max_workers = 0  # No workers needed
	
	super._ready()

func _on_tick() -> void:
	super._on_tick()
	
	if not is_constructed:
		return
	
	# Register this house with population manager on first completion
	if is_constructed and not has_meta("registered"):
		PopulationManager.register_housing(self)
		set_meta("registered", true)

func _on_loaded_state() -> void:
	if is_constructed:
		PopulationManager.register_housing(self)
		set_meta("registered", true)

func on_removed_from_world() -> void:
	if has_meta("registered"):
		PopulationManager.unregister_housing(self)
		remove_meta("registered")
