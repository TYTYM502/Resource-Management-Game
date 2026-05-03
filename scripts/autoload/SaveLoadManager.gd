extends Node
## Handles JSON save and load for the current game state.

const SAVE_PATH := "user://savegame.json"
const SAVE_VERSION := 1

func save_game(game_state: Dictionary) -> bool:
	var payload = {
		"save_version": SAVE_VERSION,
		"game_state": game_state,
	}
	
	var file = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_error("[SaveLoadManager] Failed to open save file for writing")
		return false
	
	file.store_string(JSON.stringify(payload, "\t"))
	return true

func load_game() -> Dictionary:
	if not FileAccess.file_exists(SAVE_PATH):
		return {}
	
	var file = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		push_error("[SaveLoadManager] Failed to open save file for reading")
		return {}
	
	var parsed = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("[SaveLoadManager] Save file is not valid JSON data")
		return {}
	
	return parsed.get("game_state", {})
