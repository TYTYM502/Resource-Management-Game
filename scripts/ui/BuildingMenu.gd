extends VBoxContainer
## Building menu UI - displays available buildings and their costs.

const BUILDING_GROUPS := [
	{
		"title": "Survival",
		"buildings": ["House", "ForestCamp", "Quarry", "Farm"],
	},
	{
		"title": "Production",
		"buildings": ["Sawmill", "Warehouse", "Library"],
	},
	{
		"title": "Energy",
		"buildings": ["CoalPlant", "SteamGenerator"],
	},
	{
		"title": "Endgame",
		"buildings": ["CentralEngine"],
	},
]

var _building_buttons: Dictionary = {}
var _selected_button: Button = null
var _is_interactable: bool = true

func _ready() -> void:
	pass

## Setup the building menu
func setup(on_button_pressed: Callable) -> void:
	for group in BUILDING_GROUPS:
		_add_group_title(String(group["title"]))
		for building_type: String in group["buildings"]:
			_add_building_button(building_type, on_button_pressed)
	
	ResourceManager.resource_changed.connect(_on_resource_changed)
	TechTreeManager.building_unlocked.connect(_on_building_unlocked)
	_refresh_all_buttons()

func _add_group_title(title: String) -> void:
	var label = Label.new()
	label.text = title
	label.add_theme_color_override("font_color", Color.CYAN)
	label.add_theme_font_size_override("font_size", 14)
	add_child(label)

func _add_building_button(building_type: String, on_button_pressed: Callable) -> void:
	var btn = Button.new()
	btn.custom_minimum_size = Vector2(220, 42)
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	btn.set_meta("building_type", building_type)
	btn.pressed.connect(on_button_pressed.bindv([building_type, btn]))
	add_child(btn)
	_building_buttons[building_type] = btn
	_refresh_button(building_type)

func _format_resource_name(resource_name: String) -> String:
	return resource_name.replace("_", " ")

func _format_cost_string(cost: Dictionary) -> String:
	var parts: Array[String] = []
	for resource_name: String in cost:
		parts.append("%s:%d" % [_format_resource_name(resource_name), int(cost[resource_name])])
	return ", ".join(parts)

func _refresh_button(building_type: String) -> void:
	if not _building_buttons.has(building_type):
		return
	
	var btn: Button = _building_buttons[building_type]
	var cost = BuildingFactory.get_building_cost(building_type)
	var is_unlocked = BuildingFactory.is_building_unlocked(building_type)
	var can_afford = ResourceManager.has_resources(cost)
	var status = "LOCKED"
	if is_unlocked:
		status = "READY" if can_afford else "NEED RESOURCES"
	
	btn.text = "%s\n%s [%s]" % [building_type, _format_cost_string(cost), status]
	btn.disabled = (not is_unlocked) or (not _is_interactable)
	btn.modulate = Color.WHITE if can_afford and is_unlocked else Color(0.8, 0.8, 0.8)

func _refresh_all_buttons() -> void:
	for building_type: String in _building_buttons:
		_refresh_button(building_type)

func set_interactable(enabled: bool) -> void:
	_is_interactable = enabled
	_refresh_all_buttons()

## Highlight selected button
func set_selected(building_type: String) -> void:
	if _selected_button and is_instance_valid(_selected_button):
		_refresh_button(_selected_button.get_meta("building_type"))
	
	if _building_buttons.has(building_type):
		_selected_button = _building_buttons[building_type]
		_selected_button.modulate = Color(1.0, 1.0, 0.6)

## Clear selection
func clear_selection() -> void:
	if _selected_button and is_instance_valid(_selected_button):
		var building_type = String(_selected_button.get_meta("building_type", ""))
		if building_type != "":
			_refresh_button(building_type)
	_selected_button = null

func _on_resource_changed(_resource_name: String, _new_amount: int) -> void:
	_refresh_all_buttons()

## Handle building unlock
func _on_building_unlocked(building_name: String) -> void:
	_refresh_button(building_name)
	print("[BuildingMenu] Building unlocked: %s" % building_name)
