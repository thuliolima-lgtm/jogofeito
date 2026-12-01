
extends Control
class_name MapaTesouro

var tesouro: Vector2i = Vector2i(12, 12)
var jogador: Vector2i = Vector2i(12, 12)
var pato: Vector2i = Vector2i(-1, -1)
var mostrar_pato: bool = false

func _ready() -> void:
	custom_minimum_size = Vector2(240, 155)
	queue_redraw()

func definir_tesouro(pos: Vector2i) -> void:
	tesouro = pos
	queue_redraw()

func atualizar_jogador(pos: Vector2i) -> void:
	jogador = pos
	queue_redraw()

func definir_pato(pos: Vector2i) -> void:
	pato = pos
	mostrar_pato = true
	queue_redraw()

func atualizar_pato(pos: Vector2i) -> void:
	pato = pos
	queue_redraw()

func _draw() -> void:
	var area := Rect2(Vector2(5, 5), size - Vector2(10, 10))
	var centro: Vector2 = area.position + area.size * 0.5
	var escala: float = minf(area.size.x, area.size.y) * 0.31 / 12.0

	# Fundo de pergaminho
	draw_rect(area, Color("#d6b77c"), true)
	draw_rect(area, Color("#593b25"), false, 3.0)

	var interior := area.grow(-7)
	draw_rect(interior, Color("#5c9eaa"), true)

	# Ondas do oceano
	for i in range(5):
		var y: float = interior.position.y + 15 + i * 23
		var pontos_onda := PackedVector2Array()

		for j in range(31):
			var x: float = interior.position.x + j * interior.size.x / 30.0
			var yy: float = y + sin(float(j) * 0.7 + float(i)) * 3.0
			pontos_onda.append(Vector2(x, yy))

		draw_polyline(pontos_onda, Color("#b4dce0"), 1.4, true)

	# Ilha irregular
	var contorno := PackedVector2Array()

	for i in range(64):
		var angulo: float = TAU * float(i) / 64.0
		var variacao: float = 1.0 + sin(angulo * 5.0) * 0.09 + cos(angulo * 3.0) * 0.06
		var raio: float = 12.0 * escala * variacao
		contorno.append(centro + Vector2(cos(angulo), sin(angulo)) * raio)

	var fechado := contorno.duplicate()
	fechado.append(contorno[0])

	draw_colored_polygon(contorno, Color("#d9c18a"))
	draw_polyline(fechado, Color("#795c36"), 2.0, true)

	# Vegetação central
	var vegetacao := contorno.duplicate()

	for i in range(vegetacao.size()):
		vegetacao[i] = centro + (vegetacao[i] - centro) * 0.78

	draw_colored_polygon(vegetacao, Color("#72965c"))

	# Caminho de exploração
	var caminho := PackedVector2Array([
		centro + Vector2(-25, 15),
		centro + Vector2(-10, 5),
		centro + Vector2(3, 12),
		centro + Vector2(16, -5),
		centro + Vector2(23, -16)
	])

	draw_polyline(caminho, Color("#d9bd83"), 5.0, true)

	# Palmeiras
	var palmeiras: Array[Vector2] = [
		Vector2(-23, -12),
		Vector2(20, -19),
		Vector2(-17, 22),
		Vector2(22, 17),
		Vector2(0, -25)
	]

	for p in palmeiras:
		var c: Vector2 = centro + p
		draw_line(c, c + Vector2(2, -9), Color("#704629"), 3.0)
		draw_circle(c + Vector2(0, -10), 5.0, Color("#285c39"))
		draw_circle(c + Vector2(-4, -11), 3.5, Color("#39784a"))
		draw_circle(c + Vector2(4, -13), 3.5, Color("#39784a"))

	# Pedras
	draw_circle(centro + Vector2(-25, 3), 3.0, Color("#77776b"))
	draw_circle(centro + Vector2(27, 5), 3.5, Color("#77776b"))

	# X vermelho: tesouro
	var alvo: Vector2 = centro + Vector2(
		float(tesouro.x - 12),
		float(tesouro.y - 12)
	) * escala

	draw_line(alvo + Vector2(-7, -7), alvo + Vector2(7, 7), Color("#a71920"), 4.5)
	draw_line(alvo + Vector2(7, -7), alvo + Vector2(-7, 7), Color("#a71920"), 4.5)

	# Pato amarelo
	if mostrar_pato:
		var pato_ponto: Vector2 = centro + Vector2(
			float(pato.x - 12),
			float(pato.y - 12)
		) * escala

		draw_circle(pato_ponto, 6.0, Color("#fff0a1"))
		draw_circle(pato_ponto, 3.8, Color("#e9b82e"))
		draw_circle(pato_ponto + Vector2(2, -2), 1.2, Color("#30251a"))

	# Jogador: ponto branco com contorno escuro
	var jogador_ponto: Vector2 = centro + Vector2(
		float(jogador.x - 12),
		float(jogador.y - 12)
	) * escala

	draw_circle(jogador_ponto, 7.0, Color("#183b43"))
	draw_circle(jogador_ponto, 4.5, Color.WHITE)

	# Bússola
	var norte := Vector2(interior.end.x - 15, interior.position.y + 17)
	draw_circle(norte, 11.0, Color("#f1dfb5"))

	draw_colored_polygon(PackedVector2Array([
		norte + Vector2(0, -8),
		norte + Vector2(-4, 4),
		norte,
		norte + Vector2(4, 4)
	]), Color("#a92328"))

	draw_string(
		ThemeDB.fallback_font,
		norte + Vector2(-3, 17),
		"N",
		HORIZONTAL_ALIGNMENT_CENTER,
		-1,
		12,
		Color("#382b20")
	)
