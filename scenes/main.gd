extends Node2D
## Main game scene controller. Initializes systems and manages UI.

@onready var top_bar = $GameContainer/TopBar
@onready var game_world = $GameContainer/GameWorld
@onready var tile_display = $GameContainer/GameWorld/TileDisplay
@onready var building_container = $GameContainer/GameWorld/BuildingContainer
@onready var debug_panel = $GameContainer/DebugPanel
@onready var building_panel = $GameContainer/BuildingPanel
@onready var event_panel = $GameContainer/EventPanel

@onready var time_label = $GameContainer/TopBar/MarginContainer/HBoxContainer/TimeLabel
@onready var population_label = $GameContainer/TopBar/MarginContainer/HBoxContainer/PopulationLabel
@onready var resources_container = $GameContainer/TopBar/MarginContainer/HBoxContainer/ResourcesContainer
@onready var pause_button = $GameContainer/TopBar/MarginContainer/HBoxContainer/PauseButton
@onready var debug_button = $GameContainer/TopBar/MarginContainer/HBoxContainer/DebugButton
@onready var top_bar_hbox = $GameContainer/TopBar/MarginContainer/HBoxContainer

var _show_debug: bool = false

## Building placement
var _selected_building_type: String = ""
var _preview_position: Vector2i = Vector2i.ZERO
var _all_buildings: Array = []  # Tracks constructed buildings

## Visual system
var _visualizer: BuildingVisualizer
var _building_menu: VBoxContainer
var _new_game_button: Button
var _save_button: Button
var _load_button: Button
var _state_label: Label
var _objective_label: Label
var _placement_label: Label

func _ready() -> void:
	print("\n=== GAME START ===\n")
	
	# Initialize systems
	await get_tree().process_frame  # Ensure autoloads are ready
	
	# Start game
	GameManager.start_game()
	
	# Set up signals
	GameManager.tick.connect(_on_game_tick)
	PopulationManager.population_changed.connect(_on_population_changed)
	PopulationManager.automation_state_changed.connect(_on_automation_state_changed)
	GameManager.game_paused.connect(_refresh_pause_button)
	GameManager.game_resumed.connect(_refresh_pause_button)
	GameManager.game_state_changed.connect(_on_game_state_changed)
	ResourceManager.resource_changed.connect(_on_resource_changed)
	
	# UI connections
	pause_button.pressed.connect(_on_pause_pressed)
	debug_button.pressed.connect(_on_debug_pressed)
	_create_save_load_buttons()
	
	# Initial UI setup
	_create_resource_labels()
	_render_grid()
	_create_build_buttons()
	_refresh_pause_button()
	_refresh_objective_label()
	_refresh_placement_label("", false)
	
	# Initialize visualizer
	_visualizer = BuildingVisualizer.new()
	
	# Initialize building panel
	building_panel.on_building_clicked = func(b): pass  # Placeholder for now
	add_child(_visualizer)
	_visualizer.initialize(tile_display, building_container, game_world)
	_show_startup_guidance()
	
	print("[Main] Scene ready\n")

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_SPACE:
				GameManager.toggle_pause()
				get_tree().root.set_input_as_handled()
			KEY_F1:
				_on_debug_pressed()
				get_tree().root.set_input_as_handled()
			KEY_F2:
				new_game()
				get_tree().root.set_input_as_handled()
			KEY_F5:
				save_game()
				get_tree().root.set_input_as_handled()
			KEY_F9:
				load_game()
				get_tree().root.set_input_as_handled()
			KEY_ESCAPE:
				_selected_building_type = ""
				_building_menu.clear_selection()
				_visualizer.clear_preview()
				get_tree().root.set_input_as_handled()
	
	# Handle building placement clicks
	if event is InputEventMouseButton and event.pressed:
		if GameManager.current_state == GameManager.GameState.GAME_OVER or GameManager.current_state == GameManager.GameState.WON:
			return
		if event.button_index == MOUSE_BUTTON_LEFT:
			if _selected_building_type != "":
				_try_place_building(get_global_mouse_position())
				get_tree().root.set_input_as_handled()
			else:
				# Check if clicking on a building
				var building = _get_building_at_position(get_global_mouse_position())
				if building != null:
					building_panel.on_building_clicked(building)
					get_tree().root.set_input_as_handled()

