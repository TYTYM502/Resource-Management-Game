extends Node
## Manages all game resources: storage, limits, consumption, decay, and signals.

signal resource_changed(resource_name: String, new_amount: int)
signal resource_depleted(resource_name: String)
signal storage_full(resource_name: String)
signal resource_low(resource_name: String, amount: int, max_amount: int)
signal resource_capacity_changed(resource_name: String, new_max: int)

## Storage structure: { "resource_name": { "amount": int, "max": int } }
var _resources: Dictionary = {}
var _low_resource_state: Dictionary = {}

## Per-tick passive decay for spoilable resources.
var _resource_decay_per_tick: Dictionary = {
	"Food": 1,
	"Power": 3,
}

## Resource definitions with initial amounts and storage caps
var _resource_definitions: Dictionary = {
	# Tier 1: Raw (early survival)
	"Wood": {"initial": 50, "max": 500},
	"Stone": {"initial": 50, "max": 500},
	"Food": {"initial": 100, "max": 300},
	"Water": {"initial": 100, "max": 400},
	"Clay": {"initial": 0, "max": 300},
	
	# Tier 2: Refined
	"Planks": {"initial": 10, "max": 200},
	"Bricks": {"initial": 0, "max": 200},
	"Stone_Blocks": {"initial": 0, "max": 200},
	"Charcoal": {"initial": 0, "max": 150},
	
	# Tier 3: Industrial
	"Iron_Ore": {"initial": 0, "max": 300},
	"Iron_Ingots": {"initial": 0, "max": 200},
	"Steel": {"initial": 0, "max": 150},
	"Tools": {"initial": 5, "max": 100},
	"Parts": {"initial": 0, "max": 100},
	
	# Tier 4: Energy
	"Coal": {"initial": 0, "max": 200},
	"Fuel": {"initial": 0, "max": 150},
	"Power": {"initial": 0, "max": 100},
	"Steam": {"initial": 0, "max": 100},
	
	# Tier 5: Advanced
	"Machinery": {"initial": 0, "max": 50},
	"Circuits": {"initial": 0, "max": 50},
	"Research_Points": {"initial": 0, "max": 500},
	"Advanced_Components": {"initial": 0, "max": 50},
}

func _ready() -> void:
	_initialize_resources()
	GameManager.tick.connect(_on_game_tick)

func _initialize_resources() -> void:
	"""Initialize all resources with their starting values."""
	_resources.clear()
	_low_resource_state.clear()
	for resource_name: String in _resource_definitions:
		var def = _resource_definitions[resource_name]
		_resources[resource_name] = {
			"amount": def["initial"],
			"max": def["max"]
		}
		_low_resource_state[resource_name] = false

func _on_game_tick() -> void:
	_apply_resource_decay()

func _apply_resource_decay() -> void:
	for resource_name: String in _resource_decay_per_tick:
		var decay_amount: int = _resource_decay_per_tick[resource_name]
		if decay_amount <= 0:
			continue
		
		if get_resource(resource_name) > 0:
			remove_resource(resource_name, decay_amount)

## Get current amount of a resource
func get_resource(resource_name: String) -> int:
	if not _resources.has(resource_name):
		push_error("Resource '%s' not found" % resource_name)
		return 0
	return _resources[resource_name]["amount"]

## Get max storage for a resource
func get_resource_max(resource_name: String) -> int:
	if not _resources.has(resource_name):
		push_error("Resource '%s' not found" % resource_name)
		return 0
	return _resources[resource_name]["max"]

## Get all resources as a dictionary
func get_all_resources() -> Dictionary:
	var result = {}
	for resource_name in _resources:
		result[resource_name] = _resources[resource_name]["amount"]
	return result

## Set max storage for a resource
func set_resource_max(resource_name: String, new_max: int) -> void:
	if not _resources.has(resource_name):
		push_error("Resource '%s' not found" % resource_name)
		return
	
	_resources[resource_name]["max"] = max(0, new_max)
	
	# Clamp current amount if it exceeds new max
	if _resources[resource_name]["amount"] > new_max:
		_resources[resource_name]["amount"] = new_max
	
	resource_capacity_changed.emit(resource_name, _resources[resource_name]["max"])
	_check_low_resource(resource_name)

