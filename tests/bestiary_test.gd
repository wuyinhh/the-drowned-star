extends SceneTree

# Run after importing the project. See README.md for the command.
func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var browser = load("res://scenes/bestiary.tscn").instantiate()
	root.size = Vector2i(1190, 718)
	root.add_child(browser)
	await process_frame
	if browser.entries.size() != 25 or browser.textures.size() != 25:
		return _fail("Expected 25 entries")
	var ids := {}
	var regions = JSON.parse_string(FileAccess.get_file_as_string("res://assets/atlas/regions.json"))
	if not regions is Dictionary or regions.size() != 25:
		return _fail("Invalid regions.json")
	for n in browser.entries.size():
		var entry: Dictionary = browser.entries[n]
		var id: String = entry.id
		if ids.has(id) or not regions.has(id):
			return _fail("Duplicate or unknown ID: " + id)
		ids[id] = true
		var region: Dictionary = regions[id]
		if region.name != entry.name or region.sprite != entry.sprite or not FileAccess.file_exists("res://" + region.sheet):
			return _fail("Inconsistent metadata: " + id)
		browser._select(n)
		await process_frame
		await process_frame
		var tex: Texture2D = browser.viewer.sprite
		if not tex or tex != browser.textures[n] or browser.page.get_child(0).text != entry.name:
			return _fail("Incorrect selection: " + id)
		if tex.get_width() != region.width or tex.get_height() != region.height:
			return _fail("Unexpected PNG size: " + id)
		var image := tex.get_image()
		var area := image.get_used_rect()
		if not area.has_area() or not Rect2i(Vector2i.ZERO, image.get_size()).encloses(area.grow(2)):
			return _fail("Empty sprite or missing margin: " + id)
		if image.detect_alpha() != Image.ALPHA_BIT:
			return _fail("Unexpected alpha: " + id)
	for chapter in 5:
		browser.tabs.get_child(chapter).pressed.emit()
		if browser.current != chapter * 5:
			return _fail("Chapter selection")
		browser.menu.get_child(3).pressed.emit()
		if browser.current != chapter * 5 + 3:
			return _fail("Creature selection")
	var key := InputEventKey.new()
	key.pressed = true
	for code in [KEY_B, KEY_SPACE, KEY_1, KEY_LEFT]:
		key.keycode = code
		browser._unhandled_key_input(key)
	if browser.current != 24 or not browser.viewer.bright or not browser.viewer.original:
		return _fail("Keyboard controls")
	print("PASS: 25 creatures, atlas references, PNGs and navigation")
	quit()


func _fail(reason: String) -> void:
	push_error(reason)
	quit(1)
