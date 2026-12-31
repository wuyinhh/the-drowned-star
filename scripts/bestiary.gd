extends Control

const COLORS := [Color("e7a85d"), Color("f38c85"), Color("b0cc78"), Color("79c7dc"), Color("c498ec")]
const INK := Color("e7eee9")
const DIM := Color("9aafbc")
const PANEL := Color("101e29")
const EDGE := Color("253845")
const FONT_NAMES := ["Microsoft YaHei UI", "Microsoft YaHei", "PingFang SC", "Noto Sans CJK SC", "Source Han Sans SC"]
const PER_PAGE := 5

var entries: Array
var textures: Array[Texture2D] = []
var current := 0
var accent: Color
var regular := SystemFont.new()
var bold := SystemFont.new()
var tabs: HBoxContainer
var menu: VBoxContainer
var page: VBoxContainer
var viewer: SpriteViewer
var zoom: Button
var background: Button
var dimensions: Label
var code: Label
var progress: Label
var scroll: ScrollContainer


# The final texture size is calculated in screen pixels, including window scaling.
class SpriteViewer extends Control:
	var sprite: Texture2D
	var accent: Color
	var bright := false
	var original := false

	func _draw() -> void:
		var base := Color("b5c1bd") if bright else Color("0c1823")
		draw_rect(Rect2(Vector2.ZERO, size), base)
		var tile := 24
		for y in range(0, ceili(size.y), tile):
			for x in range(0, ceili(size.x), tile):
				if (x + y) % (tile * 2) == 0:
					var p := Vector2(x, y)
					draw_rect(Rect2(p, (size - p).min(Vector2(tile, tile))), base.lightened(0.025))
		for d in [Vector2.ONE, Vector2(-1, 1), Vector2(1, -1), -Vector2.ONE]:
			var corner: Vector2 = (Vector2.ONE - d) * size / 2 + d * 14
			draw_rect(Rect2(corner, d * Vector2(16, 2)).abs(), accent)
			draw_rect(Rect2(corner, d * Vector2(2, 16)).abs(), accent)
		if not sprite:
			return
		var screen := get_screen_transform()
		var ratio := screen.get_scale().x
		var space := (size - Vector2(46, 46)) * ratio / sprite.get_size()
		var fit := minf(space.x, space.y)
		var factor := (1.0 if original else floorf(fit)) if fit >= 1.0 else fit
		var extent := sprite.get_size() * factor / ratio
		var origin := screen.affine_inverse() * (screen * ((size - extent) / 2)).round()
		draw_texture_rect(sprite, Rect2(origin, extent), false)


func _ready() -> void:
	regular.font_names = PackedStringArray(FONT_NAMES)
	bold.font_names = PackedStringArray(FONT_NAMES)
	bold.font_weight = 700
	theme = Theme.new()
	theme.default_font = regular
	theme.default_font_size = 18
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var data = JSON.parse_string(FileAccess.get_file_as_string("res://data/roster.json").trim_prefix("\uFEFF"))
	if not (data is Array and data.size() == COLORS.size() * PER_PAGE):
		_label(self, "未能读取图鉴，请检查data/roster.json。", 20)
		return
	entries = data
	for entry in entries:
		var path := "res://" + str(entry.sprite).trim_prefix("res://")
		var tex: Texture2D
		if ResourceLoader.exists(path):
			tex = load(path) as Texture2D
		if not tex and FileAccess.file_exists(path):
			var image := Image.load_from_file(path)
			if image:
				tex = ImageTexture.create_from_image(image)
		textures.append(tex)
	_build()
	_select(0)
	get_viewport().size_changed.connect(viewer.queue_redraw)