func _process(_delta: float) -> void:
	# Update building placement preview
	if _selected_building_type != "":
		_update_preview_position(get_global_mouse_position())

## Create resource display labels in top bar
func _create_resource_labels() -> void:
	# Show key resources in the top bar (not all 24)
	var display_resources = ["Food", "Wood", "Stone", "Coal", "Power", "Water", "Planks", "Research_Points"]
	
	for resource_name in display_resources:
		var label_component = ResourceLabel.new()
		label_component.resource_name = resource_name
		resources_container.add_child(label_component)

## Render the map grid with tiles
func _render_grid() -> void:
	var map_dims = GridManager.get_map_dimensions()
	var tile_size = GridManager.GRID_SIZE
	
	for x in range(map_dims.x):
		for y in range(map_dims.y):
			var grid_pos = Vector2i(x, y)
			var world_pos = grid_pos * tile_size
			
			# Draw tile background
			var rect = Rect2(world_pos, Vector2(tile_size, tile_size))
			var tile_type = GridManager.get_tile_type(grid_pos)
			
			var color = Color.DARK_GRAY
			match tile_type:
				GridManager.TileType.FOREST:
					color = Color.GREEN
				GridManager.TileType.STONE:
					color = Color.GRAY
				GridManager.TileType.FERTILE:
					color = Color.YELLOW
				GridManager.TileType.WATER:
					color = Color.BLUE
				GridManager.TileType.MOUNTAIN:
					color = Color.DARK_GRAY
			
			var rect_node = ColorRect.new()
			rect_node.color = color
			rect_node.position = world_pos
			rect_node.size = Vector2(tile_size, tile_size)
			tile_display.add_child(rect_node)
			
			# Add grid line
			var line = Line2D.new()
			line.points = [Vector2.ZERO, Vector2(tile_size, 0), Vector2(tile_size, tile_size), Vector2(0, tile_size), Vector2.ZERO]
			line.default_color = Color.BLACK
			line.width = 1.0
			line.position = world_pos
			tile_display.add_child(line)

## Update every tick
func _on_game_tick() -> void:
	_update_ui()
	_update_debug_panel()
	_update_building_visuals()

## Update UI display
func _update_ui() -> void:
	# Update time label
	time_label.text = "Time: %s" % GameManager.get_formatted_time()
	_refresh_state_label()
	_refresh_objective_label()

## Update when population changes
func _on_population_changed(total: int, assigned: int, idle: int) -> void:
	var automation_suffix = " [AUTO]" if PopulationManager.is_automation_enabled() else ""
	population_label.text = "Pop: %d (%d idle / %d assigned)%s" % [total, idle, assigned, automation_suffix]

func _on_automation_state_changed(_enabled: bool) -> void:
	var stats = PopulationManager.get_population_stats()
	_on_population_changed(stats["total"], stats["assigned"], stats["idle"])

func _on_resource_changed(_resource_name: String, _new_amount: int) -> void:
	_refresh_current_preview()

## Pause button pressed
func _on_pause_pressed() -> void:
	GameManager.toggle_pause()

func _refresh_pause_button() -> void:
	var current_state = GameManager.current_state
	if current_state == GameManager.GameState.GAME_OVER:
		pause_button.text = "Game Over"
		pause_button.disabled = true
	elif current_state == GameManager.GameState.WON:
		pause_button.text = "Victory"
		pause_button.disabled = true
	else:
		pause_button.text = "Resume (Space)" if GameManager.is_paused else "Pause (Space)"
		pause_button.disabled = false

