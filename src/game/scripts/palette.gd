extends RefCounted
## The canvas, colours, fonts and panel lean of docs/DESIGN.md, in one place.

const WIDTH := 1280.0
const HEIGHT := 720.0
# As wide as a phone's whole screen, 20 to 9. Any lower, and the panels have no room for a fighter.
const LOWEST := 576.0

const INK := Color("15120f")
const PAPER := Color("f3ecdd")
const REGULAR_FOE := Color("ff8a4c")
const ACCENTS := {
	"pc.jotaro": Color("6f9bff"),
	"pc.josuke": Color("ff8fb8"),
	"pc.kakyoin": Color("56c98a"),
	"pc.polnareff": Color("a9bccb"),
	"npc.dio": Color("f2c230"),
	"npc.diavolo": Color("f2616b"),
}

const DISPLAY := preload("res://fonts/DelaGothicOne-Regular.ttf")
# The .import files turn on `tnum` (tag 1953396077), so digits share one width and do not jump.
const TEXT := preload("res://fonts/BarlowSemiCondensed-Medium.ttf")
const STRONG := preload("res://fonts/BarlowSemiCondensed-SemiBold.ttf")
const NUMBERS := preload("res://fonts/BarlowSemiCondensed-Bold.ttf")

# Every gutter moves left by this much per pixel down.
const LEAN := 0.148

# In a browser this means a phone or a tablet, where a hint about keys would mislead.
static var by_finger: bool = OS.has_feature("web") and JavaScriptBridge.eval("matchMedia('(pointer: coarse)').matches")


## A window wider than 16 to 9 gets a lower canvas, so everything on it is larger.
static func fit_canvas(window: Window) -> void:
	var height := clampf(WIDTH * window.size.y / maxf(window.size.x, 1.0), LOWEST, HEIGHT)
	window.content_scale_size = Vector2i(int(WIDTH), int(height))


## For a control placed as on the full canvas.
static func tie_to_bottom(control: Control) -> void:
	control.position.y -= HEIGHT - control.get_parent_control().size.y
	control.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)


static func with_key(text: String, key: String) -> String:
	return text if by_finger else "%s (%s)" % [text, key]


static func accent(combatant_id: String) -> Color:
	return ACCENTS.get(combatant_id, REGULAR_FOE)


static func line_height(font: Font, font_size: int) -> float:
	return font_size * (1.05 if font == DISPLAY else 1.25)


static func style(control: Control, font: Font, font_size: int, color := INK) -> void:
	control.add_theme_font_override("font", font)
	control.add_theme_font_size_override("font_size", font_size)
	control.add_theme_color_override("font_color", color)
	control.add_theme_constant_override("line_spacing", roundi(line_height(font, font_size) - font.get_height(font_size)))


## A row of a menu. The mouse can rest on one row while the keys are on another, so only the focus
## decides how it looks, never the pointer.
static func paint_row(row: Button, focused: bool, lean := 0.0, margin := 14) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = INK if focused else PAPER
	box.skew = Vector2(lean, 0)
	box.content_margin_left = margin
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		row.add_theme_stylebox_override(state, box)
	row.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var color := PAPER if focused else INK
	style(row, NUMBERS if focused else STRONG, 21, color)
	for state in ["hover", "pressed", "hover_pressed", "focus"]:
		row.add_theme_color_override("font_%s_color" % state, color)


## A small button whose right edge is in line with the panels' text.
static func corner_button(top: float) -> Button:
	var button := Button.new()
	for state in ["normal", "hover", "pressed", "hover_pressed"]:
		var box := StyleBoxFlat.new()
		box.bg_color = PAPER if state == "normal" else INK
		box.set_content_margin_all(4)
		button.add_theme_stylebox_override(state, box)
		if state != "normal":
			button.add_theme_color_override("font_%s_color" % state, PAPER)
	style(button, STRONG, 17)
	button.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	button.position = Vector2(1068, top)
	button.size = Vector2(180, 32)
	return button


## A finger cannot rest on a row to read what it does, so its first tap on one only looks.
static func look_first(row: Button) -> void:
	row.focus_entered.connect(func(): row.set_meta("focused", Engine.get_process_frames()))
	row.gui_input.connect(func(event: InputEvent):
		# A tap arrives twice, as itself and as a mouse button, and has brought the focus in this very frame.
		var tapped := event is InputEventScreenTouch or event.device == InputEvent.DEVICE_ID_EMULATION
		if tapped and row.get_meta("focused", -1) == Engine.get_process_frames():
			row.accept_event()
	)


## A filled shape with smooth edges; draw_colored_polygon alone leaves steps.
static func fill(canvas: CanvasItem, points: PackedVector2Array, color: Color) -> void:
	# Cut off, or sliding to nothing, a shape can be too thin to fill, and Godot calls that an error.
	if not Geometry2D.triangulate_polygon(points).is_empty():
		canvas.draw_colored_polygon(points, color)
	outline(canvas, points, color, 1.0)


static func outline(canvas: CanvasItem, points: PackedVector2Array, color: Color, width: float) -> void:
	var closed := points.duplicate()
	closed.append(points[0])
	canvas.draw_polyline(closed, color, width, true)
