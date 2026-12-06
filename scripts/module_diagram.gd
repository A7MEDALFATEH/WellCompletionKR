extends Control

const BLUE := Color("#77beda")
const STEEL := Color("#4c728a")
const GOLD := Color("#e6b964")

var section := ""


func _draw() -> void:
	var work := Rect2(Vector2(4, 2), size - Vector2(8, 4))
	draw_rect(work, Color("#0c1722"))
	for x in range(14, int(size.x), 22):
		draw_line(Vector2(x, work.position.y), Vector2(x, work.end.y), Color("#192c3b"))
	for y in range(11, int(size.y), 22):
		draw_line(Vector2(work.position.x, y), Vector2(work.end.x, y), Color("#192c3b"))
	var center := size * 0.5
	match section:
		"explore":
			for step in 5:
				var depth := 16.0 + float(step) * 18.0
				draw_line(Vector2(24, depth), Vector2(size.x - 24, depth), STEEL.darkened(0.31), 1)
			draw_rect(Rect2(center.x - 21, 17, 42, size.y - 27), STEEL, false, 2)
			draw_rect(Rect2(center.x - 13, 21, 26, size.y - 41), BLUE, false, 2)
			draw_line(Vector2(center.x, 19), Vector2(center.x, size.y - 34), GOLD, 3)
			draw_rect(Rect2(center.x - 18, size.y - 46, 36, 7), GOLD)
			draw_line(Vector2(center.x - 24, 17), Vector2(center.x + 24, 17), GOLD, 3)
			for row in 3:
				var y := size.y - 25.0 + row * 6.0
				draw_line(Vector2(center.x - 31, y), Vector2(center.x - 22, y - 2), BLUE, 1.5)
				draw_line(Vector2(center.x + 22, y), Vector2(center.x + 31, y - 2), BLUE, 1.5)
		"experiment":
			var origin := Vector2(46, size.y - 18)
			draw_line(origin, origin + Vector2(size.x - 88, 0), STEEL, 2)
			draw_line(origin, Vector2(origin.x, 18), STEEL, 2)
			var curve := PackedVector2Array()
			for step in 31:
				var position_x := float(step) / 30.0
				var response := 1.0 - exp(-2.8 * position_x)
				curve.append(origin + Vector2(position_x * (size.x - 95), -response * (size.y - 43)))
			draw_polyline(curve, BLUE, 2.5, true)
			for index in [6, 15, 24]:
				draw_circle(curve[index], 4, GOLD, true, -1, true)
		"mission":
			var left := Vector2(40, center.y + 11)
			var right := Vector2(size.x - 40, center.y - 10)
			var join := center + Vector2(0, 11)
			var path := PackedVector2Array([left, join, join + Vector2(0, -21), right])
			draw_polyline(path, BLUE, 2, true)
			for point in path:
				draw_circle(point, 8, Color("#112535"), true, -1, true)
				draw_circle(point, 8, BLUE, false, 1.5, true)
			draw_circle(right, 4, GOLD, true, -1, true)
			for x_offset in [16, 32, 48]:
				draw_line(Vector2(join.x + x_offset, join.y), Vector2(join.x + x_offset + 9, join.y), STEEL, 1)
