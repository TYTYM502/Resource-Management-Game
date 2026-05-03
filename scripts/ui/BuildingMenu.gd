extends VBoxContainer
## Building menu UI - displays available buildings and their costs.

var _building_buttons: Dictionary = {}
var _selected_button: Button = null

func _ready() -> void:
	pass

## Setup the building menu
func setup(on_button_pressed: Callable) -> void:
	var building_types = BuildingFactory.get_all_buildings()
	
	for building_type: String in building_types:
		var btn = Button.new()
		var cost = BuildingFactory.get_building_cost(building_type)
		var cost_str = ""
		for resource: String in cost:
			cost_str += "%s:%d " % [resource.substr(0, 1), cost[resource]]
		
		var is_unlocked = BuildingFactory.is_building_unlocked(building_type)
		var lock_indicator = " [READY]" if is_unlocked else " [LOCKED]"
		
		btn.text = "%s (%s)%s" % [building_type, cost_str.strip_edges(), lock_indicator]
		btn.custom_minimum_size = Vector2(180, 35)
		btn.disabled = not is_unlocked
		btn.pressed.connect(on_button_pressed.bindv([building_type, btn]))
		add_child(btn)
		_building_buttons[building_type] = btn
	
	TechTreeManager.building_unlocked.connect(_on_building_unlocked)

## Highlight selected button
func set_selected(building_type: String) -> void:
	if _selected_button:
		_selected_button.modulate = Color.WHITE
	
	if _building_buttons.has(building_type):
		_selected_button = _building_buttons[building_type]
		_selected_button.modulate = Color.YELLOW

## Clear selection
func clear_selection() -> void:
	if _selected_button:
		_selected_button.modulate = Color.WHITE
		_selected_button = null

## Handle building unlock
func _on_building_unlocked(building_name: String) -> void:
	if _building_buttons.has(building_name):
		var btn = _building_buttons[building_name]
		btn.disabled = false
		btn.text = btn.text.replace(" [LOCKED]", " [READY]")
		print("[BuildingMenu] Building unlocked: %s" % building_name)
