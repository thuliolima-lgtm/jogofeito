extends Control

var entrada := 0.0

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	var desloc := Vector2(0, (1.0 - entrada) * 100.0)
	var c := size * 0.5 + desloc
	# sombra
	var sombra := PackedVector2Array()
	for i in 24:
		var ang := TAU * float(i) / 24.0
		sombra.append(c + Vector2(cos(ang) * 78.0, 105.0 + sin(ang) * 17.0))
	draw_colored_polygon(sombra, Color(0, 0, 0, 0.22))
	# corpo e cabeça
	draw_circle(c + Vector2(0, 45), 76, Color("f5d34e"))
	draw_circle(c + Vector2(0, -42), 57, Color("ffe16a"))
	# bico
	draw_colored_polygon(PackedVector2Array([c + Vector2(42, -30), c + Vector2(105, -15), c + Vector2(42, -2)]), Color("ef8b24"))
	# olhos
	draw_circle(c + Vector2(20, -55), 7, Color("241b16"))
	draw_circle(c + Vector2(22, -58), 2, Color.WHITE)
	# camisa preta e branca
	draw_rect(Rect2(c + Vector2(-48, 43), Vector2(96, 58)), Color("f5f5f5"), true)
	draw_rect(Rect2(c + Vector2(-48, 43), Vector2(32, 58)), Color("171717"), true)
	draw_rect(Rect2(c + Vector2(16, 43), Vector2(32, 58)), Color("171717"), true)
	draw_string(ThemeDB.fallback_font, c + Vector2(-35, 79), "SCCP", HORIZONTAL_ALIGNMENT_LEFT, 70, 15, Color("171717"))
	# bandeira corinthians
	draw_line(c + Vector2(62, 18), c + Vector2(90, -95), Color("5a321d"), 5)
	draw_rect(Rect2(c + Vector2(87, -100), Vector2(88, 48)), Color("f5f5f5"), true)
	draw_rect(Rect2(c + Vector2(87, -100), Vector2(88, 13)), Color("171717"), true)
	draw_string(ThemeDB.fallback_font, c + Vector2(95, -70), "COR", HORIZONTAL_ALIGNMENT_LEFT, 70, 15, Color("171717"))
