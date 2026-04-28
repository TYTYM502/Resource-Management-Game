extends PanelContainer
## Top bar UI panel - displays resources, population, and controls

func _ready() -> void:
	# Set up panel styling
	var panel_style = StyleBoxFlat.new()
	panel_style.bg_color = Color.DARK_SLATE_GRAY
	panel_style.border_color = Color.WHITE
	panel_style.set_border_enabled_all(true)
	add_theme_stylebox_override("panel", panel_style)
