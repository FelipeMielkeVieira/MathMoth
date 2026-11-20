extends Node2D

signal exit
signal pageChanged(packageNumber: int, pageIndex: int, pageCount: int)

const BOOK_TITLE_THEME: Theme = preload("res://Assets/Themes/BookThemes/TitleText.tres")
const BOOK_PAGES: Array[Dictionary] = [
	{
		"key": "roman",
		"packageNumber": 1,
		"marker": "IV",
		"scene": preload("res://Scenes/UI/Popups/BookPopup/Package01Class/Package01Class.tscn")
	},
	{
		"key": "multiplication",
		"packageNumber": 2,
		"marker": "X",
		"scene": preload("res://Scenes/UI/Popups/BookPopup/Package02Class/Package02Class.tscn")
	},
	{
		"key": "division",
		"packageNumber": 2,
		"marker": "÷",
		"scene": preload("res://Scenes/UI/Popups/BookPopup/Package02Division/Package02Division.tscn")
	},
	{
		"key": "percentages",
		"packageNumber": 3,
		"marker": "%",
		"scene": preload("res://Scenes/UI/Popups/BookPopup/Package03Class/Package03Class.tscn")
	},
	{
		"key": "powers_roots",
		"packageNumber": 4,
		"marker": "x²",
		"scene": preload("res://Scenes/UI/Popups/BookPopup/Package04Class/Package04Class.tscn")
	},
	{
		"key": "linear_functions",
		"packageNumber": 5,
		"marker": "f(x)",
		"scene": preload("res://Scenes/UI/Popups/BookPopup/Package05Class/Package05Class.tscn")
	}
]

@onready var _pageContainer: Control = $Panel

var _currentPageIndex: int = 0
var _currentPage: Control
var _previousButton: Button
var _nextButton: Button
var _markerButtons: Array[Button] = []

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_WHEN_PAUSED
	_createNavigationControls()
	_showCurrentPage()

func setPackageNumber(packageNumber: int) -> bool:
	for pageIndex in range(BOOK_PAGES.size()):
		if BOOK_PAGES[pageIndex]["packageNumber"] == packageNumber:
			return showPage(pageIndex)

	push_error("BookPopup has no content configured for package %d." % packageNumber)
	return false

func setPageKey(pageKey: String) -> bool:
	for pageIndex in range(BOOK_PAGES.size()):
		if BOOK_PAGES[pageIndex]["key"] == pageKey:
			return showPage(pageIndex)

	push_error("BookPopup has no page configured with key '%s'." % pageKey)
	return false

func showPage(pageIndex: int) -> bool:
	if pageIndex < 0 or pageIndex >= BOOK_PAGES.size():
		return false

	_currentPageIndex = pageIndex
	if is_node_ready():
		_showCurrentPage()
	return true

func showNextPage() -> bool:
	return showPage(_currentPageIndex + 1)

func showPreviousPage() -> bool:
	return showPage(_currentPageIndex - 1)

func _createNavigationControls() -> void:
	_previousButton = _createNavigationButton("‹", Vector2(59.0, 301.0), Vector2(34.0, 32.0), false)
	_previousButton.add_theme_font_size_override("font_size", 22)
	_previousButton.pressed.connect(showPreviousPage)

	_nextButton = _createNavigationButton("›", Vector2(547.0, 301.0), Vector2(34.0, 32.0), false)
	_nextButton.add_theme_font_size_override("font_size", 22)
	_nextButton.pressed.connect(showNextPage)

	for pageIndex in range(BOOK_PAGES.size()):
		var markerButton: Button = _createNavigationButton(
			str(BOOK_PAGES[pageIndex]["marker"]),
			Vector2(70.0 + pageIndex * 38.0, 9.0),
			Vector2(35.0, 22.0),
			true
		)
		markerButton.add_theme_font_size_override("font_size", 9)
		markerButton.pressed.connect(_onMarkerPressed.bind(pageIndex))
		_markerButtons.append(markerButton)

