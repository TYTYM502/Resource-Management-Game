extends PanelContainer
## Tech tree research panel - shows available techs and allows research.

var _research_buttons: Dictionary = {}
var _tech_info_label: Label
var _main_vbox: VBoxContainer
var _current_research_label: Label
var _tech_list_container: VBoxContainer

func _ready() -> void:
	var panel_style = StyleBoxFlat.new()
	panel_style.bg_color = Color.DARK_BLUE
	panel_style.border_color = Color.CYAN
	panel_style.set_border_enabled_all(true)
	add_theme_stylebox_override("panel", panel_style)
	
	_main_vbox = VBoxContainer.new()
	add_child(_main_vbox)
	
	var title = Label.new()
	title.text = "RESEARCH"
	title.add_theme_font_size_override("font_size", 16)
	_main_vbox.add_child(title)
	
	_current_research_label = Label.new()
	_current_research_label.text = "Current: None"
	_current_research_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	_main_vbox.add_child(_current_research_label)
	
	_tech_info_label = Label.new()
	_tech_info_label.text = "Select a technology"
	_tech_info_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	_tech_info_label.custom_minimum_size = Vector2(250, 80)
	_main_vbox.add_child(_tech_info_label)
	
	var sep = HSeparator.new()
	_main_vbox.add_child(sep)
	
	var scroll_container = ScrollContainer.new()
	scroll_container.custom_minimum_size = Vector2(250, 150)
	_main_vbox.add_child(scroll_container)
	
	_tech_list_container = VBoxContainer.new()
	scroll_container.add_child(_tech_list_container)
	
	TechTreeManager.research_started.connect(_on_research_started)
	TechTreeManager.research_progressed.connect(_on_research_progressed)
	TechTreeManager.research_queue_changed.connect(_on_research_queue_changed)
	TechTreeManager.tech_researched.connect(_on_tech_researched)
	TechTreeManager.available_techs_changed.connect(_on_available_techs_changed)
	ResourceManager.resource_changed.connect(_on_resource_changed)
	
	_rebuild_buttons()
	_update_display()
	print("[TechPanel] Ready - %d techs available" % TechTreeManager.get_available_techs().size())

func _on_tech_button_pressed(tech_name: String) -> void:
	if TechTreeManager.research_tech(tech_name):
		show_tech_info(tech_name)
		_update_display()
		return
	
	var reason = "Insufficient resources, unmet prerequisites, or research already in progress"
	print("[TechPanel] Cannot research %s: %s" % [tech_name, reason])
	_tech_info_label.text = "Cannot research: %s\n\n%s" % [tech_name, reason]

func _on_research_started(tech_name: String) -> void:
	_update_display()

func _on_research_progressed(tech_name: String, progress: int, total: int) -> void:
	var percent = 0.0 if total <= 0 else (float(progress) / float(total)) * 100.0
	_current_research_label.text = "Current: %s (%d/%d, %.0f%%)" % [tech_name, progress, total, percent]
	_update_display()

func _on_research_queue_changed(current_tech: String) -> void:
	if current_tech == "":
		_current_research_label.text = "Current: None"
	else:
		_current_research_label.text = "Current: %s" % current_tech
	_update_display()

func _on_tech_researched(tech_name: String) -> void:
	_tech_info_label.text = "Researched: %s" % tech_name
	_rebuild_buttons()
	_update_display()

func _on_available_techs_changed() -> void:
	_rebuild_buttons()
	_update_display()

func _on_resource_changed(resource_name: String, new_amount: int) -> void:
	_update_display()

func _update_display() -> void:
	var available_techs = TechTreeManager.get_available_techs()
	var current_research = TechTreeManager.get_current_research()
	
	for tech_name: String in _research_buttons:
		var btn: Button = _research_buttons[tech_name]
		
		if tech_name == current_research:
			var progress = TechTreeManager.get_current_research_progress()
			var total = TechTreeManager.get_research_total_time(tech_name)
			btn.text = _format_button_text(tech_name, "%d/%d" % [progress, total])
			btn.disabled = true
		elif TechTreeManager.is_tech_researched(tech_name):
			btn.text = _format_button_text(tech_name, "DONE")
			btn.disabled = true
		else:
			var status = "READY" if tech_name in available_techs else "LOCKED"
			btn.text = _format_button_text(tech_name, status)
			btn.disabled = not TechTreeManager.can_research_tech(tech_name)

func _rebuild_buttons() -> void:
	for child in _tech_list_container.get_children():
		child.queue_free()
	
	_research_buttons.clear()
	
	for tech_name: String in TechTreeManager.get_available_techs():
		var btn = Button.new()
		btn.custom_minimum_size = Vector2(230, 30)
		btn.pressed.connect(_on_tech_button_pressed.bind(tech_name))
		btn.mouse_entered.connect(show_tech_info.bind(tech_name))
		_tech_list_container.add_child(btn)
		_research_buttons[tech_name] = btn

func _format_button_text(tech_name: String, status: String) -> String:
	var tech_info = TechTreeManager.get_tech_info(tech_name)
	var cost_str = ""
	for resource: String in tech_info["cost"]:
		if tech_info["cost"][resource] > 0:
			cost_str += "%s:%d " % [resource.substr(0, 1), tech_info["cost"][resource]]
	
	return "%s (%s) - %ds [%s]" % [
		tech_name,
		cost_str.strip_edges(),
		tech_info["research_time"],
		status
	]

func show_tech_info(tech_name: String) -> void:
	var tech_info = TechTreeManager.get_tech_info(tech_name)
	var prereqs_str = "Prerequisites: "
	
	if tech_info["prerequisites"].size() == 0:
		prereqs_str += "None"
	else:
		prereqs_str += ", ".join(tech_info["prerequisites"])
	
	var unlocks_str = ""
	if tech_info["unlocks_buildings"].size() > 0:
		unlocks_str = "\nUnlocks: " + ", ".join(tech_info["unlocks_buildings"])
	
	var costs = []
	for resource: String in tech_info["cost"]:
		if tech_info["cost"][resource] > 0:
			costs.append("%s %d" % [resource, tech_info["cost"][resource]])
	
	var cost_str = "Cost: None" if costs.is_empty() else "Cost: " + ", ".join(costs)
	_tech_info_label.text = "%s\n%s\n%s\nResearch time: %ds%s" % [
		tech_info["description"],
		prereqs_str,
		cost_str,
		tech_info["research_time"],
		unlocks_str
	]
