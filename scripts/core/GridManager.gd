extends Node
## Manages tile-based grid placement, validation, and building references.

const GRID_SIZE: int = 64  # Pixels per tile
const MAP_WIDTH: int = 20
const MAP_HEIGHT: int = 15

## Tile types and their bonuses
enum TileType { EMPTY, FOREST, STONE, FERTILE, WATER, MOUNTAIN }

var _tile_types: Dictionary = {}  # {Vector2i: TileType}
var _buildings: Dictionary = {}   # {Vector2i: Building}

func _ready() -> void:
	_generate_map()
	print("[GridManager] Ready - Map: %dx%d tiles" % [MAP_WIDTH, MAP_HEIGHT])

## Generate initial map with random tiles
func _generate_map() -> void:
	for x in range(MAP_WIDTH):
		for y in range(MAP_HEIGHT):
			var pos = Vector2i(x, y)
			# Random tile distribution (70% empty, 15% forest, 10% stone, 5% fertile)
			var rand = randf()
			if rand < 0.70:
				_tile_types[pos] = TileType.EMPTY
			elif rand < 0.85:
				_tile_types[pos] = TileType.FOREST
			elif rand < 0.95:
				_tile_types[pos] = TileType.STONE
			else:
				_tile_types[pos] = TileType.FERTILE

## Get tile type at position
func get_tile_type(grid_pos: Vector2i) -> TileType:
	if not _is_valid_position(grid_pos):
		return TileType.EMPTY
	return _tile_types.get(grid_pos, TileType.EMPTY)

## Get bonus multiplier for a tile (affects production)
func get_tile_bonus(grid_pos: Vector2i) -> float:
	match get_tile_type(grid_pos):
		TileType.FOREST:
			return 1.5  # Wood gathering bonus
		TileType.STONE:
			return 1.5  # Stone quarry bonus
		TileType.FERTILE:
			return 1.5  # Farm bonus
		_:
			return 1.0  # No bonus

## Check if position is valid
func _is_valid_position(grid_pos: Vector2i) -> bool:
	return grid_pos.x >= 0 and grid_pos.x < MAP_WIDTH and grid_pos.y >= 0 and grid_pos.y < MAP_HEIGHT

## Check if position is occupied
func is_occupied(grid_pos: Vector2i) -> bool:
	return _buildings.has(grid_pos)

## Check if building can be placed (not occupied, valid position)
func can_place_building(grid_pos: Vector2i) -> bool:
	return _is_valid_position(grid_pos) and not is_occupied(grid_pos)

## Place a building on the grid
func place_building(grid_pos: Vector2i, building: Node2D) -> bool:
	if not can_place_building(grid_pos):
		return false
	
	_buildings[grid_pos] = building
	building.position_on_grid = grid_pos
	building.position = grid_pos * GRID_SIZE
	print("[GridManager] Building placed at %s" % grid_pos)
	return true

## Remove building from grid
func remove_building(grid_pos: Vector2i) -> void:
	if _buildings.has(grid_pos):
		_buildings.erase(grid_pos)

## Get building at position
func get_building(grid_pos: Vector2i) -> Node2D:
	return _buildings.get(grid_pos)

## Get all adjacent tiles (8-way)
func get_adjacent_positions(grid_pos: Vector2i) -> Array:
	var adjacent = []
	for x in range(-1, 2):
		for y in range(-1, 2):
			if x == 0 and y == 0:
				continue
			var adj_pos = grid_pos + Vector2i(x, y)
			if _is_valid_position(adj_pos):
				adjacent.append(adj_pos)
	return adjacent

## Get all buildings adjacent to position
func get_adjacent_buildings(grid_pos: Vector2i) -> Array:
	var adjacent_buildings = []
	for adj_pos in get_adjacent_positions(grid_pos):
		if _buildings.has(adj_pos):
			adjacent_buildings.append(_buildings[adj_pos])
	return adjacent_buildings

## Get all placed buildings
func get_all_buildings() -> Array:
	return _buildings.values()

## Convert grid position to world position
func grid_to_world(grid_pos: Vector2i) -> Vector2:
	return grid_pos * GRID_SIZE

## Convert world position to grid position
func world_to_grid(world_pos: Vector2) -> Vector2i:
	return (world_pos / GRID_SIZE).round()

## Get map dimensions
func get_map_dimensions() -> Vector2i:
	return Vector2i(MAP_WIDTH, MAP_HEIGHT)

func reset_for_load() -> void:
	_buildings.clear()

func get_save_state() -> Dictionary:
	var serialized_tiles := {}
	for pos: Vector2i in _tile_types:
		serialized_tiles["%d,%d" % [pos.x, pos.y]] = int(_tile_types[pos])
	return {
		"tiles": serialized_tiles,
	}

func apply_save_state(state: Dictionary) -> void:
	_tile_types.clear()
	_buildings.clear()
	var saved_tiles: Dictionary = state.get("tiles", {})
	if saved_tiles.is_empty():
		_generate_map()
		return
	for key: String in saved_tiles:
		var parts = key.split(",")
		if parts.size() != 2:
			continue
		var pos = Vector2i(int(parts[0]), int(parts[1]))
		_tile_types[pos] = int(saved_tiles[key])

## Debug: print grid state
func print_grid_state() -> void:
	print("\n=== GRID STATE ===")
	print("Buildings placed: %d" % _buildings.size())
	for pos: Vector2i in _buildings:
		print("  %s: %s" % [pos, _buildings[pos].building_name])
	print("==================\n")
