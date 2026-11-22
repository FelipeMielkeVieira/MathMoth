extends Node2D

signal exit
signal pageChanged(packageNumber: int, pageIndex: int, pageCount: int)

const BOOK_ARROW_TEXTURE: Texture2D = preload("res://Assets/Sprites/UI/Icons/BookArrow.png")
const BOOK_TITLE_THEME: Theme = preload("res://Assets/Themes/BookThemes/TitleText.tres")
const BOOK_MARKER_RECTS: Array[Rect2] = [
	Rect2(79.0, 0.0, 20.0, 28.0),
	Rect2(109.0, 0.0, 20.0, 27.0),
	Rect2(138.0, 0.0, 20.0, 26.0),
	Rect2(167.0, 0.0, 20.0, 25.0),
	Rect2(195.0, 0.0, 20.0, 25.0),
	Rect2(221.0, 0.0, 20.0, 25.0),
	Rect2(250.0, 0.0, 20.0, 26.0)
]
const BOOK_PAGES: Array[Dictionary] = [
	{
		"key": "roman",
		"packageNumber": 1,
		"markerText": "IV",
		"scene": preload("res://Scenes/UI/Popups/BookPopup/Package01Class/Package01Class.tscn")
	},
	{
		"key": "multiplication",
		"packageNumber": 2,
		"markerText": "X",
		"scene": preload("res://Scenes/UI/Popups/BookPopup/Package02Class/Package02Class.tscn")
	},
	{
		"key": "division",
		"packageNumber": 2,
		"markerText": "÷",
		"scene": preload("res://Scenes/UI/Popups/BookPopup/Package02Division/Package02Division.tscn")
	},
	{
		"key": "percentages",
		"packageNumber": 3,
		"markerText": "%",
		"scene": preload("res://Scenes/UI/Popups/BookPopup/Package03Class/Package03Class.tscn")
	},
	{
		"key": "potentiation",
		"packageNumber": 4,
		"markerText": "x²",
		"scene": preload("res://Scenes/UI/Popups/BookPopup/Package04Class/Package04Class.tscn")
	},
	{
		"key": "square_roots",
		"packageNumber": 4,
		"markerText": "√",
		"scene": preload("res://Scenes/UI/Popups/BookPopup/Package04SquareRoot/Package04SquareRoot.tscn")
	},
	{
		"key": "linear_functions",
		"packageNumber": 5,
		"markerText": "f(x)",
		"scene": preload("res://Scenes/UI/Popups/BookPopup/Package05Class/Package05Class.tscn")
	}
]

@onready var _pageContainer: Control = $Panel

var _currentPageIndex: int = 0
var _currentPage: Control
var _previousButton: TextureButton
var _nextButton: TextureButton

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
	if BOOK_MARKER_RECTS.size() != BOOK_PAGES.size():
		push_error("Book marker regions must match the configured page count.")
		return

	_previousButton = _createArrowButton(Vector2(70.0, 291.0), true)
	_previousButton.pressed.connect(showPreviousPage)

	_nextButton = _createArrowButton(Vector2(535.0, 291.0), false)
	_nextButton.pressed.connect(showNextPage)

	for pageIndex in range(BOOK_PAGES.size()):
		var markerRect: Rect2 = BOOK_MARKER_RECTS[pageIndex]
		var markerButton: Button = _createMarkerButton(markerRect)
		markerButton.pressed.connect(_onMarkerPressed.bind(pageIndex))
		_createMarkerLabel(str(BOOK_PAGES[pageIndex]["markerText"]), markerRect)

func _createArrowButton(buttonPosition: Vector2, flipHorizontally: bool) -> TextureButton:
	var arrowTexture: Texture2D = BOOK_ARROW_TEXTURE
	if flipHorizontally:
		var arrowImage: Image = BOOK_ARROW_TEXTURE.get_image()
		arrowImage.flip_x()
		arrowTexture = ImageTexture.create_from_image(arrowImage)

	var button := TextureButton.new()
	button.texture_normal = arrowTexture
	button.texture_hover = arrowTexture
	button.texture_pressed = arrowTexture
	button.position = buttonPosition
	button.size = Vector2(34.0, 32.0)
	button.stretch_mode = TextureButton.STRETCH_KEEP_CENTERED
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	add_child(button)
	return button

func _createMarkerButton(markerRect: Rect2) -> Button:
	var button := Button.new()
	button.position = markerRect.position
	button.size = markerRect.size
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	button.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
	button.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	add_child(button)
	return button

func _createMarkerLabel(markerText: String, markerRect: Rect2) -> void:
	var label := Label.new()
	label.text = markerText
	label.position = markerRect.position
	label.size = markerRect.size
	label.theme = BOOK_TITLE_THEME
	label.add_theme_font_size_override("font_size", 12)
	label.add_theme_color_override("font_color", Color(0.95, 0.88, 0.74, 1.0))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE

	if markerText == "IV" or markerText == "X":
		label.position.x += 1.0

	if markerText == "÷" or markerText == "%" or markerText == "x²" or markerText == "√":
		label.add_theme_font_override("font", ThemeDB.fallback_font)
		label.add_theme_font_size_override("font_size", 14 if markerText == "÷" else 12)

	if markerText == "f(x)":
		label.add_theme_font_size_override("font_size", 11)

	add_child(label)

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

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		exit.emit()
		get_viewport().set_input_as_handled()
