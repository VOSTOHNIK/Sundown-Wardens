extends PanelContainer
## Reusable bronze-trimmed panel used by the strategy HUD.

@export var accent_color := Color(0.70, 0.54, 0.30, 0.95)
@export var inset_color := Color(0.10, 0.11, 0.085, 0.32)

func _ready() -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.055, 0.066, 0.058, 0.97)
	style.border_color = accent_color
	style.set_border_width_all(2)
	style.set_corner_radius_all(5)
	style.content_margin_left = 10.0
	style.content_margin_right = 10.0
	style.content_margin_top = 8.0
	style.content_margin_bottom = 8.0
	add_theme_stylebox_override("panel", style)
	mouse_filter = Control.MOUSE_FILTER_PASS

func _draw() -> void:
	var size := get_size()
	var corner := 9.0
	var line := 2.0
	var points := [
		[Vector2(7, corner), Vector2(7, 7), Vector2(corner, 7)],
		[Vector2(size.x - corner, 7), Vector2(size.x - 7, 7), Vector2(size.x - 7, corner)],
		[Vector2(7, size.y - corner), Vector2(7, size.y - 7), Vector2(corner, size.y - 7)],
		[Vector2(size.x - corner, size.y - 7), Vector2(size.x - 7, size.y - 7), Vector2(size.x - 7, size.y - corner)]
	]
	for corner_points in points:
		draw_line(corner_points[0], corner_points[1], accent_color, line, true)
		draw_line(corner_points[1], corner_points[2], accent_color, line, true)
	draw_rect(Rect2(Vector2(5, 5), size - Vector2(10, 10)), inset_color, false, 1.0)
