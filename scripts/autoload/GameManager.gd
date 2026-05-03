extends Node
## Central game controller: manages simulation ticks, game state, and overall flow.

signal tick()  # Emitted every game tick
signal game_paused()
signal game_resumed()
signal game_state_changed(new_state: String)
signal game_over(reason: String)
signal central_engine_progress_changed(current_ticks: int, required_ticks: int, active: bool)
signal game_won(reason: String)

## Game states
enum GameState { MENU, RUNNING, PAUSED, GAME_OVER, WON }

var current_state: GameState = GameState.MENU
var is_running: bool = false
var is_paused: bool = false

## Tick system
var tick_interval: float = 1.0  # seconds between ticks
var _tick_timer: float = 0.0
var tick_count: int = 0

## Game limits (lose conditions)
var max_starvation_ticks: int = 30  # If food = 0 for this many ticks, game over
var _starvation_counter: int = 0

## Central Engine victory tracking
var central_engine_required_ticks: int = 20
var _central_engine_active_this_tick: bool = false
var _central_engine_efficiency_this_tick: float = 0.0
var _central_engine_sustain_ticks: int = 0
var _terminal_reason: String = ""
var _is_restoring_save: bool = false

func _ready() -> void:
	set_process(true)
	print("[GameManager] Ready")

func _process(delta: float) -> void:
	if not is_running or is_paused:
		return
	
	_tick_timer += delta
	
	if _tick_timer >= tick_interval:
		_tick_timer = 0.0
		_on_tick()

## Start a new game
func start_game() -> void:
	print("[GameManager] Starting game...")
	current_state = GameState.RUNNING
	is_running = true
	is_paused = false
	tick_count = 0
	_starvation_counter = 0
	_central_engine_active_this_tick = false
	_central_engine_efficiency_this_tick = 0.0
	_central_engine_sustain_ticks = 0
	_terminal_reason = ""
	game_state_changed.emit("RUNNING")
	print("[GameManager] Game started")

## Pause the game
func pause_game() -> void:
	if is_running and not is_paused:
		is_paused = true
		current_state = GameState.PAUSED
		game_state_changed.emit("PAUSED")
		game_paused.emit()
		print("[GameManager] Game paused")

## Resume the game
func resume_game() -> void:
	if is_paused:
		is_paused = false
		current_state = GameState.RUNNING
		game_state_changed.emit("RUNNING")
		game_resumed.emit()
		print("[GameManager] Game resumed")

## Toggle pause
func toggle_pause() -> void:
	if is_paused:
		resume_game()
	else:
		pause_game()

## End game with reason
func end_game(reason: String) -> void:
	if current_state == GameState.GAME_OVER or current_state == GameState.WON:
		return
	
	is_running = false
	current_state = GameState.GAME_OVER
	_terminal_reason = reason
	game_state_changed.emit("GAME_OVER")
	game_over.emit(reason)
	print("[GameManager] GAME OVER: %s" % reason)

func win_game(reason: String) -> void:
	if current_state == GameState.GAME_OVER or current_state == GameState.WON:
		return
	
	is_running = false
	current_state = GameState.WON
	_terminal_reason = reason
	game_state_changed.emit("WON")
	game_won.emit(reason)
	print("[GameManager] VICTORY: %s" % reason)

## Get elapsed time in seconds
func get_elapsed_time() -> float:
	return tick_count * tick_interval

## Get formatted time (MM:SS)
func get_formatted_time() -> String:
	var total_seconds = int(get_elapsed_time())
	var minutes = total_seconds / 60
	var seconds = total_seconds % 60
	return "%02d:%02d" % [minutes, seconds]

## Main tick function
func _on_tick() -> void:
	tick_count += 1
	_central_engine_active_this_tick = false
	_central_engine_efficiency_this_tick = 0.0
	
	# Emit tick signal for all systems to update
	tick.emit()
	
	# Check starvation lose condition
	_check_starvation()
	_update_central_engine_progress()
	
	if tick_count % 10 == 0:  # Log every 10 ticks
		print("[Tick %d] Time: %s" % [tick_count, get_formatted_time()])

## Check if player has starved
func _check_starvation() -> void:
	var food = ResourceManager.get_resource("Food")
	
	if food == 0:
		_starvation_counter += 1
		if _starvation_counter >= max_starvation_ticks:
			end_game("Population starved (food reached 0 for %d ticks)" % max_starvation_ticks)
	else:
		_starvation_counter = 0  # Reset counter if food is available

