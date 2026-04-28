extends Node
## Central event manager: handles inter-system communication via signals.

# Building events
signal building_constructed(building: Node)
signal building_destroyed(building: Node)
signal building_upgraded(building: Node)

# Worker events
signal workers_assigned(building: Node, count: int)
signal workers_unassigned(building: Node, count: int)

# Tech events
signal tech_unlocked(tech_name: String)
signal tech_researched(tech_name: String)

# Game events
signal disaster_struck(disaster_type: String, severity: float)
signal resource_boom(resource_name: String, amount: int)
signal population_changed(new_population: int)

# Debug
signal debug_event(message: String)

func _ready() -> void:
	print("[EventManager] Ready")

## Broadcast a custom signal
func emit_event(signal_name: String, args: Array = []) -> void:
	if has_signal(signal_name):
		emit_signal.callv([signal_name] + args)
	else:
		push_warning("[EventManager] Unknown signal: %s" % signal_name)

## Log debug event
func debug(message: String) -> void:
	debug_event.emit(message)
