extends PanelContainer
## Building management panel - displays selected building stats and allows worker assignment

var _selected_building: Node = null
var _vbox: VBoxContainer
var _title_label: Label
var _building_type_label: Label
var _position_label: Label
var _worker_label: Label
var _efficiency_label: Label
var _automation_label: Label
var _automation_mode_label: Label
var _stats_label: Label
var _add_worker_btn: Button
var _remove_worker_btn: Button
var _automation_down_btn: Button
var _automation_up_btn: Button
var _automation_mode_btn: Button
var _demolish_btn: Button

func _ready() -> void:
	# Set up panel styling
	var panel_style = StyleBoxFlat.new()
	panel_style.bg_color = Color(0.1, 0.1, 0.2)
	panel_style.border_color = Color.CYAN
	panel_style.set_border_enabled_all(true)
	add_theme_stylebox_override("panel", panel_style)
	
	# Main container
	_vbox = VBoxContainer.new()
	add_child(_vbox)
	
	# Title (hidden until building selected)
	_title_label = Label.new()
	_title_label.text = "SELECT A BUILDING"
	_title_label.add_theme_font_size_override("font_size", 14)
	_title_label.add_theme_color_override("font_color", Color.CYAN)
	_vbox.add_child(_title_label)
	
	# Building type
	_building_type_label = Label.new()
	_building_type_label.text = ""
	_vbox.add_child(_building_type_label)
	
	# Position
	_position_label = Label.new()
	_position_label.text = ""
	_vbox.add_child(_position_label)
	
	# Separator
	var sep1 = HSeparator.new()
	_vbox.add_child(sep1)
	
	# Worker section
	_worker_label = Label.new()
	_worker_label.text = ""
	_vbox.add_child(_worker_label)
	
	# Worker buttons
	var worker_hbox = HBoxContainer.new()
	_vbox.add_child(worker_hbox)
	
	_remove_worker_btn = Button.new()
	_remove_worker_btn.text = "- Worker"
	_remove_worker_btn.pressed.connect(_on_remove_worker)
	worker_hbox.add_child(_remove_worker_btn)
	
	_add_worker_btn = Button.new()
	_add_worker_btn.text = "+ Worker"
	_add_worker_btn.pressed.connect(_on_add_worker)
	worker_hbox.add_child(_add_worker_btn)
	
	# Separator
	var sep2 = HSeparator.new()
	_vbox.add_child(sep2)

	# Automation priority
	_automation_label = Label.new()
	_automation_label.text = ""
	_vbox.add_child(_automation_label)

	var automation_hbox = HBoxContainer.new()
	_vbox.add_child(automation_hbox)

	_automation_down_btn = Button.new()
	_automation_down_btn.text = "- Priority"
	_automation_down_btn.pressed.connect(_on_lower_priority)
	automation_hbox.add_child(_automation_down_btn)

	_automation_up_btn = Button.new()
	_automation_up_btn.text = "+ Priority"
	_automation_up_btn.pressed.connect(_on_raise_priority)
	automation_hbox.add_child(_automation_up_btn)

	_automation_mode_label = Label.new()
	_automation_mode_label.text = ""
	_vbox.add_child(_automation_mode_label)

	_automation_mode_btn = Button.new()
	_automation_mode_btn.text = "Toggle Mode"
	_automation_mode_btn.pressed.connect(_on_toggle_automation_mode)
	_vbox.add_child(_automation_mode_btn)
	
	# Efficiency
	_efficiency_label = Label.new()
	_efficiency_label.text = ""
	_vbox.add_child(_efficiency_label)
	
	# Stats (production/consumption)
	_stats_label = Label.new()
	_stats_label.text = ""
	_stats_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	_vbox.add_child(_stats_label)
	
	# Separator
	var sep3 = HSeparator.new()
	_vbox.add_child(sep3)
	
	# Demolish button
	_demolish_btn = Button.new()
	_demolish_btn.text = "DEMOLISH"
	_demolish_btn.modulate = Color.RED
	_demolish_btn.pressed.connect(_on_demolish)
	_vbox.add_child(_demolish_btn)
	
	# Scroll container for overflow
	var scroll = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(150, 200)
	
	# Initially empty state
	_clear_selection()
	GameManager.tick.connect(_on_game_tick)
	
	print("[BuildingPanel] Ready")

func _on_game_tick() -> void:
	if _selected_building != null and is_instance_valid(_selected_building):
		_update_display()
	elif _selected_building != null:
		_clear_selection()

## Set the selected building
func set_selected_building(building: Node) -> void:
	_selected_building = building
	_update_display()

