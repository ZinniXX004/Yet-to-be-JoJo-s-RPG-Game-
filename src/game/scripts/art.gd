extends RefCounted
## Screentone, fighters and Stands, on any canvas that repeats its textures.
## A picture in res://art/ is used as soon as it exists; until then a plain stand-in is drawn.

const Palette := preload("res://scripts/palette.gd")

const TONE_SPACING := 9.0
# Draws a shape in its own colour with what lies below it in negative: ground and ink trade places.
const NEGATIVE := "shader_type canvas_item;
uniform sampler2D below : hint_screen_texture, filter_nearest;
uniform vec3 ink;
void fragment() { COLOR.rgb += ink - texture(below, SCREEN_UV).rgb; }"
# Both stand-ins are one unit tall and centred on x = 0. The fighter is a bust.
const FIGHTER := [
	Vector2(-0.07, 0), Vector2(0.07, 0), Vector2(0.125, 0.07), Vector2(0.12, 0.2), Vector2(0.06, 0.28),
	Vector2(0.065, 0.34), Vector2(0.3, 0.42), Vector2(0.38, 0.55), Vector2(0.42, 1),
	Vector2(-0.42, 1), Vector2(-0.38, 0.55), Vector2(-0.3, 0.42), Vector2(-0.065, 0.34),
	Vector2(-0.06, 0.28), Vector2(-0.12, 0.2), Vector2(-0.125, 0.07),
]
# The Stand is a suit of plates that belongs to nobody. One half of it; the other is its mirror.
const STAND := [
	Vector2(0, 0), Vector2(0.07, 0.02), Vector2(0.11, 0.08), Vector2(0.11, 0.17), Vector2(0.065, 0.235), Vector2(0.065, 0.28),
	Vector2(0.17, 0.3), Vector2(0.29, 0.255), Vector2(0.41, 0.285), Vector2(0.48, 0.38), Vector2(0.475, 0.48), Vector2(0.41, 0.55),
	Vector2(0.445, 0.74), Vector2(0.43, 1),
]
const STAND_SEAMS := [
	[Vector2(0.065, 0.28), Vector2(0, 0.35), Vector2(0, 1)],
	[Vector2(0, 0.54), Vector2(0.15, 0.57), Vector2(0.27, 0.485), Vector2(0.41, 0.55)],
	[Vector2(0.29, 0.255), Vector2(0.27, 0.485), Vector2(0.26, 1)],
	[Vector2(0, 0.7), Vector2(0.14, 0.72)],
	[Vector2(0, 0.83), Vector2(0.13, 0.85)],
	[Vector2(0.3, 0.38), Vector2(0.475, 0.4)],
]
const STAND_EYE := [Vector2(0.012, 0.125), Vector2(0.09, 0.095), Vector2(0.087, 0.125), Vector2(0.03, 0.15)]

var _tone := _make_tone()
var _pictures: Dictionary = {}


## A layer for the whole screen. A shape on it, in the colour of the ground below, is seen in negative.
static func negative_layer() -> Control:
	var layer := Control.new()
	layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var negative := ShaderMaterial.new()
	negative.shader = Shader.new()
	negative.shader.code = NEGATIVE
	negative.set_shader_parameter("ink", Vector3(Palette.INK.r, Palette.INK.g, Palette.INK.b))
	layer.material = negative
	return layer


func tone(canvas: CanvasItem, shape: PackedVector2Array, strength := 1.0) -> void:
	_textured(canvas, shape, _tone, Vector2.ZERO, Vector2(TONE_SPACING, TONE_SPACING), Color(Palette.INK, strength))


## Draws the fighter on the point `feet`, cut off at the edges of `shape`. At rest the stand-in is not `solid`.
## An `edge` keeps an ink stand-in apart from ink that is drawn behind it.
func fighter(canvas: CanvasItem, shape: PackedVector2Array, id: String, feet: Vector2, height: float, solid := true, edge := Color.TRANSPARENT) -> void:
	# A little past the panel, whose smooth edge would show as a thin line in its colour beside the ink.
	shape = Geometry2D.offset_polygon(shape, 1.5)[0]
	feet.y += 1.5
	if _drawn(canvas, shape, "figures", id, feet, height, 1.0):
		return
	var figure := _place(FIGHTER, feet, height)
	if edge.a > 0.0:
		for piece in Geometry2D.intersect_polygons(shape, Geometry2D.offset_polygon(figure, 5.0)[0]):
			Palette.fill(canvas, piece, edge)
	for piece in Geometry2D.intersect_polygons(shape, figure):
		if solid:
			Palette.fill(canvas, piece, Palette.INK)
		else:
			tone(canvas, piece)
			Palette.outline(canvas, piece, Palette.INK, 3.0)