func _refresh_state_label() -> void:
	if _state_label == null:
		return
	
	match GameManager.current_state:
		GameManager.GameState.PAUSED:
			_state_label.text = "State: Paused"
			_state_label.modulate = Color.GOLD
		GameManager.GameState.GAME_OVER:
			_state_label.text = "State: Defeat"
			_state_label.modulate = Color(1.0, 0.45, 0.45)
		GameManager.GameState.WON:
			_state_label.text = "State: Victory"
			_state_label.modulate = Color(0.6, 1.0, 0.6)
		_:
			_state_label.text = "State: Running"
			_state_label.modulate = Color.WHITE

func _on_game_state_changed(new_state: String) -> void:
	_refresh_pause_button()
	_refresh_state_label()
	if new_state == "GAME_OVER" or new_state == "WON":
		_selected_building_type = ""
		if _building_menu != null:
			_building_menu.clear_selection()
			_building_menu.set_interactable(false)
		if _visualizer != null:
			_visualizer.clear_preview()
	elif (new_state == "RUNNING" or new_state == "PAUSED") and _building_menu != null:
		_building_menu.set_interactable(true)
		_refresh_current_preview()

## Debug button pressed
func _on_debug_pressed() -> void:
	_show_debug = not _show_debug
	debug_panel.visible = _show_debug

## Update debug panel
func _update_debug_panel() -> void:
	if not _show_debug:
		return
	
	var stats = PopulationManager.get_population_stats()
	
	# Update resource list
	var resource_text = "Resources (sample):\n"
	var resources = ResourceManager.get_all_resources()
	var sample_resources = ["Food", "Wood", "Stone", "Coal", "Power", "Water", "Planks", "Steam"]
	for res in sample_resources:
		if resources.has(res):
			resource_text += "%s: %d\n" % [res, resources[res]]
	
	debug_panel.get_node("VBoxContainer/ResourcesList").text = resource_text
	
	# Update population list
	var pop_text = "Population:\n"
	pop_text += "Total: %d\n" % stats["total"]
	pop_text += "Assigned: %d\n" % stats["assigned"]
	pop_text += "Idle: %d\n" % stats["idle"]
	pop_text += "Capacity: %d\n" % stats["housing_capacity"]
	debug_panel.get_node("VBoxContainer/PopulationList").text = pop_text
	
	# Update buildings list
	var buildings_text = "Buildings: %d\n" % GridManager.get_all_buildings().size()
	var engine_progress = GameManager.get_central_engine_progress()
	buildings_text += "Engine: %d/%d\n" % [engine_progress["current"], engine_progress["required"]]
	debug_panel.get_node("VBoxContainer/BuildingsList").text = buildings_text
	
	# Update active events
	var events = EventSystem.get_active_events()
	var events_text = "Events: %d\n" % events.size()
	for event_name in events:
		var event_info = EventSystem.get_event_info(event_name)
		events_text += "%s (%d/%d)\n" % [event_name, GameManager.get_tick_count() - event_info["started_at"], event_info["duration"]]
	
	# Try to update events label (create if needed)
	if not debug_panel.get_node("VBoxContainer").has_node("EventsList"):
		var events_label = Label.new()
		events_label.name = "EventsList"
		debug_panel.get_node("VBoxContainer").add_child(events_label)
	
	debug_panel.get_node("VBoxContainer/EventsList").text = events_text

## Update building visuals (construction progress, etc.)
func _update_building_visuals() -> void:
	for building in _all_buildings:
		_visualizer.update_building_visual(building.position_on_grid, building)

## Create build menu buttons
func _create_build_buttons() -> void:
	# Create menu container
	_building_menu = VBoxContainer.new()
	_building_menu.position = Vector2(10, 110)
	add_child(_building_menu)
	
	# Attach our BuildingMenu script
	_building_menu.set_script(load("res://scripts/ui/BuildingMenu.gd"))
	_building_menu.setup(_on_build_button_pressed)
	_building_menu.set_interactable(true)