func _build() -> void:
	var margins := _pad(self, 36, 24)
	margins.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var layout := _column(margins, 18)
	var header := _row(layout, 20)
	_label(header, "沉星潮", 36, INK, true)
	_label(header, "异 种 图 鉴", 19, DIM).size_flags_horizontal = SIZE_EXPAND_FILL
	_label(header, "首领  10      /      小怪  15", 17, DIM)
	tabs = _row(layout, 6)
	for n in COLORS.size():
		var first := n * PER_PAGE
		var tab := _button(tabs, "%02d    %s" % [n + 1, entries[first].region], _select.bind(first))
		tab.size_flags_horizontal = SIZE_EXPAND_FILL
		tab.custom_minimum_size.y = 54

	var body := _row(layout, 15)
	body.size_flags_vertical = SIZE_EXPAND_FILL
	menu = _column(body, 7)
	menu.custom_minimum_size.x = 248

	var preview := _column(body, 0)
	preview.size_flags_horizontal = SIZE_EXPAND_FILL
	var meta := _row(_card(preview, 17, 13), 8)
	code = _label(meta, "", 16, INK, true)
	code.size_flags_horizontal = SIZE_EXPAND_FILL
	dimensions = _label(meta, "", 16, DIM)
	viewer = SpriteViewer.new()
	viewer.size_flags_vertical = SIZE_EXPAND_FILL
	preview.add_child(viewer)
	var options := _row(preview, 2)
	zoom = _button(options, "原始像素    1×", _toggle_zoom)
	background = _button(options, "切换浅色底", _toggle_backdrop)
	zoom.size_flags_horizontal = SIZE_EXPAND_FILL
	background.size_flags_horizontal = SIZE_EXPAND_FILL

	var right := _card(body, 22, 18)
	right.get_parent().custom_minimum_size.x = 463
	scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(scroll)
	page = _column(scroll, 13)
	page.size_flags_horizontal = SIZE_EXPAND_FILL

	var footer := _row(layout, 10)
	_label(footer, "1 – 5  选章      方向键  切换      空格  缩放      B  底色", 16, DIM).size_flags_horizontal = SIZE_EXPAND_FILL
	_button(footer, "‹   上一个", _step.bind(-1))
	progress = _label(footer, "", 17, INK, true)
	progress.custom_minimum_size.x = 104
	progress.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_button(footer, "下一个   ›", _step.bind(1))


func _select(index: int) -> void:
	current = posmod(index, entries.size())
	var chapter := floori(float(current) / PER_PAGE)
	accent = COLORS[chapter]
	for n in tabs.get_child_count():
		_paint(tabs.get_child(n), n == chapter, COLORS[n])
	_clear(menu)
	for i in range(chapter * PER_PAGE, (chapter + 1) * PER_PAGE):
		var item: Dictionary = entries[i]
		var button := _button(menu, "", _select.bind(i))
		button.size_flags_vertical = SIZE_EXPAND_FILL
		_paint(button, i == current, accent)
		var inset := _pad(button, 14, 5)
		inset.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var row := _row(inset, 16)
		var thumb := TextureRect.new()
		thumb.texture = textures[i]
		thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		thumb.custom_minimum_size = Vector2(64, 64)
		thumb.size_flags_vertical = SIZE_SHRINK_CENTER
		thumb.mouse_filter = MOUSE_FILTER_IGNORE
		row.add_child(thumb)
		var caption := _column(row, 5)
		caption.size_flags_vertical = SIZE_SHRINK_CENTER
		caption.size_flags_horizontal = SIZE_EXPAND_FILL
		_label(caption, _tag(item), 14, accent if i == current else DIM)
		var title := _label(caption, item.name, 18, INK, true)
		title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		button.tooltip_text = item.name

	var entry: Dictionary = entries[current]
	var tex := textures[current]
	code.text = _tag(entry)
	code.add_theme_color_override("font_color", accent)
	dimensions.text = "%d × %d px" % [tex.get_width(), tex.get_height()] if tex else "图像缺失"
	viewer.sprite = tex
	viewer.accent = accent
	viewer.queue_redraw()
	progress.text = "%02d   /   %02d" % [current + 1, entries.size()]
	_clear(page)
	_paragraph(page, entry.name, 32, INK, true)
	_paragraph(page, entry.role, 17, accent)
	var line := ColorRect.new()
	line.custom_minimum_size.y = 1
	line.color = EDGE
	page.add_child(line)
	for field in [["tell", "预警"], ["attack", "招式"], ["phase", "变招"], ["counter", "应对"], ["drop", "掉落"], ["use", "用途"]]:
		var value := str(entry.get(field[0], "")).strip_edges()
		if not value.is_empty():
			var row := _row(page, 14)
			var key := _label(row, field[1], 17, accent if field[0] == "counter" else DIM, true)
			key.size_flags_vertical = SIZE_SHRINK_BEGIN
			_paragraph(row, value, 17, INK)
	if entry.get("lore", ""):
		_paragraph(page, entry.lore, 16, DIM)
	scroll.scroll_vertical = 0