## A fighter who is not there, at one of the places where they would have been.
func echo(canvas: CanvasItem, shape: PackedVector2Array, id: String, feet: Vector2, height: float) -> void:
	if not _drawn(canvas, shape, "figures", id, feet, height, 0.3):
		fighter(canvas, shape, id, feet, height, false)


## The same for a Stand: a faint shape behind its user, or `clear` and in front.
func stand(canvas: CanvasItem, shape: PackedVector2Array, id: String, feet: Vector2, height: float, clear: bool) -> void:
	if _drawn(canvas, shape, "stands", id, feet, height, 1.0 if clear else 0.35):
		return
	var half := _place(STAND, feet, height)
	var body := _place(STAND, feet, height, -1.0)
	body.reverse()
	body = half + body
	for piece in Geometry2D.intersect_polygons(shape, body):
		if not clear:
			tone(canvas, piece, 0.5)
			continue
		Palette.fill(canvas, piece, Palette.PAPER)
		Palette.outline(canvas, piece, Palette.INK, 7.0)
	if not clear:
		return
	half.append(feet)
	for piece in Geometry2D.intersect_polygons(shape, half):
		tone(canvas, piece, 0.5)
	for side in [-1.0, 1.0]:
		for seam in STAND_SEAMS:
			for piece in Geometry2D.intersect_polyline_with_polygon(_place(seam, feet, height, side), shape):
				canvas.draw_polyline(piece, Palette.INK, 5.0, true)
		Palette.fill(canvas, _place(STAND_EYE, feet, height, side), Palette.INK)


func _place(points: Array, feet: Vector2, height: float, side := 1.0) -> PackedVector2Array:
	return PackedVector2Array(points.map(func(point): return feet + Vector2(point.x * side, point.y - 1.0) * height))


# res://art/figures/jotaro.svg for "pc.jotaro", res://art/stands/the_world.svg for "stand.the_world".
func _drawn(canvas: CanvasItem, shape: PackedVector2Array, folder: String, id: String, feet: Vector2, height: float, strength: float) -> bool:
	var path := "res://art/%s/%s.svg" % [folder, id.get_slice(".", 1)]
	if not _pictures.has(path):
		_pictures[path] = load(path) if ResourceLoader.exists(path) else null
	var picture: Texture2D = _pictures[path]
	if picture == null:
		return false
	var size := Vector2(picture.get_size()) * (height / picture.get_height())
	var frame := Rect2(feet - Vector2(size.x / 2.0, size.y), size)
	# Without its first row: textures repeat here, so the ink at the bottom would show as a line at the top.
	var top := frame.position.y + 1.0
	var corners := PackedVector2Array([Vector2(frame.position.x, top), Vector2(frame.end.x, top), frame.end, Vector2(frame.position.x, frame.end.y)])
	for piece in Geometry2D.intersect_polygons(shape, corners):
		_textured(canvas, piece, picture, frame.position, frame.size, Color(1, 1, 1, strength))
	return true


func _textured(canvas: CanvasItem, shape: PackedVector2Array, texture: Texture2D, origin: Vector2, size: Vector2, color: Color) -> void:
	var uvs := PackedVector2Array()
	for point in shape:
		uvs.append((point - origin) / size)
	canvas.draw_polygon(shape, PackedColorArray([color]), uvs, texture)


# One repeat of the screentone: a dot in the middle and a quarter in each corner.
func _make_tone() -> ImageTexture:
	const SIZE := 64
	var image := Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	for y in SIZE:
		for x in SIZE:
			var point := Vector2(x + 0.5, y + 0.5)
			var corner := Vector2(minf(point.x, SIZE - point.x), minf(point.y, SIZE - point.y))
			var distance := minf(point.distance_to(Vector2(SIZE, SIZE) / 2.0), corner.length())
			image.set_pixel(x, y, Color(1, 1, 1, clampf(SIZE * 0.19 - distance + 0.5, 0.0, 1.0)))
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)
