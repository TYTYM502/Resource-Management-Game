extends Node
## Manages technology research, unlocks, and progression.

signal tech_unlocked(tech_name: String)
signal tech_researched(tech_name: String)
signal building_unlocked(building_name: String)
signal research_started(tech_name: String)
signal research_progressed(tech_name: String, progress: int, total: int)
signal research_queue_changed(current_tech: String)
signal available_techs_changed()

## Tech tree structure
var _techs: Dictionary = {}
var _researched_techs: Array = []
var _available_techs: Array = []
var _current_research: String = ""
var _current_research_progress: int = 0

## Tech definitions: name -> {tier, cost_dict, prereqs[], buildings[], description}
var _tech_definitions: Dictionary = {
	# TIER 1: SURVIVAL (unlocked at start)
	"BasicGathering": {
		"tier": 1,
		"cost": {"Food": 0, "Research_Points": 0},
		"research_time": 0,
		"prerequisites": [],
		"unlocks_buildings": ["ForestCamp", "Library"],
		"description": "Basic wood gathering and knowledge pursuit",
	},
	"StoneMining": {
		"tier": 1,
		"cost": {"Research_Points": 8},
		"research_time": 4,
		"prerequisites": [],
		"unlocks_buildings": ["Quarry"],
		"description": "Quarry construction and stone mining",
	},
	"Agriculture": {
		"tier": 1,
		"cost": {"Research_Points": 12},
		"research_time": 6,
		"prerequisites": [],
		"unlocks_buildings": ["Farm"],
		"description": "Farm construction and food production",
	},
	"Housing": {
		"tier": 1,
		"cost": {"Research_Points": 6},
		"research_time": 3,
		"prerequisites": [],
		"unlocks_buildings": ["House"],
		"description": "Basic housing construction",
	},
	# TIER 2: PROCESSING
	"Sawmilling": {
		"tier": 2,
		"cost": {"Research_Points": 18},
		"research_time": 8,
		"prerequisites": ["BasicGathering"],
		"unlocks_buildings": ["Sawmill"],
		"description": "Wood processing into planks",
	},
	"Storage": {
		"tier": 2,
		"cost": {"Research_Points": 22},
		"research_time": 10,
		"prerequisites": ["BasicGathering", "StoneMining"],
		"unlocks_buildings": ["Warehouse"],
		"description": "Warehouse construction for expanded storage",
	},
	# TIER 3: INDUSTRY
	"Metallurgy": {
		"tier": 3,
		"cost": {"Research_Points": 35},
		"research_time": 16,
		"prerequisites": ["Sawmilling", "Storage"],
		"unlocks_buildings": ["Smelter"],
		"description": "Metal smelting and iron processing",
	},
	"Masonry": {
		"tier": 3,
		"cost": {"Research_Points": 30},
		"research_time": 14,
		"prerequisites": ["StoneMining", "Storage"],
		"unlocks_buildings": ["Kiln"],
		"description": "Brick and stone block production",
	},
	# TIER 4: ENERGY
	"CoalPower": {
		"tier": 4,
		"cost": {"Research_Points": 55},
		"research_time": 20,
		"prerequisites": ["Sawmilling", "Storage"],
		"unlocks_buildings": ["CoalPlant"],
		"description": "Coal-powered energy generation",
	},
	"SteamEngine": {
		"tier": 4,
		"cost": {"Research_Points": 80},
		"research_time": 28,
		"prerequisites": ["CoalPower"],
		"unlocks_buildings": ["SteamGenerator"],
		"description": "Steam-powered automation",
	},
	# TIER 5: ENDGAME
	"Automation": {
		"tier": 5,
		"cost": {"Research_Points": 120},
		"research_time": 40,
		"prerequisites": ["SteamEngine", "Storage"],
		"unlocks_buildings": [],
		"description": "Advanced automation systems",
	},
	"CentralEngine": {
		"tier": 5,
		"cost": {"Research_Points": 140},
		"research_time": 45,
		"prerequisites": ["Automation", "SteamEngine"],
		"unlocks_buildings": ["CentralEngine"],
		"description": "Final structure - achieve full automation",
	},
}

func _ready() -> void:
	_initialize_techs()
	GameManager.tick.connect(_on_game_tick)
	print("[TechTreeManager] Ready - %d techs loaded" % _techs.size())

## Initialize all techs
func _initialize_techs() -> void:
	for tech_name: String in _tech_definitions:
		var def = _tech_definitions[tech_name]
		_techs[tech_name] = {
			"name": tech_name,
			"tier": def["tier"],
			"cost": def["cost"],
			"research_time": def["research_time"],
			"prerequisites": def["prerequisites"],
			"unlocks_buildings": def["unlocks_buildings"],
			"description": def["description"],
			"is_researched": false,
		}
	
	if _techs.has("BasicGathering"):
		_techs["BasicGathering"]["is_researched"] = true
		_researched_techs.append("BasicGathering")
		for building_name: String in _techs["BasicGathering"]["unlocks_buildings"]:
			building_unlocked.emit(building_name)
			tech_unlocked.emit(building_name)
	
	_update_available_techs()

func _on_game_tick() -> void:
	if _current_research == "":
		return
	
	_current_research_progress += 1
	var total_time = get_research_total_time(_current_research)
	research_progressed.emit(_current_research, _current_research_progress, total_time)
	
	if _current_research_progress >= total_time:
		_complete_research(_current_research)