func _tag(item: Dictionary) -> String:
	return item.id + ("   /   首领" if item.id.begins_with("B") else "   /   小怪")


func _step(amount: int) -> void:
	_select(current + amount)


func _toggle_zoom() -> void:
	viewer.original = not viewer.original
	zoom.text = "放大显示" if viewer.original else "原始像素    1×"
	viewer.queue_redraw()


func _toggle_backdrop() -> void:
	viewer.bright = not viewer.bright
	background.text = "切换深色底" if viewer.bright else "切换浅色底"
	viewer.queue_redraw()


func _unhandled_key_input(event: InputEvent) -> void:
	if entries.is_empty() or not (event is InputEventKey and event.pressed and not event.echo):
		return
	match event.keycode:
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_5: _select((event.keycode - KEY_1) * PER_PAGE)
		KEY_LEFT, KEY_UP: _step(-1)
		KEY_RIGHT, KEY_DOWN: _step(1)
		KEY_SPACE: _toggle_zoom()
		KEY_B: _toggle_backdrop()
		_: return
	get_viewport().set_input_as_handled()


func _clear(container: Control) -> void:
	for child in container.get_children():
		container.remove_child(child)
		child.queue_free()


func _card(parent: Control, x: int, y: int) -> MarginContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _style(PANEL))
	parent.add_child(panel)
	return _pad(panel, x, y)


func _pad(parent: Control, x: int, y: int) -> MarginContainer:
	var pad := MarginContainer.new()
	pad.mouse_filter = MOUSE_FILTER_IGNORE
	for side in ["left", "right", "top", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, x if side in ["left", "right"] else y)
	parent.add_child(pad)
	return pad


func _row(parent: Control, gap: int) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.mouse_filter = MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", gap)
	parent.add_child(row)
	return row


func _column(parent: Control, gap: int) -> VBoxContainer:
	var col := VBoxContainer.new()
	col.mouse_filter = MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", gap)
	parent.add_child(col)
	return col


func _label(parent: Control, value: String, px: int, tint := INK, strong := false) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_override("font", bold if strong else regular)
	label.add_theme_font_size_override("font_size", px)
	label.add_theme_color_override("font_color", tint)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label


func _paragraph(parent: Control, value: String, px: int, tint: Color, strong := false) -> void:
	var label := _label(parent, value, px, tint, strong)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = SIZE_EXPAND_FILL
	label.add_theme_constant_override("line_spacing", 4)


func _style(fill: Color, marker := Color.TRANSPARENT) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	if marker.a > 0:
		style.border_width_left = 3
		style.border_color = marker
	return style


func _paint(button: Button, active: bool, tint: Color) -> void:
	var surface := PANEL.lerp(tint, 0.12) if active else PANEL
	var edge := tint if active else Color.TRANSPARENT
	button.add_theme_stylebox_override("normal", _style(surface, edge))
	button.add_theme_stylebox_override("hover", _style(surface.lightened(0.06), edge))
	button.add_theme_stylebox_override("pressed", _style(surface.lightened(0.1), tint))
	button.add_theme_color_override("font_color", tint if active else INK)
	button.add_theme_color_override("font_hover_color", tint)


func _button(parent: Control, value: String, callback: Callable) -> Button:
	var button := Button.new()
	button.focus_mode = FOCUS_NONE
	button.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	button.custom_minimum_size = Vector2(116, 44)
	button.text = value
	button.pressed.connect(callback)
	button.add_theme_font_size_override("font_size", 17)
	_paint(button, false, INK)
	parent.add_child(button)
	return button
