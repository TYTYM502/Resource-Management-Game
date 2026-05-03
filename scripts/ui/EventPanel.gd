extends PanelContainer
## Event notification panel - displays active events and alerts.

var _event_labels: Dictionary = {}
var _alert_labels: Dictionary = {}
var _vbox: VBoxContainer
var _active_events_box: VBoxContainer
var _alerts_box: VBoxContainer

func _ready() -> void:
	var panel_style = StyleBoxFlat.new()
	panel_style.bg_color = Color.DARK_RED
	panel_style.border_color = Color.RED
	panel_style.set_border_enabled_all(true)
	add_theme_stylebox_override("panel", panel_style)
	
	_vbox = VBoxContainer.new()
	add_child(_vbox)
	
	var title = Label.new()
	title.text = "EVENTS"
	title.add_theme_font_size_override("font_size", 14)
	_vbox.add_child(title)
	
	var active_title = Label.new()
	active_title.text = "Active"
	_vbox.add_child(active_title)
	
	var active_scroll = ScrollContainer.new()
	active_scroll.custom_minimum_size = Vector2(200, 110)
	_vbox.add_child(active_scroll)
	
	_active_events_box = VBoxContainer.new()
	active_scroll.add_child(_active_events_box)
	
	var alerts_title = Label.new()
	alerts_title.text = "Alerts"
	_vbox.add_child(alerts_title)
	
	var alerts_scroll = ScrollContainer.new()
	alerts_scroll.custom_minimum_size = Vector2(200, 90)
	_vbox.add_child(alerts_scroll)
	
	_alerts_box = VBoxContainer.new()
	alerts_scroll.add_child(_alerts_box)
	
	EventSystem.event_triggered.connect(_on_event_triggered)
	EventSystem.event_resolved.connect(_on_event_resolved)
	EventSystem.event_notice.connect(_on_event_notice)
	ResourceManager.resource_low.connect(_on_resource_low)
	ResourceManager.storage_full.connect(_on_storage_full)
	GameManager.game_over.connect(_on_game_over)
	GameManager.game_won.connect(_on_game_won)
	GameManager.tick.connect(_on_game_tick)
	
	print("[EventPanel] Ready")

func _on_game_tick() -> void:
	_refresh_active_event_labels()

func _on_event_triggered(event_name: String, event_data: Dictionary) -> void:
	var label = Label.new()
	label.autowrap_mode = TextServer.AUTOWRAP_WORD
	label.custom_minimum_size = Vector2(190, 0)
	label.add_theme_color_override("font_color", Color.YELLOW)
	_active_events_box.add_child(label)
	_event_labels[event_name] = label
	_refresh_event_label(event_name)

func _on_event_resolved(event_name: String) -> void:
	if _event_labels.has(event_name):
		var label = _event_labels[event_name]
		label.queue_free()
		_event_labels.erase(event_name)
	_set_alert_label("resolved_%s" % event_name, "Resolved: %s" % event_name, Color.LIGHT_GREEN)

func _on_event_notice(message: String, severity: String) -> void:
	var color = Color.WHITE
	match severity:
		"warning":
			color = Color.ORANGE
		"danger":
			color = Color.RED
		"good":
			color = Color.LIGHT_GREEN
		_:
			color = Color.WHITE
	_set_alert_label("notice_%s" % message, message, color)

func _on_resource_low(resource_name: String, amount: int, max_amount: int) -> void:
	_set_alert_label("low_%s" % resource_name, "LOW %s: %d/%d" % [resource_name, amount, max_amount], Color.ORANGE)

func _on_storage_full(resource_name: String) -> void:
	_set_alert_label("full_%s" % resource_name, "STORAGE FULL: %s" % resource_name, Color.GOLD)

func _on_game_over(reason: String) -> void:
	_set_alert_label("game_over", "DEFEAT: %s" % reason, Color.RED)

func _on_game_won(reason: String) -> void:
	_set_alert_label("game_won", "VICTORY: %s" % reason, Color.LIGHT_GREEN)

func _refresh_active_event_labels() -> void:
	for event_name: String in _event_labels:
		_refresh_event_label(event_name)

func _refresh_event_label(event_name: String) -> void:
	if not _event_labels.has(event_name):
		return
	
	var label: Label = _event_labels[event_name]
	label.text = "! " + EventSystem.get_event_summary(event_name)

func _set_alert_label(key: String, text: String, color: Color) -> void:
	if _alert_labels.has(key):
		var existing: Label = _alert_labels[key]
		existing.text = text
		existing.add_theme_color_override("font_color", color)
		return
	
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD
	label.custom_minimum_size = Vector2(190, 0)
	label.add_theme_color_override("font_color", color)
	_alerts_box.add_child(label)
	_alert_labels[key] = label

func reset_display() -> void:
	for event_name: String in _event_labels:
		var event_label: Label = _event_labels[event_name]
		if is_instance_valid(event_label):
			event_label.queue_free()
	_event_labels.clear()
	
	for alert_key: String in _alert_labels:
		var alert_label: Label = _alert_labels[alert_key]
		if is_instance_valid(alert_label):
			alert_label.queue_free()
	_alert_labels.clear()
