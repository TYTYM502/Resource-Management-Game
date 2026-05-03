extends Node
## Manages random events that affect the game world.

signal event_triggered(event_name: String, event_data: Dictionary)
signal event_resolved(event_name: String)
signal event_notice(message: String, severity: String)

## Event types
enum EventType {
	DISASTER,
	BOOM,
	MIGRATION,
	ANOMALY,
}

## Event definitions
var _event_definitions: Dictionary = {
	# Disasters
	"Wildfire": {
		"type": EventType.DISASTER,
		"description": "A wildfire spreads through the forests and burns stored lumber.",
		"severity": 0.5,
		"duration": 5,
		"effects": {
			"production_penalty": {"gatherer": -0.15, "Forest Camp": -0.25},
			"resource_damage": {"Wood": 50},
		},
	},
	"Drought": {
		"type": EventType.DISASTER,
		"description": "A harsh drought cuts farm output and increases thirst.",
		"severity": 0.7,
		"duration": 8,
		"effects": {
			"production_penalty": {"Farm": -0.6},
			"consumption_increase": {"Water": 0.2},
		},
	},
	"Storm": {
		"type": EventType.DISASTER,
		"description": "A violent storm slows all outdoor work and disrupts buildings.",
		"severity": 0.4,
		"duration": 4,
		"effects": {
			"production_penalty": {"*": -0.25},
			"building_disruption": {"count": 2, "penalty": -0.35},
		},
	},
	"Fire": {
		"type": EventType.DISASTER,
		"description": "A fire breaks out in the settlement and halts one building.",
		"severity": 0.6,
		"duration": 4,
		"effects": {
			"building_disruption": {"count": 1, "penalty": -0.8},
			"resource_damage": {"Planks": 10, "Wood": 15},
		},
	},
	"Plague": {
		"type": EventType.DISASTER,
		"description": "A plague weakens the population and drives up food consumption.",
		"severity": 0.8,
		"duration": 10,
		"effects": {
			"population_loss": 0.15,
			"consumption_increase": {"Food": 0.5},
		},
	},
	# Booms
	"ResourceBoom": {
		"type": EventType.BOOM,
		"description": "Nearby resource veins make production surge across the settlement.",
		"severity": 0.3,
		"duration": 4,
		"effects": {
			"production_bonus": {"*": 0.35},
		},
	},
	"GoodHarvest": {
		"type": EventType.BOOM,
		"description": "A perfect harvest fills food stores and boosts farms.",
		"severity": 0.2,
		"duration": 3,
		"effects": {
			"resource_gain": {"Food": 60},
			"production_bonus": {"Farm": 0.4},
		},
	},
	"TradeCaravan": {
		"type": EventType.BOOM,
		"description": "A trade caravan arrives with supplies and useful parts.",
		"severity": 0.25,
		"duration": 1,
		"effects": {
			"resource_gain": {"Wood": 50, "Stone": 40, "Planks": 20},
		},
	},
	# Migration
	"Migration": {
		"type": EventType.MIGRATION,
		"description": "Newcomers join the settlement looking for work and shelter.",
		"severity": 0.3,
		"duration": 1,
		"effects": {
			"population_gain": 5,
		},
	},
	"Emigration": {
		"type": EventType.MIGRATION,
		"description": "Some citizens leave after hard times.",
		"severity": 0.2,
		"duration": 1,
		"effects": {
			"population_loss": 0.10,
		},
	},
}

## Active events (event_name -> event data)
var _active_events: Dictionary = {}
var _event_building_disruptions: Dictionary = {}  # event_name -> {instance_id: penalty}
var _building_name_lookup: Dictionary = {}  # instance_id -> building_name

## Event queue
var _event_spawn_chance: float = 0.05
var _last_event_tick: int = 0
var _min_ticks_between_events: int = 10

func _ready() -> void:
	GameManager.tick.connect(_on_game_tick)
	print("[EventSystem] Ready with %d events" % _event_definitions.size())

## Called every game tick
func _on_game_tick() -> void:
	var tick = GameManager.get_tick_count()
	
	if _should_spawn_event(tick):
		_spawn_random_event()
	
	_update_active_events()

func _should_spawn_event(tick: int) -> bool:
	if _active_events.size() > 0:
		return false
	if tick - _last_event_tick < _min_ticks_between_events:
		return false
	return randf() < _event_spawn_chance

func _spawn_random_event() -> void:
	var event_names = _event_definitions.keys()
	var chosen_event = event_names[randi() % event_names.size()]
	trigger_event(chosen_event)

func _build_event_data(event_name: String) -> Dictionary:
	var event_def = _event_definitions[event_name]
	var event_data = event_def.duplicate(true)
	event_data["name"] = event_name
	event_data["started_at"] = GameManager.get_tick_count()
	event_data["active"] = true
	event_data["notices"] = []
	return event_data

func _apply_event_effects(event_name: String, event_data: Dictionary) -> void:
	var effects = event_data.get("effects", {})
	
	if effects.has("resource_gain"):
		ResourceManager.add_resources(effects["resource_gain"])
	
	if effects.has("resource_damage"):
		for resource_name: String in effects["resource_damage"]:
			ResourceManager.remove_resource(resource_name, abs(int(effects["resource_damage"][resource_name])))
	
	if effects.has("population_gain"):
		PopulationManager.add_population(effects["population_gain"])
	
	if effects.has("population_loss"):
		var loss = int(ceil(PopulationManager.total_population * effects["population_loss"]))
		PopulationManager.remove_population(loss)
	
	if effects.has("building_disruption"):
		_apply_building_disruption(event_name, event_data, effects["building_disruption"])