func _create_save_load_buttons() -> void:
	_state_label = Label.new()
	_state_label.text = "State: Running"
	_state_label.custom_minimum_size = Vector2(100, 0)
	top_bar_hbox.add_child(_state_label)

	_objective_label = Label.new()
	_objective_label.text = "Goal: Stabilize the settlement"
	_objective_label.custom_minimum_size = Vector2(240, 0)
	top_bar_hbox.add_child(_objective_label)

	_placement_label = Label.new()
	_placement_label.text = ""
	_placement_label.custom_minimum_size = Vector2(260, 0)
	top_bar_hbox.add_child(_placement_label)

	_new_game_button = Button.new()
	_new_game_button.text = "New Game (F2)"
	_new_game_button.custom_minimum_size = Vector2(110, 0)
	_new_game_button.pressed.connect(new_game)
	top_bar_hbox.add_child(_new_game_button)

	_save_button = Button.new()
	_save_button.text = "Save (F5)"
	_save_button.custom_minimum_size = Vector2(90, 0)
	_save_button.pressed.connect(save_game)
	top_bar_hbox.add_child(_save_button)
	
	_load_button = Button.new()
	_load_button.text = "Load (F9)"
	_load_button.custom_minimum_size = Vector2(90, 0)
	_load_button.pressed.connect(load_game)
	top_bar_hbox.add_child(_load_button)

## Handle build button press
func _on_build_button_pressed(building_type: String, button: Button = null) -> void:
	if _selected_building_type == building_type:
		_selected_building_type = ""
		_building_menu.clear_selection()
		_visualizer.clear_preview()
		print("[Main] Building selection cleared")
	else:
		_selected_building_type = building_type
		_building_menu.set_selected(building_type)
		_refresh_current_preview()
		print("[Main] Selected: %s (ESC to cancel)" % building_type)

func _refresh_current_preview() -> void:
	if _visualizer == null:
		return
	if _selected_building_type == "":
		_visualizer.clear_preview()
		_refresh_placement_label("", false)
		return
	
	var grid_pos = GridManager.world_to_grid(get_global_mouse_position() - game_world.global_position)
	var placement_info = _get_placement_feedback(_selected_building_type, grid_pos)
	var is_valid = bool(placement_info["valid"])
	_visualizer.draw_placement_preview(grid_pos, is_valid)
	_refresh_placement_label(String(placement_info["message"]), is_valid)

## Update preview position based on mouse
func _update_preview_position(global_pos: Vector2) -> void:
	# Convert world position to grid position
	var grid_pos = GridManager.world_to_grid(global_pos - game_world.global_position)
	
	if grid_pos != _preview_position:
		_preview_position = grid_pos
		var placement_info = _get_placement_feedback(_selected_building_type, grid_pos)
		_visualizer.draw_placement_preview(grid_pos, bool(placement_info["valid"]))
		_refresh_placement_label(String(placement_info["message"]), bool(placement_info["valid"]))

## Try to place a building at the given world position
func _try_place_building(global_pos: Vector2) -> void:
	# Convert to grid position
	var grid_pos = GridManager.world_to_grid(global_pos - game_world.global_position)
	var placement_info = _get_placement_feedback(_selected_building_type, grid_pos)
	if not bool(placement_info["valid"]):
		print("[Main] Cannot place %s: %s" % [_selected_building_type, placement_info["message"]])
		return
	
	# Deduct cost
	var cost = BuildingFactory.get_building_cost(_selected_building_type)
	ResourceManager.remove_resources(cost)
	
	# Create building
	var building = BuildingFactory.create_building(_selected_building_type)
	if not building:
		print("[Main] Failed to create building: %s" % _selected_building_type)
		return
	
	# Add to scene and grid
	building_container.add_child(building)
	GridManager.place_building(grid_pos, building)
	
	# Add visual representation
	_visualizer.add_building_visual(grid_pos, building)
	
	# Connect building to game tick
	GameManager.tick.connect(building._on_tick)
	
	# Track building
	_all_buildings.append(building)
	
	print("[Main] %s built at %s (cost: %s)" % [_selected_building_type, grid_pos, cost])

