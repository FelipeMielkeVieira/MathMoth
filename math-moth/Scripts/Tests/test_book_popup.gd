extends SceneTree

func _init() -> void:
	call_deferred("_run_tests")

func _run_tests() -> void:
	var popupScene: PackedScene = load("res://Scenes/UI/Popups/BookPopup/BookPopup.tscn")
	var popup: Node2D = popupScene.instantiate() as Node2D
	root.add_child(popup)
	await process_frame

	var bookmarkTexts: Array[String] = []
	for child in popup.get_children():
		if child is Button:
			bookmarkTexts.append(child.text)
	for bookmarkText in ["IV", "X", "÷", "%", "x²", "f(x)"]:
		if not bookmarkTexts.has(bookmarkText):
			push_error("BookPopup is missing the '%s' bookmark." % bookmarkText)
			quit(1)
			return
	var previousButton: Button = popup.get("_previousButton") as Button
	var nextButton: Button = popup.get("_nextButton") as Button
	if previousButton.visible or not nextButton.visible:
		push_error("BookPopup showed the wrong arrows on its first page.")
		quit(1)
		return
	if previousButton.position != Vector2(59.0, 301.0) or nextButton.position != Vector2(547.0, 301.0):
		push_error("BookPopup arrows are not in the bottom book corners.")
		quit(1)
		return

	if not popup.call("setPackageNumber", 2):
		push_error("BookPopup did not select package 2.")
		quit(1)
		return
	if popup.get("_currentPageIndex") != 1:
		push_error("Package 2 did not start on the multiplication page.")
		quit(1)
		return

	if not popup.call("showNextPage"):
		push_error("BookPopup could not advance to the division page.")
		quit(1)
		return
	if popup.get("_currentPageIndex") != 2:
		push_error("The next package 2 page was not division.")
		quit(1)
		return
	if not popup.call("showPreviousPage") or popup.get("_currentPageIndex") != 1:
		push_error("BookPopup could not return to multiplication.")
		quit(1)
		return
	if not popup.call("showNextPage"):
		push_error("BookPopup could not return to division.")
		quit(1)
		return

	if not popup.call("showNextPage"):
		push_error("BookPopup could not advance to the package 3 page.")
		quit(1)
		return
	var packageThreePage: Control = popup.get_node("Panel").get_child(0) as Control
	if packageThreePage.name != "Package03Class" or packageThreePage.get_child_count() != 0:
		push_error("Package 3 page should be an empty scene.")
		quit(1)
		return

	if not popup.call("setPageKey", "division"):
		push_error("BookPopup could not jump to the division bookmark.")
		quit(1)
		return
	if popup.get("_currentPageIndex") != 2:
		push_error("The division bookmark selected the wrong page.")
		quit(1)
		return
	var divisionPage: Control = popup.get_node("Panel").get_child(0) as Control
	if divisionPage.name != "Package02Division" or divisionPage.get_child_count() != 0:
		push_error("The division lesson should use its empty scene.")
		quit(1)
		return

	if not popup.call("setPackageNumber", 5):
		push_error("BookPopup did not select package 5.")
		quit(1)
		return
	if popup.get("_currentPageIndex") != 5 or nextButton.visible or not previousButton.visible:
		push_error("BookPopup showed the wrong arrows on its last page.")
		quit(1)
		return
	var packageFivePage: Control = popup.get_node("Panel").get_child(0) as Control
	if packageFivePage.name != "Package05Class" or packageFivePage.get_child_count() != 0:
		push_error("Package 5 page should be an empty scene.")
		quit(1)
		return

	if popup.call("showPage", -1) or popup.call("showPage", 6):
		push_error("BookPopup accepted an invalid page index.")
		quit(1)
		return

	popup.queue_free()
	await process_frame
	print("BookPopup paging, bookmark, and placeholder tests passed.")
	quit(0)