## Get all available techs
func get_available_techs() -> Array:
	return _available_techs.duplicate()

## Get all researched techs
func get_researched_techs() -> Array:
	return _researched_techs.duplicate()

## Check if a tech is researched
func is_tech_researched(tech_name: String) -> bool:
	if not _techs.has(tech_name):
		return false
	return _techs[tech_name]["is_researched"]

## Check if a tech can be researched now
func can_research_tech(tech_name: String) -> bool:
	if not _techs.has(tech_name):
		return false
	if _current_research != "":
		return false
	
	var tech = _techs[tech_name]
	if tech["is_researched"]:
		return false
	
	for prereq in tech["prerequisites"]:
		if not is_tech_researched(prereq):
			return false
	
	return ResourceManager.has_resources(tech["cost"])

## Start researching a tech
func research_tech(tech_name: String) -> bool:
	if not can_research_tech(tech_name):
		return false
	
	var tech = _techs[tech_name]
	ResourceManager.remove_resources(tech["cost"])
	_current_research = tech_name
	_current_research_progress = 0
	research_started.emit(tech_name)
	research_queue_changed.emit(_current_research)
	research_progressed.emit(_current_research, 0, get_research_total_time(_current_research))
	print("[TechTree] Research started: %s" % tech_name)
	return true

func _complete_research(tech_name: String) -> void:
	if not _techs.has(tech_name):
		return
	
	var tech = _techs[tech_name]
	tech["is_researched"] = true
	_researched_techs.append(tech_name)
	
	for building_name: String in tech["unlocks_buildings"]:
		print("[TechTree] Unlocked building: %s" % building_name)
		building_unlocked.emit(building_name)
		tech_unlocked.emit(building_name)
	
	_current_research = ""
	_current_research_progress = 0
	_update_available_techs()
	research_queue_changed.emit(_current_research)
	tech_researched.emit(tech_name)
	print("[TechTree] Tech researched: %s" % tech_name)

## Update which techs are available
func _update_available_techs() -> void:
	_available_techs.clear()
	
	for tech_name: String in _techs:
		var tech = _techs[tech_name]
		if tech["is_researched"]:
			continue
		
		var all_prereqs_met = true
		for prereq in tech["prerequisites"]:
			if not is_tech_researched(prereq):
				all_prereqs_met = false
				break
		
		if all_prereqs_met:
			_available_techs.append(tech_name)
	
	available_techs_changed.emit()

## Get tech info
func get_tech_info(tech_name: String) -> Dictionary:
	if not _techs.has(tech_name):
		return {}
	return _techs[tech_name].duplicate()

func get_current_research() -> String:
	return _current_research

func get_current_research_progress() -> int:
	return _current_research_progress

func get_research_total_time(tech_name: String) -> int:
	if not _techs.has(tech_name):
		return 0
	return _techs[tech_name]["research_time"]

func is_research_in_progress() -> bool:
	return _current_research != ""

func get_save_state() -> Dictionary:
	return {
		"researched_techs": _researched_techs.duplicate(),
		"current_research": _current_research,
		"current_research_progress": _current_research_progress,
	}

func apply_save_state(state: Dictionary) -> void:
	_techs.clear()
	_researched_techs.clear()
	_available_techs.clear()
	_current_research = ""
	_current_research_progress = 0
	_initialize_techs()
	
	for tech_name: String in state.get("researched_techs", []):
		if not _techs.has(tech_name):
			continue
		if not _techs[tech_name]["is_researched"]:
			_techs[tech_name]["is_researched"] = true
			if tech_name not in _researched_techs:
				_researched_techs.append(tech_name)
	
	_current_research = String(state.get("current_research", ""))
	_current_research_progress = int(state.get("current_research_progress", 0))
	_update_available_techs()
	
	for tech_name: String in _researched_techs:
		for building_name: String in _techs[tech_name]["unlocks_buildings"]:
			building_unlocked.emit(building_name)
			tech_unlocked.emit(building_name)

## Get all techs by tier
func get_techs_by_tier(tier: int) -> Array:
	var result = []
	for tech_name: String in _techs:
		if _techs[tech_name]["tier"] == tier:
			result.append(tech_name)
	return result

## Get all tier numbers
func get_all_tiers() -> Array:
	var tiers = []
	for tech_name: String in _techs:
		var tier = _techs[tech_name]["tier"]
		if tier not in tiers:
			tiers.append(tier)
	return tiers.sorted()

## Check if a building is unlocked
func is_building_unlocked(building_name: String) -> bool:
	for tech_name in _researched_techs:
		if building_name in _techs[tech_name]["unlocks_buildings"]:
			return true
	return false

## Get which tech unlocks a building
func get_tech_for_building(building_name: String) -> String:
	for tech_name: String in _techs:
		if building_name in _techs[tech_name]["unlocks_buildings"]:
			return tech_name
	return ""

## Debug: print all techs
func print_tech_tree() -> void:
	print("\n=== TECH TREE ===")
	for tier in get_all_tiers():
		print("\nTIER %d:" % tier)
		for tech_name in get_techs_by_tier(tier):
			var tech = _techs[tech_name]
			var status = "RESEARCHED" if tech["is_researched"] else "LOCKED"
			if tech_name == _current_research:
				status = "RESEARCHING"
			print("  [%s] %s - %s" % [status, tech_name, tech["description"]])
	print("================\n")