func _createNavigationButton(
	buttonText: String,
	buttonPosition: Vector2,
	buttonSize: Vector2,
	isBookmark: bool
) -> Button:
	var button := Button.new()
	button.text = buttonText
	button.position = buttonPosition
	button.size = buttonSize
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.theme = BOOK_TITLE_THEME
	button.add_theme_color_override(
		"font_color",
		Color(0.95, 0.88, 0.74, 1.0) if isBookmark else Color(0.29, 0.16, 0.11, 1.0)
	)
	button.add_theme_color_override(
		"font_hover_color",
		Color(1.0, 0.94, 0.82, 1.0) if isBookmark else Color(0.18, 0.1, 0.07, 1.0)
	)
	button.add_theme_color_override(
		"font_pressed_color",
		Color(1.0, 0.94, 0.82, 1.0) if isBookmark else Color(0.18, 0.1, 0.07, 1.0)
	)
	button.add_theme_stylebox_override(
		"normal",
		_createNavigationStyle(
			Color(0.58, 0.13, 0.13, 0.96) if isBookmark else Color(0.82, 0.69, 0.43, 0.92),
			isBookmark
		)
	)
	button.add_theme_stylebox_override(
		"hover",
		_createNavigationStyle(
			Color(0.66, 0.18, 0.17, 1.0) if isBookmark else Color(0.93, 0.81, 0.55, 1.0),
			isBookmark
		)
	)
	button.add_theme_stylebox_override(
		"pressed",
		_createNavigationStyle(
			Color(0.5, 0.1, 0.1, 1.0) if isBookmark else Color(0.98, 0.9, 0.67, 1.0),
			isBookmark
		)
	)
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	add_child(button)
	return button

func _createNavigationStyle(backgroundColor: Color, isBookmark: bool = false) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = backgroundColor
	style.border_color = Color(0.29, 0.16, 0.11, 0.88)
	style.set_border_width_all(1)
	if isBookmark:
		style.corner_radius_top_left = 4
		style.corner_radius_top_right = 4
	else:
		style.set_corner_radius_all(3)
	style.content_margin_left = 1.0
	style.content_margin_top = 0.0
	style.content_margin_right = 1.0
	style.content_margin_bottom = 0.0
	return style

func _onMarkerPressed(pageIndex: int) -> void:
	showPage(pageIndex)

func _showCurrentPage() -> void:
	if _currentPageIndex < 0 or _currentPageIndex >= BOOK_PAGES.size():
		return

	if is_instance_valid(_currentPage):
		_pageContainer.remove_child(_currentPage)
		_currentPage.queue_free()

	var pageData: Dictionary = BOOK_PAGES[_currentPageIndex]
	var pageScene: PackedScene = pageData.get("scene") as PackedScene
	_currentPage = pageScene.instantiate() as Control
	if _currentPage == null:
		push_error(
			"Book page '%s' must have a Control root." % pageData["key"]
		)
		return

	_pageContainer.add_child(_currentPage)
	_updateNavigationControls()
	pageChanged.emit(
		int(pageData["packageNumber"]),
		_currentPageIndex,
		BOOK_PAGES.size()
	)

func _updateNavigationControls() -> void:
	if not is_instance_valid(_previousButton):
		return

	_previousButton.visible = _currentPageIndex > 0
	_nextButton.visible = _currentPageIndex < BOOK_PAGES.size() - 1
	for pageIndex in range(_markerButtons.size()):
		var markerButton: Button = _markerButtons[pageIndex]
		var isCurrentPage: bool = pageIndex == _currentPageIndex
		var backgroundColor: Color = (
			Color(0.66, 0.18, 0.17, 1.0)
			if isCurrentPage
			else Color(0.58, 0.13, 0.13, 0.96)
		)
		markerButton.add_theme_stylebox_override(
			"normal",
			_createNavigationStyle(backgroundColor, true)
		)
		markerButton.add_theme_stylebox_override(
			"hover",
			_createNavigationStyle(Color(0.7, 0.22, 0.2, 1.0), true)
		)
		markerButton.add_theme_stylebox_override(
			"pressed",
			_createNavigationStyle(Color(0.5, 0.1, 0.1, 1.0), true)
		)

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		exit.emit()
		get_viewport().set_input_as_handled()
