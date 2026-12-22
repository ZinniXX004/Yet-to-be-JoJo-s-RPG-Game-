extends RefCounted
## The colours, fonts and panel lean of docs/DESIGN.md, in one place so every
## screen agrees.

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
# Barlow's digits are proportional by default. The .import files turn on `tnum`
# (1953396077 is that tag as a number), so figures line up and do not jump.
const TEXT := preload("res://fonts/BarlowSemiCondensed-Medium.ttf")
const STRONG := preload("res://fonts/BarlowSemiCondensed-SemiBold.ttf")
const NUMBERS := preload("res://fonts/BarlowSemiCondensed-Bold.ttf")

# Every gutter moves left by this much per pixel down.
const LEAN := 0.148


static func accent(combatant_id: String) -> Color:
	return ACCENTS.get(combatant_id, REGULAR_FOE)


static func line_height(font: Font, font_size: int) -> float:
	return font_size * (1.05 if font == DISPLAY else 1.25)


static func style(control: Control, font: Font, font_size: int, color := INK) -> void:
	control.add_theme_font_override("font", font)
	control.add_theme_font_size_override("font_size", font_size)
	control.add_theme_color_override("font_color", color)
	control.add_theme_constant_override("line_spacing", roundi(line_height(font, font_size) - font.get_height(font_size)))


## A filled shape with smooth edges; draw_colored_polygon alone leaves steps.
static func fill(canvas: CanvasItem, points: PackedVector2Array, color: Color) -> void:
	canvas.draw_colored_polygon(points, color)
	outline(canvas, points, color, 1.0)


static func outline(canvas: CanvasItem, points: PackedVector2Array, color: Color, width: float) -> void:
	var closed := points.duplicate()
	closed.append(points[0])
	canvas.draw_polyline(closed, color, width, true)