## Get building at world position (for click detection)
func _get_building_at_position(global_pos: Vector2) -> Node:
	# Skip if click was in UI areas (right panels)
	if global_pos.x > get_viewport_rect().size.x * 0.8:
		return null
	
	# Convert world position to grid position
	var grid_pos = GridManager.world_to_grid(global_pos - game_world.global_position)
	
	# Get building at that grid position
	var building = GridManager.get_building(grid_pos)
	return building

func remove_building_instance(building: Node) -> void:
	if building == null:
		return
	
	if building.has_method("on_removed_from_world"):
		building.on_removed_from_world()
	
	var grid_pos = building.position_on_grid
	GridManager.remove_building(grid_pos)
	if _visualizer != null:
		_visualizer.remove_building_visual(grid_pos)
	
	var index = _all_buildings.find(building)
	if index != -1:
		_all_buildings.remove_at(index)
	
	building.queue_free()

func capture_save_data() -> Dictionary:
	var buildings := []
	for building in _all_buildings:
		if building != null and is_instance_valid(building):
			buildings.append(building.get_save_data())
	
	return {
		"game_manager": GameManager.get_save_state(),
		"resources": ResourceManager.get_save_state(),
		"population": PopulationManager.get_save_state(),
		"tech_tree": TechTreeManager.get_save_state(),
		"grid": GridManager.get_save_state(),
		"buildings": buildings,
	}

func apply_save_data(data: Dictionary) -> void:
	GameManager.begin_restore()
	_selected_building_type = ""
	if _building_menu != null:
		_building_menu.clear_selection()
	if _visualizer != null:
		_visualizer.clear_preview()
	if building_panel != null and building_panel.has_method("_clear_selection"):
		building_panel._clear_selection()
	if event_panel != null and event_panel.has_method("reset_display"):
		event_panel.reset_display()
	GameManager.apply_save_state(data.get("game_manager", {}))
	_clear_world_state()
	GridManager.apply_save_state(data.get("grid", {}))
	ResourceManager.apply_save_state(data.get("resources", {}))
	PopulationManager.apply_save_state(data.get("population", {}))
	TechTreeManager.apply_save_state(data.get("tech_tree", {}))
	PopulationManager.refresh_automation_state()
	_rebuild_tile_visuals()
	_load_buildings(data.get("buildings", []))
	GameManager.end_restore()

func save_game() -> void:
	var ok = SaveLoadManager.save_game(capture_save_data())
	if ok:
		EventSystem.event_notice.emit("Game saved", "good")
	else:
		EventSystem.event_notice.emit("Save failed", "danger")

func load_game() -> void:
	var data = SaveLoadManager.load_game()
	if data.is_empty():
		EventSystem.event_notice.emit("No save found", "warning")
		return
	apply_save_data(data)
	EventSystem.event_notice.emit("Game loaded", "good")

func new_game() -> void:
	GameManager.begin_restore()
	_selected_building_type = ""
	if _building_menu != null:
		_building_menu.clear_selection()
	if _visualizer != null:
		_visualizer.clear_preview()
	if building_panel != null and building_panel.has_method("_clear_selection"):
		building_panel._clear_selection()
	if event_panel != null and event_panel.has_method("reset_display"):
		event_panel.reset_display()
	
	_clear_world_state()
	GridManager.apply_save_state({})
	ResourceManager.apply_save_state({})
	PopulationManager.apply_save_state({})
	TechTreeManager.apply_save_state({})
	PopulationManager.refresh_automation_state()
	_rebuild_tile_visuals()
	GameManager.start_game()
	GameManager.end_restore()
	EventSystem.event_notice.emit("New game started", "good")
	_show_startup_guidance()
	_refresh_placement_label("", false)

