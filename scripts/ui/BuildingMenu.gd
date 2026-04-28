extends VBoxContainer
## Building menu UI - displays available buildings and their costs

var _building_buttons: Dictionary = {}
var _selected_button: Button = null

func _ready() -> void:
	pass

## Setup the building menu
func setup(on_button_pressed: Callable) -> void:
	var building_types = BuildingFactory.get_all_buildings()
	
	for building_type: String in building_types:
		# Create button with building name and cost info
		var btn = Button.new()
		var cost = BuildingFactory.get_building_cost(building_type)
		var cost_str = ""
		for resource: String in cost:
			cost_str += "%s:%d " % [resource.substr(0, 1), cost[resource]]
		
		btn.text = "%s (%s)" % [building_type, cost_str.strip_edges()]
		btn.custom_minimum_size = Vector2(180, 35)
		btn.pressed.connect(on_button_pressed.bindv([building_type, btn]))
		add_child(btn)
		_building_buttons[building_type] = btn

## Highlight selected button
func set_selected(building_type: String) -> void:
	# Deselect previous
	if _selected_button:
		_selected_button.modulate = Color.WHITE
	
	# Select new
	if _building_buttons.has(building_type):
		_selected_button = _building_buttons[building_type]
		_selected_button.modulate = Color.YELLOW

## Clear selection
func clear_selection() -> void:
	if _selected_button:
		_selected_button.modulate = Color.WHITE
		_selected_button = null
