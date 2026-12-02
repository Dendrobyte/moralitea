extends Control

var cursor_pos = null

# For now, just calculates a reticle position on update vs. viewport change
func _ready():
	cursor_pos = Vector2(size.x / 2, size.y / 2)

func _update():
	cursor_pos = Vector2(size.x / 2, size.y / 2)

# Draw a circle at the reticle position
func _draw():
	draw_circle(Vector2(cursor_pos.x, cursor_pos.y), 6.0, Color.GHOST_WHITE)
