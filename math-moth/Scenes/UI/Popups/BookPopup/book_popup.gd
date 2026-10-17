extends Node2D

signal exit
signal pageChanged(packageNumber: int, pageIndex: int, pageCount: int)

const BOOK_PAGES: Array[Dictionary] = [
	{
		"packageNumber": 1,
		"scene": preload("res://Scenes/UI/Popups/BookPopup/Package01Class/Package01Class.tscn")
	},
	{
		"packageNumber": 2,
		"scene": preload("res://Scenes/UI/Popups/BookPopup/Package02Class/Package02Class.tscn")
	}
]

@onready var _pageContainer: Control = $Panel

var _currentPageIndex: int = 0
var _currentPage: Control

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_WHEN_PAUSED
	_showCurrentPage()

func setPackageNumber(packageNumber: int) -> bool:
	_currentPageIndex = -1
	for pageIndex in range(BOOK_PAGES.size()):
		if BOOK_PAGES[pageIndex]["packageNumber"] == packageNumber:
			_currentPageIndex = pageIndex
			if is_node_ready():
				_showCurrentPage()
			return true

	push_error("BookPopup has no content configured for package %d." % packageNumber)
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

func _showCurrentPage() -> void:
	if _currentPageIndex < 0 or _currentPageIndex >= BOOK_PAGES.size():
		return

	if is_instance_valid(_currentPage):
		_pageContainer.remove_child(_currentPage)
		_currentPage.queue_free()

	var pageScene: PackedScene = BOOK_PAGES[_currentPageIndex]["scene"] as PackedScene
	_currentPage = pageScene.instantiate() as Control
	if _currentPage == null:
		push_error("Book page for package %d must have a Control root." % BOOK_PAGES[_currentPageIndex]["packageNumber"])
		return

	_pageContainer.add_child(_currentPage)
	pageChanged.emit(
		BOOK_PAGES[_currentPageIndex]["packageNumber"],
		_currentPageIndex,
		BOOK_PAGES.size()
	)

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		exit.emit()
		get_viewport().set_input_as_handled()
