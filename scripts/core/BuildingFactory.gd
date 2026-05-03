extends Node
## Factory for creating building instances.

class_name BuildingFactory

## Building prefab types
const BUILDING_CLASSES: Dictionary = {
	"House": "res://scripts/core/buildings/House.gd",
	"ForestCamp": "res://scripts/core/buildings/ForestCamp.gd",
	"Quarry": "res://scripts/core/buildings/Quarry.gd",
	"Farm": "res://scripts/core/buildings/Farm.gd",
	"Sawmill": "res://scripts/core/buildings/Sawmill.gd",
	"Warehouse": "res://scripts/core/buildings/Warehouse.gd",
	"Library": "res://scripts/core/buildings/Library.gd",
	"CoalPlant": "res://scripts/core/buildings/CoalPlant.gd",
	"SteamGenerator": "res://scripts/core/buildings/SteamGenerator.gd",
	"CentralEngine": "res://scripts/core/buildings/CentralEngine.gd",
}

## Create a building instance by name
static func create_building(building_name: String) -> Building:
	if not BUILDING_CLASSES.has(building_name):
		push_error("[BuildingFactory] Unknown building: %s" % building_name)
		return null
	
	var script_path = BUILDING_CLASSES[building_name]
	var script = load(script_path)
	
	if not script:
		push_error("[BuildingFactory] Failed to load script: %s" % script_path)
		return null
	
	var building = Node2D.new()
	building.set_script(script)
	
	return building

## Get all available building names
static func get_all_buildings() -> Array:
	return BUILDING_CLASSES.keys()

## Check if a building is unlocked
static func is_building_unlocked(building_name: String) -> bool:
	return TechTreeManager.is_building_unlocked(building_name)

## Get building cost (without creating instance)
static func get_building_cost(building_name: String) -> Dictionary:
	# Quick lookup - you can expand this with a data file later
	match building_name:
		"House":
			return {"Wood": 24, "Stone": 16, "Planks": 4}
		"ForestCamp":
			return {"Wood": 20, "Stone": 10}
		"Quarry":
			return {"Wood": 22, "Stone": 12}
		"Farm":
			return {"Wood": 15, "Stone": 10, "Planks": 2}
		"Sawmill":
			return {"Wood": 35, "Stone": 20, "Planks": 4}
		"Warehouse":
			return {"Wood": 30, "Stone": 30, "Planks": 8}
		"Library":
			return {"Wood": 28, "Stone": 18, "Planks": 8}
		"CoalPlant":
			return {"Stone": 60, "Planks": 16, "Wood": 16}
		"SteamGenerator":
			return {"Stone": 55, "Planks": 18, "Wood": 12}
		"CentralEngine":
			return {"Stone": 90, "Planks": 28, "Steam": 20, "Research_Points": 80}
	
	return {}
