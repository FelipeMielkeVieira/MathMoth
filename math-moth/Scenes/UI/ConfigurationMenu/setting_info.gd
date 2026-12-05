extends Label

const PANEL_THEME: Theme = preload("res://Assets/Themes/BackModalTheme.tres")
const TEXT_THEME: Theme = preload("res://Assets/Themes/SingleText.tres")

func _make_custom_tooltip(for_text: String) -> Object:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", PANEL_THEME.get_stylebox("panel", "Panel"))
	var margin := MarginContainer.new()
	for side in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 10)
	panel.add_child(margin)
	var label := Label.new()
	label.theme = TEXT_THEME
	label.add_theme_font_size_override("font_size", 14)
	label.custom_minimum_size.x = 220.0
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.text = for_text
	margin.add_child(label)
	return panel
