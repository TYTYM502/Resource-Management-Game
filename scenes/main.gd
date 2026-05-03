extends Node2D
## Main game scene controller. Initializes systems and manages UI.

@onready var top_bar = $GameContainer/TopBar
@onready var game_world = $GameContainer/GameWorld
@onready var tile_display = $GameContainer/GameWorld/TileDisplay
@onready var building_container = $GameContainer/GameWorld/BuildingContainer
@onready var debug_panel = $GameContainer/DebugPanel
@onready var building_panel = $GameContainer/BuildingPanel

@onready var time_label = $GameContainer/TopBar/MarginContainer/HBoxContainer/TimeLabel
@onready var population_label = $GameContainer/TopBar/MarginContainer/HBoxContainer/PopulationLabel
@onready var resources_container = $GameContainer/TopBar/MarginContainer/HBoxContainer/ResourcesContainer
@onready var pause_button = $GameContainer/TopBar/MarginContainer/HBoxContainer/PauseButton
@onready var debug_button = $GameContainer/TopBar/MarginContainer/HBoxContainer/DebugButton

var _show_debug: bool = false

## Building placement
var _selected_building_type: String = ""
var _preview_position: Vector2i = Vector2i.ZERO
var _all_buildings: Array = []  # Tracks constructed buildings

## Visual system
var _visualizer: BuildingVisualizer
var _building_menu: VBoxContainer

func _ready() -> void:
	print("\n=== GAME START ===\n")
	
	# Initialize systems
	await get_tree().process_frame  # Ensure autoloads are ready
	
	# Start game
	GameManager.start_game()
	
	# Set up signals
	GameManager.tick.connect(_on_game_tick)
	PopulationManager.population_changed.connect(_on_population_changed)
	
	# UI connections
	pause_button.pressed.connect(_on_pause_pressed)
	debug_button.pressed.connect(_on_debug_pressed)
	
	# Initial UI setup
	_create_resource_labels()
	_render_grid()
	_create_build_buttons()
	
	# Initialize visualizer
	_visualizer = BuildingVisualizer.new()
	
	# Initialize building panel
	building_panel.on_building_clicked = func(b): pass  # Placeholder for now
	add_child(_visualizer)
	_visualizer.initialize(tile_display, building_container, game_world)
	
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
			KEY_ESCAPE:
				_selected_building_type = ""
				_building_menu.clear_selection()
				_visualizer.clear_preview()
				get_tree().root.set_input_as_handled()
	
	# Handle building placement clicks
	if event is InputEventMouseButton and event.pressed:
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
	var display_resources = ["Food", "Wood", "Stone", "Water", "Planks", "Research_Points"]
	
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

## Update when population changes
func _on_population_changed(total: int, assigned: int, idle: int) -> void:
	population_label.text = "Pop: %d (%d idle / %d assigned)" % [total, idle, assigned]

## Pause button pressed
func _on_pause_pressed() -> void:
	if GameManager.is_paused:
		pause_button.text = "Pause (Space)"
	else:
		pause_button.text = "Resume (Space)"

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
	var sample_resources = ["Food", "Wood", "Stone", "Water", "Planks"]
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
	var menu = BuildingMenu.new()
	_building_menu.set_script(load("res://scripts/ui/BuildingMenu.gd"))
	_building_menu.setup(_on_build_button_pressed)

## Handle build button press
func _on_build_button_pressed(building_type: String, button: Button = null) -> void:
	if _selected_building_type == building_type:
		_selected_building_type = ""
		_building_menu.clear_selection()
		print("[Main] Building selection cleared")
	else:
		_selected_building_type = building_type
		_building_menu.set_selected(building_type)
		print("[Main] Selected: %s (ESC to cancel)" % building_type)

## Update preview position based on mouse
func _update_preview_position(global_pos: Vector2) -> void:
	# Convert world position to grid position
	var grid_pos = GridManager.world_to_grid(global_pos - game_world.global_position)
	
	if grid_pos != _preview_position:
		_preview_position = grid_pos
		
		# Check if placement is valid
		var is_valid = GridManager.can_place_building(grid_pos)
		
		# Check resources too
		var cost = BuildingFactory.get_building_cost(_selected_building_type)
		if is_valid and not ResourceManager.has_resources(cost):
			is_valid = false
		
		# Draw preview
		_visualizer.draw_placement_preview(grid_pos, is_valid)

## Try to place a building at the given world position
func _try_place_building(global_pos: Vector2) -> void:
	# Convert to grid position
	var grid_pos = GridManager.world_to_grid(global_pos - game_world.global_position)
	
	# Check if building is unlocked
	if not BuildingFactory.is_building_unlocked(_selected_building_type):
		print("[Main] %s is locked (requires tech research)" % _selected_building_type)
		return
	
	# Validate position
	if not GridManager.can_place_building(grid_pos):
		print("[Main] Cannot place building at %s (occupied or invalid)" % grid_pos)
		return
	
	# Check resources
	var cost = BuildingFactory.get_building_cost(_selected_building_type)
	if not ResourceManager.has_resources(cost):
		print("[Main] Not enough resources for %s. Need: %s" % [_selected_building_type, cost])
		return
	
	# Deduct cost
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
