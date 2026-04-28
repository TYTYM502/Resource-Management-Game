extends "res://scripts/core/Building.gd"
## Warehouse: Increases storage capacity for all resources.
## Effect: +50 storage per resource type per warehouse

@export var storage_boost_per_resource: int = 50

func _ready() -> void:
	building_name = "Warehouse"
	building_type = "storage"
	
	# Warehouse costs
	set_build_cost({
		"Wood": 40,
		"Stone": 40,
		"Planks": 10,
	})
	build_time = 7  # 7 ticks to build
	max_workers = 0  # No workers needed
	
	super._ready()

func _on_tick() -> void:
	super._on_tick()
	
	if not is_constructed:
		return
	
	# Warehouses just exist; they don't produce anything
	# Their effect is registered when they're placed

## Called when construction is complete
func _on_construction_complete() -> void:
	super._on_construction_complete()
	_apply_storage_bonus()

## Apply storage bonus to all resource types
func _apply_storage_bonus() -> void:
	var all_resources = ResourceManager.get_all_resource_names()
	for resource_name in all_resources:
		var current_max = ResourceManager.get_resource_max(resource_name)
		var new_max = current_max + storage_boost_per_resource
		ResourceManager.set_resource_max(resource_name, new_max)
	
	print("[Warehouse] Storage increased +%d per resource" % storage_boost_per_resource)
