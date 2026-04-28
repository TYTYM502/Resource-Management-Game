extends Node
## Central game controller: manages simulation ticks, game state, and overall flow.

signal tick()  # Emitted every game tick
signal game_paused()
signal game_resumed()
signal game_state_changed(new_state: String)

## Game states
enum GameState { MENU, RUNNING, PAUSED, GAME_OVER }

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
	game_state_changed.emit("RUNNING")
	print("[GameManager] Game started")

## Pause the game
func pause_game() -> void:
	if is_running and not is_paused:
		is_paused = true
		current_state = GameState.PAUSED
		game_paused.emit()
		print("[GameManager] Game paused")

## Resume the game
func resume_game() -> void:
	if is_paused:
		is_paused = false
		current_state = GameState.RUNNING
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
	if current_state == GameState.GAME_OVER:
		return
	
	is_running = false
	current_state = GameState.GAME_OVER
	game_state_changed.emit("GAME_OVER")
	print("[GameManager] GAME OVER: %s" % reason)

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
	
	# Emit tick signal for all systems to update
	tick.emit()
	
	# Check starvation lose condition
	_check_starvation()
	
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

## Get current tick count
func get_tick_count() -> int:
	return tick_count

## Setter for tick interval (for testing/difficulty)
func set_tick_interval(interval: float) -> void:
	tick_interval = max(0.1, interval)
