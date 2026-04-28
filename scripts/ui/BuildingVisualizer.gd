extends Node2D
## Handles visual rendering of buildings and placement previews on the grid.

class_name BuildingVisualizer

## References
var tile_display: Node2D
var building_container: Node2D
var game_world: Control

## Visual properties
var tile_size: int = GridManager.GRID_SIZE
var preview_size: Vector2 = Vector2(tile_size - 4, tile_size - 4)
var preview_margin: float = 2.0

## Building visuals (grid_pos -> CanvasItem)
var _building_visuals: Dictionary = {}

func _ready() -> void:
	print("[BuildingVisualizer] Ready")

## Initialize visualizer with scene references
func initialize(p_tile_display: Node2D, p_building_container: Node2D, p_game_world: Control) -> void:
	tile_display = p_tile_display
	building_container = p_building_container
	game_world = p_game_world

## Draw placement preview at grid position
func draw_placement_preview(grid_pos: Vector2i, is_valid: bool) -> void:
	# Clear old preview
	clear_preview()
	
	# Create preview visual
	var world_pos = grid_pos * tile_size
	var preview_rect = ColorRect.new()
	preview_rect.color = Color.GREEN if is_valid else Color.RED
	preview_rect.color.a = 0.3  # Transparent
	preview_rect.position = world_pos + Vector2(preview_margin, preview_margin)
	preview_rect.size = preview_size
	preview_rect.set_meta("is_preview", true)
	
	tile_display.add_child(preview_rect)

## Clear placement preview
func clear_preview() -> void:
	for child in tile_display.get_children():
		if child.has_meta("is_preview"):
			child.queue_free()

## Draw a building on the grid
func add_building_visual(grid_pos: Vector2i, building: Node2D) -> void:
	var world_pos = grid_pos * tile_size
	
	# Create building visual container
	var visual = Node2D.new()
	visual.position = world_pos
	visual.set_meta("grid_pos", grid_pos)
	visual.set_meta("building", building)
	
	# Background rect
	var rect = ColorRect.new()
	rect.size = Vector2(tile_size - 4, tile_size - 4)
	rect.position = Vector2(2, 2)
	rect.color = _get_building_color(building.building_type)
	visual.add_child(rect)
	
	# Label
	var label = Label.new()
	label.text = building.building_name.substr(0, 3).to_upper()
	label.position = Vector2(4, 4)
	label.custom_minimum_size = Vector2(tile_size - 8, tile_size - 8)
	label.add_theme_font_size_override("font_size", 10)
	visual.add_child(label)
	
	# Border showing construction progress
	var border = Line2D.new()
	border.position = Vector2(2, 2)
	border.points = [
		Vector2.ZERO, 
		Vector2(tile_size - 4, 0), 
		Vector2(tile_size - 4, tile_size - 4), 
		Vector2(0, tile_size - 4), 
		Vector2.ZERO
	]
	border.width = 2.0
	border.default_color = Color.YELLOW if not building.is_constructed else Color.WHITE
	visual.add_child(border)
	
	tile_display.add_child(visual)
	_building_visuals[grid_pos] = visual

## Update building visual (for construction progress, etc.)
func update_building_visual(grid_pos: Vector2i, building: Node2D) -> void:
	if not _building_visuals.has(grid_pos):
		add_building_visual(grid_pos, building)
		return
	
	var visual = _building_visuals[grid_pos]
	
	# Update border color based on construction status
	var border = visual.get_child(2)
	border.default_color = Color.YELLOW if not building.is_constructed else Color.WHITE

## Remove building visual
func remove_building_visual(grid_pos: Vector2i) -> void:
	if _building_visuals.has(grid_pos):
		_building_visuals[grid_pos].queue_free()
		_building_visuals.erase(grid_pos)

## Get color based on building type
func _get_building_color(building_type: String) -> Color:
	match building_type:
		"gatherer":
			return Color.FOREST_GREEN
		"processor":
			return Color.DARK_ORANGE
		"housing":
			return Color.LIGHT_SLATE_GRAY
		"storage":
			return Color.SLATE_GRAY
		"energy":
			return Color.YELLOW
		_:
			return Color.GRAY

## Clear all visuals (for reset/new game)
func clear_all() -> void:
	_clear_preview()
	for visual in _building_visuals.values():
		visual.queue_free()
	_building_visuals.clear()