## Add resource (respects storage cap)
func add_resource(resource_name: String, amount: int) -> bool:
	if not _resources.has(resource_name):
		push_error("Resource '%s' not found" % resource_name)
		return false
	
	if amount <= 0:
		return true
	
	var data = _resources[resource_name]
	var new_amount = min(data["amount"] + amount, data["max"])
	var added = new_amount - data["amount"]
	data["amount"] = new_amount
	
	resource_changed.emit(resource_name, new_amount)
	
	if new_amount == data["max"] and not GameManager.is_restoring_save():
		storage_full.emit(resource_name)
	
	_check_low_resource(resource_name)
	
	return added == amount  # Returns true if full amount was added

## Remove resource (cannot go below 0)
func remove_resource(resource_name: String, amount: int) -> bool:
	if not _resources.has(resource_name):
		push_error("Resource '%s' not found" % resource_name)
		return false
	
	if amount <= 0:
		return true
	
	var data = _resources[resource_name]
	var actual_removed = min(amount, data["amount"])
	data["amount"] -= actual_removed
	
	resource_changed.emit(resource_name, data["amount"])
	
	if data["amount"] == 0:
		resource_depleted.emit(resource_name)
	
	_check_low_resource(resource_name)
	
	return actual_removed == amount  # Returns true if full amount was removed

## Remove multiple resources (dictionary: {"resource": amount, ...})
## Returns true only if ALL resources could be removed
func remove_resources(resources: Dictionary) -> bool:
	# First check if we have enough
	for resource_name: String in resources:
		if get_resource(resource_name) < resources[resource_name]:
			return false
	
	# Then remove all
	for resource_name: String in resources:
		remove_resource(resource_name, resources[resource_name])
	
	return true

## Add multiple resources
func add_resources(resources: Dictionary) -> void:
	for resource_name: String in resources:
		add_resource(resource_name, resources[resource_name])

## Check if we have enough resources (without removing)
func has_resources(resources: Dictionary) -> bool:
	for resource_name: String in resources:
		if get_resource(resource_name) < resources[resource_name]:
			return false
	return true

## Set resource to a specific amount (for testing/loading)
func set_resource(resource_name: String, amount: int) -> void:
	if not _resources.has(resource_name):
		push_error("Resource '%s' not found" % resource_name)
		return
	
	_resources[resource_name]["amount"] = clamp(amount, 0, _resources[resource_name]["max"])
	resource_changed.emit(resource_name, _resources[resource_name]["amount"])
	_check_low_resource(resource_name)

## Get all resource names
func get_all_resource_names() -> Array:
	return _resources.keys()

func get_save_state() -> Dictionary:
	var amounts := {}
	for resource_name: String in _resources:
		amounts[resource_name] = _resources[resource_name]["amount"]
	return amounts

func apply_save_state(saved_amounts: Dictionary) -> void:
	_initialize_resources()
	for resource_name: String in saved_amounts:
		if _resources.has(resource_name):
			set_resource(resource_name, int(saved_amounts[resource_name]))

func _check_low_resource(resource_name: String) -> void:
	if not _resources.has(resource_name):
		return
	
	var amount: int = _resources[resource_name]["amount"]
	var max_amount: int = _resources[resource_name]["max"]
	var is_low := amount <= max(5, int(max_amount * 0.10))
	if GameManager.is_restoring_save():
		_low_resource_state[resource_name] = is_low
		return
	
	if is_low and not _low_resource_state.get(resource_name, false):
		_low_resource_state[resource_name] = true
		resource_low.emit(resource_name, amount, max_amount)
	elif not is_low:
		_low_resource_state[resource_name] = false

## Debug: Print all resources
func print_resources() -> void:
	print("\n=== RESOURCES ===")
	for resource_name in _resources:
		var data = _resources[resource_name]
		print("%s: %d / %d" % [resource_name, data["amount"], data["max"]])
	print("================\n")