func report_central_engine_status(is_active: bool, efficiency: float) -> void:
	_central_engine_active_this_tick = is_active
	_central_engine_efficiency_this_tick = efficiency

func _update_central_engine_progress() -> void:
	if _central_engine_active_this_tick and _central_engine_efficiency_this_tick >= 1.0:
		_central_engine_sustain_ticks += 1
	else:
		_central_engine_sustain_ticks = 0
	
	central_engine_progress_changed.emit(
		_central_engine_sustain_ticks,
		central_engine_required_ticks,
		_central_engine_active_this_tick and _central_engine_efficiency_this_tick >= 1.0
	)
	
	if _central_engine_sustain_ticks >= central_engine_required_ticks:
		win_game("Central Engine sustained at full efficiency for %d ticks" % central_engine_required_ticks)

func get_central_engine_progress() -> Dictionary:
	return {
		"current": _central_engine_sustain_ticks,
		"required": central_engine_required_ticks,
		"active": _central_engine_active_this_tick,
		"efficiency": _central_engine_efficiency_this_tick,
	}

func _get_state_name(state_value: int) -> String:
	match state_value:
		GameState.RUNNING:
			return "RUNNING"
		GameState.PAUSED:
			return "PAUSED"
		GameState.GAME_OVER:
			return "GAME_OVER"
		GameState.WON:
			return "WON"
		_:
			return "MENU"

func _get_state_from_name(state_name: String) -> GameState:
	match state_name:
		"RUNNING":
			return GameState.RUNNING
		"PAUSED":
			return GameState.PAUSED
		"GAME_OVER":
			return GameState.GAME_OVER
		"WON":
			return GameState.WON
		_:
			return GameState.MENU

func _get_terminal_reason_for_state(state_value: GameState) -> String:
	if _terminal_reason != "":
		return _terminal_reason
	match state_value:
		GameState.GAME_OVER:
			return "Settlement failed"
		GameState.WON:
			return "Central Engine achieved full stability"
		_:
			return ""

func get_save_state() -> Dictionary:
	return {
		"current_state": _get_state_name(current_state),
		"terminal_reason": _terminal_reason,
		"tick_count": tick_count,
		"tick_interval": tick_interval,
		"starvation_counter": _starvation_counter,
		"central_engine_required_ticks": central_engine_required_ticks,
		"central_engine_sustain_ticks": _central_engine_sustain_ticks,
	}

func apply_save_state(state: Dictionary) -> void:
	start_game()
	tick_count = int(state.get("tick_count", 0))
	tick_interval = float(state.get("tick_interval", 1.0))
	_starvation_counter = int(state.get("starvation_counter", 0))
	central_engine_required_ticks = int(state.get("central_engine_required_ticks", 20))
	_central_engine_sustain_ticks = int(state.get("central_engine_sustain_ticks", 0))
	_central_engine_active_this_tick = false
	_central_engine_efficiency_this_tick = 0.0
	_terminal_reason = String(state.get("terminal_reason", ""))
	
	var saved_state = _get_state_from_name(String(state.get("current_state", "RUNNING")))
	match saved_state:
		GameState.PAUSED:
			is_running = true
			is_paused = true
			current_state = GameState.PAUSED
			game_state_changed.emit("PAUSED")
			game_paused.emit()
		GameState.GAME_OVER:
			is_running = false
			is_paused = false
			current_state = GameState.GAME_OVER
			game_state_changed.emit("GAME_OVER")
			game_over.emit(_get_terminal_reason_for_state(GameState.GAME_OVER))
		GameState.WON:
			is_running = false
			is_paused = false
			current_state = GameState.WON
			game_state_changed.emit("WON")
			game_won.emit(_get_terminal_reason_for_state(GameState.WON))
		_:
			is_running = true
			is_paused = false
			current_state = GameState.RUNNING
			game_state_changed.emit("RUNNING")

func get_terminal_reason() -> String:
	return _terminal_reason

func begin_restore() -> void:
	_is_restoring_save = true

func end_restore() -> void:
	_is_restoring_save = false

func is_restoring_save() -> bool:
	return _is_restoring_save

## Get current tick count
func get_tick_count() -> int:
	return tick_count

## Setter for tick interval (for testing/difficulty)
func set_tick_interval(interval: float) -> void:
	tick_interval = max(0.1, interval)
