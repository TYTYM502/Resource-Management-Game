extends HBoxContainer
## Resource display label with storage capacity indicator

@export var resource_name: String = "Wood"
var _resource_label: Label

signal resource_clicked(resource_name: String)

func _ready() -> void:
	_resource_label = Label.new()
	_resource_label.custom_minimum_size = Vector2(120, 0)
	add_child(_resource_label)
	
	# Update on resource changes
	ResourceManager.resource_changed.connect(_on_resource_changed)
	ResourceManager.resource_capacity_changed.connect(_on_resource_capacity_changed)
	
	# Initial update
	_update_display()

func _on_resource_changed(changed_resource: String, new_amount: int) -> void:
	if changed_resource == resource_name:
		_update_display()

func _on_resource_capacity_changed(changed_resource: String, new_max: int) -> void:
	if changed_resource == resource_name:
		_update_display()

func _update_display() -> void:
	var amount = ResourceManager.get_resource(resource_name)
	var max_amount = ResourceManager.get_resource_max(resource_name)
	var percent = (float(amount) / float(max_amount) * 100.0) if max_amount > 0 else 0.0
	
	# Color indicator based on fullness
	var color = Color.WHITE
	if percent >= 90:
		color = Color.RED  # Almost full
	elif percent >= 70:
		color = Color.YELLOW  # Getting full
	elif percent < 10:
		color = Color.ORANGE  # Low
	
	_resource_label.modulate = color
	_resource_label.text = "%s: %d/%d" % [resource_name, amount, max_amount]