func _apply_building_disruption(event_name: String, event_data: Dictionary, disruption_data: Dictionary) -> void:
	var valid_buildings: Array = []
	for building in GridManager.get_all_buildings():
		if building != null and is_instance_valid(building) and building.is_constructed:
			valid_buildings.append(building)
	
	if valid_buildings.is_empty():
		return
	
	var count: int = min(int(disruption_data.get("count", 1)), valid_buildings.size())
	var penalty: float = float(disruption_data.get("penalty", -0.3))
	var disrupted: Dictionary = {}
	var affected_names: Array = []
	
	for i in range(count):
		var choice_index = randi() % valid_buildings.size()
		var building = valid_buildings[choice_index]
		valid_buildings.remove_at(choice_index)
		
		var instance_id = building.get_instance_id()
		disrupted[instance_id] = penalty
		_building_name_lookup[instance_id] = building.building_name
		affected_names.append(building.building_name)
	
	if not disrupted.is_empty():
		_event_building_disruptions[event_name] = disrupted
		event_data["affected_buildings"] = affected_names
		var notice = "%s disrupted: %s" % [event_name, ", ".join(affected_names)]
		event_data["notices"].append(notice)
		event_notice.emit(notice, "warning")

func _update_active_events() -> void:
	var current_tick = GameManager.get_tick_count()
	var to_remove = []
	
	for event_name: String in _active_events:
		var event = _active_events[event_name]
		var elapsed = current_tick - int(event["started_at"])
		if elapsed >= int(event["duration"]):
			to_remove.append(event_name)
	
	for event_name in to_remove:
		_clear_event_side_effects(event_name)
		_active_events.erase(event_name)
		event_resolved.emit(event_name)
		print("[EventSystem] Event resolved: %s" % event_name)

func _clear_event_side_effects(event_name: String) -> void:
	if _event_building_disruptions.has(event_name):
		_event_building_disruptions.erase(event_name)

func get_production_modifier(building: Node, building_type: String, building_name: String) -> float:
	var modifier = 0.0
	
	for event_name: String in _active_events:
		var event = _active_events[event_name]
		var effects = event.get("effects", {})
		
		if effects.has("production_penalty"):
			modifier += _get_named_modifier(effects["production_penalty"], building_type, building_name)
		
		if effects.has("production_bonus"):
			modifier += _get_named_modifier(effects["production_bonus"], building_type, building_name)
	
	modifier += _get_building_disruption_modifier(building)
	return modifier

func _get_named_modifier(modifiers: Dictionary, building_type: String, building_name: String) -> float:
	var total := 0.0
	if modifiers.has("*"):
		total += float(modifiers["*"])
	if modifiers.has(building_type):
		total += float(modifiers[building_type])
	if modifiers.has(building_name):
		total += float(modifiers[building_name])
	return total

func _get_building_disruption_modifier(building: Node) -> float:
	if building == null or not is_instance_valid(building):
		return 0.0
	
	var instance_id = building.get_instance_id()
	var total := 0.0
	for event_name: String in _event_building_disruptions:
		var disrupted: Dictionary = _event_building_disruptions[event_name]
		if disrupted.has(instance_id):
			total += float(disrupted[instance_id])
	return total

func get_consumption_multiplier(resource_name: String) -> float:
	var multiplier = 1.0
	
	for event_name: String in _active_events:
		var event = _active_events[event_name]
		var effects = event.get("effects", {})
		if effects.has("consumption_increase") and effects["consumption_increase"].has(resource_name):
			multiplier += float(effects["consumption_increase"][resource_name])
	
	return multiplier

func get_active_events() -> Array:
	return _active_events.keys()

func get_event_info(event_name: String) -> Dictionary:
	if _active_events.has(event_name):
		return _active_events[event_name].duplicate(true)
	return {}

func get_event_remaining_ticks(event_name: String) -> int:
	if not _active_events.has(event_name):
		return 0
	var event = _active_events[event_name]
	var elapsed = GameManager.get_tick_count() - int(event["started_at"])
	return max(0, int(event["duration"]) - elapsed)

func get_event_summary(event_name: String) -> String:
	if not _active_events.has(event_name):
		return ""
	
	var event = _active_events[event_name]
	var summary = "%s (%dt)\n%s" % [event_name, get_event_remaining_ticks(event_name), event.get("description", "")]
	if event.has("affected_buildings") and event["affected_buildings"].size() > 0:
		summary += "\nAffected: " + ", ".join(event["affected_buildings"])
	return summary

func print_events() -> void:
	print("\n=== ACTIVE EVENTS ===")
	if _active_events.size() == 0:
		print("(None)")
	else:
		for event_name: String in _active_events:
			print("  %s" % get_event_summary(event_name).replace("\n", " | "))
	print("====================\n")

func trigger_event(event_name: String) -> void:
	if not _event_definitions.has(event_name):
		push_error("[EventSystem] Unknown event: %s" % event_name)
		return
	
	var event_data = _build_event_data(event_name)
	_active_events[event_name] = event_data
	_last_event_tick = GameManager.get_tick_count()
	_apply_event_effects(event_name, event_data)
	print("[EventSystem] Event triggered: %s" % event_name)
	event_triggered.emit(event_name, event_data)
	event_notice.emit("%s started" % event_name, "info")

func reset_for_load() -> void:
	var active_names = _active_events.keys()
	for event_name in active_names:
		_clear_event_side_effects(event_name)
	_active_events.clear()
	_event_building_disruptions.clear()
	_building_name_lookup.clear()
	_last_event_tick = 0