## Clear selection
func _clear_selection() -> void:
	_selected_building = null
	_title_label.text = "SELECT A BUILDING"
	_building_type_label.text = ""
	_position_label.text = ""
	_worker_label.text = ""
	_efficiency_label.text = ""
	_automation_label.text = ""
	_automation_mode_label.text = ""
	_stats_label.text = ""
	_add_worker_btn.disabled = true
	_remove_worker_btn.disabled = true
	_automation_down_btn.disabled = true
	_automation_up_btn.disabled = true
	_automation_mode_btn.disabled = true
	_demolish_btn.disabled = true

## Update display with current building info
func _update_display() -> void:
	if _selected_building == null or not is_instance_valid(_selected_building):
		_clear_selection()
		return
	
	# Building name and type
	_title_label.text = _selected_building.building_name
	_building_type_label.text = "Type: %s" % _selected_building.building_type
	
	# Position
	var pos = _selected_building.position_on_grid
	_position_label.text = "Position: (%d, %d)" % [pos.x, pos.y]
	
	# Worker info
	var assigned = _selected_building.assigned_workers
	var max_w = _selected_building.max_workers
	_worker_label.text = "Workers: %d / %d" % [assigned, max_w]
	
	# Efficiency
	var eff = _selected_building.get_efficiency()
	_efficiency_label.text = "Efficiency: %.1f%%" % (eff * 100.0)
	
	var automation_text = "Automation: "
	if PopulationManager.is_automation_enabled() and max_w > 0:
		automation_text += "Priority %d" % _selected_building.get_automation_priority()
	else:
		automation_text += "Offline"
	_automation_label.text = automation_text
	_automation_mode_label.text = "Automation Mode: %s" % _selected_building.get_automation_mode()
	
	# Stats (production/consumption/storage)
	var stats_text = ""
	
	# Production (if gatherer/processor)
	if _selected_building.has_method("get_production_rate"):
		var prod = _selected_building.get_production_rate()
		stats_text += "Production: %d/tick\n" % prod
	
	# Consumption (if processor)
	if _selected_building.has_meta("consumes"):
		var consumes = _selected_building.get_meta("consumes")
		for res_name in consumes:
			stats_text += "Consumes: %s\n" % res_name
	
	# Construction status
	if _selected_building.has_method("get_construction_progress"):
		var progress = _selected_building.get_construction_progress()
		if progress < 1.0:
			stats_text += "Building: %.0f%%\n" % (progress * 100.0)
	
	if _selected_building.energy_required > 0:
		stats_text += "Power Use: %d/tick\n" % _selected_building.energy_required
	
	if _selected_building.has_method("get_detail_lines"):
		var detail_lines: Array = _selected_building.get_detail_lines()
		for line in detail_lines:
			stats_text += "%s\n" % line
	
	if _selected_building.building_name == "Central Engine":
		var engine_progress = GameManager.get_central_engine_progress()
		stats_text += "Victory Progress: %d/%d\n" % [engine_progress["current"], engine_progress["required"]]
	
	_stats_label.text = stats_text
	
	# Enable buttons
	var run_is_active = GameManager.current_state == GameManager.GameState.RUNNING or GameManager.current_state == GameManager.GameState.PAUSED
	_add_worker_btn.disabled = (assigned >= max_w) or (not run_is_active)
	_remove_worker_btn.disabled = (assigned <= 0) or (not run_is_active)
	var can_adjust_automation = run_is_active and PopulationManager.is_automation_enabled() and max_w > 0
	_automation_down_btn.disabled = (not can_adjust_automation) or (_selected_building.get_automation_priority() <= -3)
	_automation_up_btn.disabled = (not can_adjust_automation) or (_selected_building.get_automation_priority() >= 3)
	_automation_mode_btn.disabled = not can_adjust_automation
	_demolish_btn.disabled = not run_is_active

## Add worker button pressed
func _on_add_worker() -> void:
	if _selected_building == null:
		return
	
	if PopulationManager.assign_workers_to_building(_selected_building, 1) > 0:
		_update_display()

## Remove worker button pressed
func _on_remove_worker() -> void:
	if _selected_building == null:
		return
	
	if PopulationManager.unassign_workers_from_building(_selected_building, 1) > 0:
		_update_display()

func _on_lower_priority() -> void:
	if _selected_building == null:
		return
	_selected_building.change_automation_priority(-1)
	_update_display()

func _on_raise_priority() -> void:
	if _selected_building == null:
		return
	_selected_building.change_automation_priority(1)
	_update_display()

func _on_toggle_automation_mode() -> void:
	if _selected_building == null:
		return
	_selected_building.cycle_automation_mode()
	_update_display()

## Demolish building
func _on_demolish() -> void:
	if _selected_building == null:
		return
	
	PopulationManager.release_all_workers_from_building(_selected_building)
	var main = get_tree().root.get_child(0)
	if main.has_method("remove_building_instance"):
		main.remove_building_instance(_selected_building)
	else:
		_selected_building.queue_free()
	_clear_selection()

## Called by main.gd when click lands on a building
func on_building_clicked(building: Node) -> void:
	set_selected_building(building)