func _clear_world_state() -> void:
	for building in _all_buildings:
		if building != null and is_instance_valid(building):
			building.queue_free()
	_all_buildings.clear()
	EventSystem.reset_for_load()
	GridManager.reset_for_load()
	PopulationManager.reset_for_load()
	_visualizer.clear_all()

func _rebuild_tile_visuals() -> void:
	for child in tile_display.get_children():
		child.queue_free()
	_render_grid()

func _load_buildings(saved_buildings: Array) -> void:
	var total_assigned := 0
	for saved_building in saved_buildings:
		var building_type = String(saved_building.get("type", ""))
		var building = BuildingFactory.create_building(building_type)
		if building == null:
			continue
		building_container.add_child(building)
		var grid_pos = Vector2i(int(saved_building.get("grid_x", 0)), int(saved_building.get("grid_y", 0)))
		GridManager.place_building(grid_pos, building)
		building.apply_save_data(saved_building)
		GameManager.tick.connect(building._on_tick)
		_visualizer.add_building_visual(grid_pos, building)
		_all_buildings.append(building)
		total_assigned += int(saved_building.get("assigned_workers", 0))
	
	PopulationManager.apply_worker_totals(total_assigned)

func _refresh_objective_label() -> void:
	if _objective_label == null:
		return
	
	if GameManager.current_state == GameManager.GameState.WON:
		_objective_label.text = "Goal: Victory secured"
		_objective_label.modulate = Color(0.6, 1.0, 0.6)
		return
	
	if GameManager.current_state == GameManager.GameState.GAME_OVER:
		_objective_label.text = "Goal: Rebuild the settlement"
		_objective_label.modulate = Color(1.0, 0.45, 0.45)
		return
	
	if not TechTreeManager.is_tech_researched("Agriculture"):
		_objective_label.text = "Goal: Secure food and housing"
		_objective_label.modulate = Color.WHITE
	elif not TechTreeManager.is_tech_researched("CoalPower"):
		_objective_label.text = "Goal: Expand into research and industry"
		_objective_label.modulate = Color.WHITE
	elif not TechTreeManager.is_tech_researched("CentralEngine"):
		_objective_label.text = "Goal: Build the Central Engine"
		_objective_label.modulate = Color.WHITE
	else:
		_objective_label.text = "Goal: Sustain the Central Engine"
		_objective_label.modulate = Color.WHITE

func _show_startup_guidance() -> void:
	EventSystem.event_notice.emit("Start with Food, Wood, Stone, and Research", "info")
	EventSystem.event_notice.emit("Build Farm, Forest Camp, Quarry, then assign workers", "info")
	EventSystem.event_notice.emit("Research toward Coal Plant, Steam Generator, and the Central Engine", "info")

func _get_placement_feedback(building_type: String, grid_pos: Vector2i) -> Dictionary:
	if building_type == "":
		return {"valid": false, "message": ""}
	if not BuildingFactory.is_building_unlocked(building_type):
		return {"valid": false, "message": "Locked: research required"}
	if grid_pos.x < 0 or grid_pos.x >= GridManager.MAP_WIDTH or grid_pos.y < 0 or grid_pos.y >= GridManager.MAP_HEIGHT:
		return {"valid": false, "message": "Invalid tile: outside the map"}
	if GridManager.is_occupied(grid_pos):
		return {"valid": false, "message": "Blocked: tile already occupied"}
	var cost = BuildingFactory.get_building_cost(building_type)
	if not ResourceManager.has_resources(cost):
		return {"valid": false, "message": "Missing resources for construction"}
	return {"valid": true, "message": "Ready to build at (%d, %d)" % [grid_pos.x, grid_pos.y]}

func _refresh_placement_label(message: String, is_valid: bool) -> void:
	if _placement_label == null:
		return
	_placement_label.text = message
	if message == "":
		_placement_label.modulate = Color.WHITE
	elif is_valid:
		_placement_label.modulate = Color(0.65, 1.0, 0.65)
	else:
		_placement_label.modulate = Color(1.0, 0.75, 0.4)
