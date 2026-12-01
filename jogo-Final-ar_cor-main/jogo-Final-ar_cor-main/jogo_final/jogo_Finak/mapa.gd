extends Control
class_name Mapa

## Mundo aberto 2D: a lógica continua usando coordenadas,
## mas o personagem anda livremente em pixels e a câmera acompanha.

signal jogador_mudou(celula: Vector2i)

const GRADE := 25
const CENTRO := Vector2i(12, 12)
const TAM_CELULA := 96.0
const VELOCIDADE := 245.0
const VELOCIDADE_PATO := 455.0
const RAIO_ILHA := 11.65

var fase := 1
var buracos: Array[Vector2i] = []
var bau_visivel := false
var jogador := CENTRO
var personagem: Marker2D
var posicao_mundo := Vector2((CENTRO.x + 0.5) * TAM_CELULA, (CENTRO.y + 0.5) * TAM_CELULA)
var camera_mundo := posicao_mundo
var tesouro := Vector2i(-1, -1)
var _ultima_celula := CENTRO
var _tempo := 0.0
var pato_posicao := Vector2(-1000, -1000)
var pato_visivel := false
var montado_no_pato := false

# Guardião que protege o baú.
var inimigo_visivel := false
var inimigo_posicao := Vector2(-1000, -1000)
var inimigo_vida := 4

# Temporizadores das animações.
var _tempo_dano_jogador := 0.0
var _tempo_ataque_inimigo := 0.0
var _tempo_dano_inimigo := 0.0
var _tempo_ataque_jogador := 0.0

var _direcao_ataque := Vector2.LEFT

var _arvores := [
	Vector2i(3,3), Vector2i(7,3), Vector2i(19,3),
	Vector2i(22,7), Vector2i(3,18), Vector2i(7,22),
	Vector2i(18,21), Vector2i(22,17), Vector2i(5,10),
	Vector2i(17,6), Vector2i(10,20), Vector2i(14,4),
	Vector2i(20,13), Vector2i(4,14), Vector2i(15,16),
	Vector2i(9,8), Vector2i(18,9)
]

var _pedras := [
	Vector2i(10,5), Vector2i(15,18), Vector2i(4,14),
	Vector2i(20,12), Vector2i(8,16), Vector2i(17,4),
	Vector2i(5,6), Vector2i(19,18)
]


func _ready() -> void:
	custom_minimum_size = Vector2(660, 660)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	personagem = get_node_or_null("Personagem1") as Marker2D

	if personagem:
		personagem.scale = Vector2(1.45, 1.45)

	_atualizar_personagem()


func _process(delta: float) -> void:
	_tempo += delta

	camera_mundo = camera_mundo.lerp(
		posicao_mundo,
		minf(1.0, delta * 7.0)
	)

	# Atualiza os temporizadores das animações.
	_tempo_dano_jogador = maxf(0.0, _tempo_dano_jogador - delta)
	_tempo_ataque_inimigo = maxf(0.0, _tempo_ataque_inimigo - delta)
	_tempo_dano_inimigo = maxf(0.0, _tempo_dano_inimigo - delta)
	_tempo_ataque_jogador = maxf(0.0, _tempo_ataque_jogador - delta)

	# Personagem pisca em vermelho quando recebe dano.
	if personagem != null:
		if _tempo_dano_jogador > 0.0:
			if int(_tempo * 18.0) % 2 == 0:
				personagem.modulate = Color("ff3333")
			else:
				personagem.modulate = Color.WHITE
		else:
			personagem.modulate = Color.WHITE

	_atualizar_personagem()
	queue_redraw()


# ============================================================
# ANIMAÇÕES DE COMBATE
# ============================================================

func animar_dano_jogador() -> void:
	_tempo_dano_jogador = 0.65
	queue_redraw()


func animar_ataque_inimigo() -> void:
	_tempo_ataque_inimigo = 0.38

	_direcao_ataque = (
		posicao_mundo - inimigo_posicao
	).normalized()

	queue_redraw()


func animar_dano_inimigo() -> void:
	_tempo_dano_inimigo = 0.35
	queue_redraw()


func animar_ataque_jogador() -> void:
	_tempo_ataque_jogador = 0.28
	queue_redraw()


# ============================================================
# MOVIMENTAÇÃO E POSIÇÃO
# ============================================================

func terra(c: Vector2i) -> bool:
	if c.x < 0 or c.y < 0 or c.x >= GRADE or c.y >= GRADE:
		return false

	var centro := Vector2(12.5, 12.5)
	return Vector2(c).distance_to(centro) <= RAIO_ILHA


func definir_pato(c: Vector2i) -> void:
	pato_posicao = _centro_celula(c)
	pato_visivel = true
	montado_no_pato = false
	_atualizar_personagem()
	queue_redraw()


func perto_do_pato() -> bool:
	if not pato_visivel or montado_no_pato:
		return false

	return posicao_mundo.distance_to(pato_posicao) <= 105.0


func distancia_pato() -> float:
	return posicao_mundo.distance_to(pato_posicao)


func alternar_montaria(montar: bool) -> void:
	montado_no_pato = montar
	_atualizar_personagem()
	queue_redraw()


func resetar() -> void:
	jogador = CENTRO
	_ultima_celula = CENTRO
	posicao_mundo = _centro_celula(CENTRO)
	camera_mundo = posicao_mundo
	bau_visivel = false
	remover_inimigo()
	_atualizar_personagem()
	queue_redraw()


func set_tesouro(c: Vector2i) -> void:
	tesouro = c
	queue_redraw()


func mostrar_inimigo(c: Vector2i, vida: int = 4) -> void:
	var centro_bau := _centro_celula(c)
	var direcao_spawn := (posicao_mundo - centro_bau).normalized()

	if direcao_spawn.length_squared() < 0.01:
		direcao_spawn = Vector2.RIGHT

	inimigo_posicao = posicao_mundo + direcao_spawn * 190.0
	inimigo_vida = vida
	inimigo_visivel = true

	_tempo_ataque_inimigo = 0.0
	_tempo_dano_inimigo = 0.0

	queue_redraw()


func atualizar_vida_inimigo(vida: int) -> void:
	inimigo_vida = vida
	queue_redraw()


func perseguir_jogador(pos_jogador: Vector2, delta: float) -> bool:
	if not inimigo_visivel:
		return false

	var distancia := inimigo_posicao.distance_to(pos_jogador)

	if distancia > 52.0:
		inimigo_posicao = inimigo_posicao.move_toward(
			pos_jogador,
			285.0 * delta
		)
		queue_redraw()

	return inimigo_posicao.distance_to(pos_jogador) <= 82.0


func remover_inimigo() -> void:
	inimigo_visivel = false
	inimigo_vida = 4
	_tempo_ataque_inimigo = 0.0
	_tempo_dano_inimigo = 0.0
	queue_redraw()


func mover_para(c: Vector2i) -> void:
	if not terra(c):
		return

	var anterior := jogador

	jogador = c
	_ultima_celula = c
	posicao_mundo = _centro_celula(c)

	if personagem and personagem.has_method("animar_movimento"):
		personagem.animar_movimento(
			float(c.x - anterior.x)
			if c.x != anterior.x
			else float(anterior.y - c.y)
		)

	_atualizar_personagem()
	queue_redraw()


func mover_livre(direcao: Vector2, delta: float) -> void:
	if direcao.length_squared() < 0.01:
		return

	var velocidade_atual := VELOCIDADE_PATO if montado_no_pato else VELOCIDADE
	var movimento := direcao.normalized() * velocidade_atual * delta
	var tentativa := posicao_mundo + movimento

	var centro := Vector2(12.5, 12.5) * TAM_CELULA
	var limite := RAIO_ILHA * TAM_CELULA - 22.0
	var deslocamento := tentativa - centro

	if deslocamento.length() > limite:
		tentativa = centro + deslocamento.normalized() * limite

	var celula_tentativa := Vector2i(
		floori(tentativa.x / TAM_CELULA),
		floori(tentativa.y / TAM_CELULA)
	)

	if not terra(celula_tentativa):
		return

	posicao_mundo = tentativa

	if personagem and personagem.has_method("animar_movimento"):
		if absf(direcao.x) > 0.05:
			personagem.set("direcao", signf(direcao.x))

		personagem.set("passo", 1.0)

	var nova := _celula_atual()

	if nova != _ultima_celula and terra(nova):
		jogador = nova
		_ultima_celula = nova
		jogador_mudou.emit(nova)

	queue_redraw()


func _centro_celula(c: Vector2i) -> Vector2:
	return (Vector2(c) + Vector2(0.5, 0.5)) * TAM_CELULA


func _celula_atual() -> Vector2i:
	return Vector2i(
		floori(posicao_mundo.x / TAM_CELULA),
		floori(posicao_mundo.y / TAM_CELULA)
	)


func _tela(p: Vector2) -> Vector2:
	return p - camera_mundo + size * 0.5


func _atualizar_personagem() -> void:
	if personagem == null:
		return

	personagem.position = _tela(posicao_mundo) + (
		Vector2(0, -22) if montado_no_pato else Vector2.ZERO
	)

	personagem.queue_redraw()


# ============================================================
# DESENHO PRINCIPAL
# ============================================================

func _poligono_ilha(
	raio: float,
	irregularidade: float,
	centro: Vector2
) -> PackedVector2Array:

	var pontos := PackedVector2Array()

	for i in 96:
		var a := TAU * float(i) / 96.0

		var ondulacao := (
			1.0
			+ sin(a * 5.0 + 0.8) * irregularidade
			+ cos(a * 9.0) * irregularidade * 0.35
		)

		pontos.append(
			_tela(
				centro + Vector2(cos(a), sin(a)) * raio * ondulacao
			)
		)

	return pontos


func _draw() -> void:
	var mar := Color("17617b") if fase == 1 else Color("352f42")
	draw_rect(Rect2(Vector2.ZERO, size), mar, true)

	# Ondas do oceano.
	for i in 18:
		for j in 4:
			var p := Vector2(
				float(i) * 115.0 + float(j % 2) * 48.0,
				fposmod(
					float(i * 53 + j * 91) + _tempo * 9.0,
					size.y + 30.0
				)
			)

			var cor_onda := (
				Color(0.65, 0.88, 0.92, 0.20)
				if fase == 1
				else Color(0.95, 0.48, 0.20, 0.18)
			)

			draw_arc(p, 13.0, 0.15, 2.8, 12, cor_onda, 2.0)

	var centro_mundo := Vector2(12.5, 12.5) * TAM_CELULA

	if fase == 1:
		_desenhar_ilha_tropical(centro_mundo)
	else:
		_desenhar_ilha_vulcao(centro_mundo)

	# Pato.
	if pato_visivel:
		var pato_tela := _tela(
			posicao_mundo if montado_no_pato else pato_posicao
		)
		_desenhar_pato(pato_tela, montado_no_pato)

	# Marca escondida do tesouro.
	if tesouro != Vector2i(-1, -1) and terra(tesouro):
		var centro_tesouro := _centro_celula(tesouro)

		if posicao_mundo.distance_to(centro_tesouro) <= TAM_CELULA * 2.0:
			var alvo := _tela(centro_tesouro)

			draw_line(
				alvo + Vector2(-5, -5),
				alvo + Vector2(5, 5),
				Color(0.28, 0.18, 0.12, 0.48),
				3.0,
				true
			)

			draw_line(
				alvo + Vector2(5, -5),
				alvo + Vector2(-5, 5),
				Color(0.28, 0.18, 0.12, 0.48),
				3.0,
				true
			)

	# Guardião.
	if inimigo_visivel:
		_desenhar_inimigo(_tela(inimigo_posicao) + Vector2(0, -48))

	# Efeito visual do ataque do jogador.
	if _tempo_ataque_jogador > 0.0:
		var centro_jogador := _tela(posicao_mundo)
		var progresso := 1.0 - (_tempo_ataque_jogador / 0.28)
		var raio := 25.0 + progresso * 32.0

		draw_arc(
			centro_jogador,
			raio,
			-1.1,
			1.1,
			20,
			Color("fff0a0"),
			5.0
		)

	# Coordenadas nas bordas.
	var fonte := ThemeDB.fallback_font

	for i in range(0, GRADE, 4):
		var px := _tela(
			Vector2((i + 0.5) * TAM_CELULA, 1.2 * TAM_CELULA)
		)

		if px.x > 20 and px.x < size.x - 20:
			draw_string(
				fonte,
				px,
				str(i - CENTRO.x),
				HORIZONTAL_ALIGNMENT_CENTER,
				42.0,
				13,
				Color("fff0c9", 0.8)
			)

	# Buracos.
	for buraco in buracos:
		var p := _tela(_centro_celula(buraco))
		draw_circle(p, 13.0, Color("4a2c1b"))
		draw_arc(p, 13.0, 0.0, TAU, 20, Color("d1a36b"), 3.0)

	# Baú.
	if bau_visivel:
		var p := _tela(_centro_celula(jogador))

		draw_rect(
			Rect2(p + Vector2(-19, -11), Vector2(38, 25)),
			Color("965222"),
			true,
			5.0
		)

		draw_rect(
			Rect2(p + Vector2(-19, -11), Vector2(38, 10)),
			Color("e8b744"),
			true,
			4.0
		)

		draw_circle(p, 35.0, Color("ffe36b", 0.25))


# ============================================================
# FASE 1 - ILHA DA CAVEIRA
# ============================================================

func _desenhar_ilha_tropical(centro: Vector2) -> void:
	draw_colored_polygon(
		_poligono_ilha(RAIO_ILHA * TAM_CELULA, 0.045, centro),
		Color("d8bd7c")
	)

	draw_colored_polygon(
		_poligono_ilha(RAIO_ILHA * TAM_CELULA - 43.0, 0.038, centro),
		Color("6d9c50")
	)

	draw_colored_polygon(
		_poligono_ilha(RAIO_ILHA * TAM_CELULA - 75.0, 0.025, centro),
		Color("78a957")
	)

	# Trilhas.
	for trecho in 3:
		var anterior := Vector2.ZERO

		for i in 45:
			var t := float(i) / 44.0

			var p_mundo := Vector2(
				(2.0 + t * 20.0) * TAM_CELULA,
				(7.0 + trecho * 5.2 + sin(t * 8.0 + trecho) * 1.35) * TAM_CELULA
			)

			var p := _tela(p_mundo)

			if i > 0:
				draw_line(anterior, p, Color("b58a55"), 25.0, true)
				draw_line(anterior, p, Color("d5b77e"), 16.0, true)

			anterior = p

	# Árvores.
	for a in _arvores:
		var p := _tela(_centro_celula(a))

		draw_ellipse_sombra(p + Vector2(5, 15), 23.0, 9.0)

		draw_line(
			p + Vector2(0, 12),
			p + Vector2(3, -13),
			Color("79502d"),
			10.0
		)

		draw_circle(p + Vector2(-14, -16), 22.0, Color("286b43"))
		draw_circle(p + Vector2(12, -21), 25.0, Color("347b48"))
		draw_circle(p + Vector2(0, -34), 21.0, Color("43894d"))
		draw_circle(p + Vector2(-7, -30), 8.0, Color(0.62, 0.79, 0.39, 0.55))

	# Pedras.
	for a in _pedras:
		var p := _tela(_centro_celula(a))

		draw_colored_polygon(
			PackedVector2Array([
				p + Vector2(-18, 8),
				p + Vector2(-12, -9),
				p + Vector2(3, -17),
				p + Vector2(19, -5),
				p + Vector2(22, 9)
			]),
			Color("89938d")
		)

		draw_line(
			p + Vector2(-9, -5),
			p + Vector2(2, -13),
			Color("c2c9bd"),
			3.0
		)


# ============================================================
# FASE 2 - ILHA DO VULCÃO
# ============================================================

func _desenhar_ilha_vulcao(centro: Vector2) -> void:
	draw_colored_polygon(
		_poligono_ilha(RAIO_ILHA * TAM_CELULA, 0.055, centro),
		Color("665b55")
	)

	draw_colored_polygon(
		_poligono_ilha(RAIO_ILHA * TAM_CELULA - 35.0, 0.045, centro),
		Color("302f35")
	)

	draw_colored_polygon(
		_poligono_ilha(RAIO_ILHA * TAM_CELULA - 90.0, 0.035, centro),
		Color("403b3a")
	)

	# Cinzas.
	for i in 22:
		var x := float((i * 37) % 22 + 2) * TAM_CELULA
		var y := float((i * 53) % 22 + 2) * TAM_CELULA
		var p := _tela(Vector2(x, y))

		draw_circle(
			p,
			float(18 + (i % 4) * 8),
			Color(0.62, 0.53, 0.48, 0.13)
		)

	# Rios de lava.
	_desenhar_rio_lava(
		Vector2(12.5, 9.0) * TAM_CELULA,
		Vector2(9.0, 12.0) * TAM_CELULA,
		Vector2(7.0, 16.0) * TAM_CELULA
	)

	_desenhar_rio_lava(
		Vector2(12.5, 9.0) * TAM_CELULA,
		Vector2(15.0, 12.0) * TAM_CELULA,
		Vector2(18.0, 17.0) * TAM_CELULA
	)

	_desenhar_rio_lava(
		Vector2(7.0, 14.0) * TAM_CELULA,
		Vector2(5.0, 16.0) * TAM_CELULA,
		Vector2(7.0, 19.0) * TAM_CELULA
	)

	_desenhar_vulcao(centro + Vector2(0, -105))

	# Rochas.
	var rochas := [
		Vector2i(4, 5), Vector2i(7, 8), Vector2i(19, 5),
		Vector2i(21, 10), Vector2i(4, 17), Vector2i(8, 21),
		Vector2i(18, 20), Vector2i(21, 16), Vector2i(6, 12),
		Vector2i(17, 7), Vector2i(10, 20), Vector2i(15, 4),
		Vector2i(20, 13), Vector2i(3, 11)
	]

	for i in rochas.size():
		var p := _tela(_centro_celula(rochas[i]))
		_desenhar_rocha_volcanica(p, 1.0 + float(i % 3) * 0.25)

	# Rachaduras.
	for i in 10:
		var x := float((i * 43) % 20 + 2) * TAM_CELULA
		var y := float((i * 29) % 20 + 2) * TAM_CELULA
		var p := _tela(Vector2(x, y))

		draw_line(
			p + Vector2(-15, -5),
			p + Vector2(0, 5),
			Color("171719"),
			4.0
		)

		draw_line(
			p + Vector2(0, 5),
			p + Vector2(13, -9),
			Color("171719"),
			4.0
		)

	# Fumaça.
	var fumaca := _tela(centro + Vector2(0, -430))

	for i in 5:
		var deslocamento := Vector2(
			sin(_tempo * 0.8 + float(i)) * 13.0,
			-float(i) * 17.0
		)

		draw_circle(
			fumaca + deslocamento,
			18.0 + float(i) * 3.0,
			Color(0.22, 0.20, 0.21, 0.28)
		)


# ============================================================
# VULCÃO
# ============================================================

func _desenhar_vulcao(centro: Vector2) -> void:
	var c := _tela(centro)

	draw_ellipse_sombra(c + Vector2(0, 145), 245.0, 55.0)

	var montanha := PackedVector2Array([
		c + Vector2(-270, 145),
		c + Vector2(-220, 45),
		c + Vector2(-165, -70),
		c + Vector2(-110, -185),
		c + Vector2(-48, -280),
		c + Vector2(0, -320),
		c + Vector2(55, -275),
		c + Vector2(115, -170),
		c + Vector2(180, -40),
		c + Vector2(235, 75),
		c + Vector2(270, 145)
	])

	draw_colored_polygon(montanha, Color("211f24"))

	draw_colored_polygon(
		PackedVector2Array([
			c + Vector2(-165, -70),
			c + Vector2(-110, -185),
			c + Vector2(-48, -280),
			c + Vector2(0, -320),
			c + Vector2(-12, -175),
			c + Vector2(-70, -55),
			c + Vector2(-110, 95)
		]),
		Color("49403e")
	)

	draw_colored_polygon(
		PackedVector2Array([
			c + Vector2(0, -320),
			c + Vector2(55, -275),
			c + Vector2(115, -170),
			c + Vector2(180, -40),
			c + Vector2(235, 75),
			c + Vector2(270, 145),
			c + Vector2(80, 145),
			c + Vector2(25, -30)
		]),
		Color("302b2d")
	)

	draw_colored_polygon(
		_elipse_pontos(c + Vector2(0, -295), 78.0, 25.0),
		Color("171619")
	)

	draw_colored_polygon(
		_elipse_pontos(c + Vector2(0, -291), 47.0, 12.0),
		Color("e94b16")
	)

	draw_colored_polygon(
		_elipse_pontos(c + Vector2(0, -292), 25.0, 6.0),
		Color("ffb52e")
	)

	draw_circle(
		c + Vector2(0, -292),
		62.0,
		Color(1.0, 0.25, 0.03, 0.10)
	)

	_desenhar_rio_lava(
		centro + Vector2(-10, -245),
		centro + Vector2(-90, -100),
		centro + Vector2(-190, 95)
	)

	_desenhar_rio_lava(
		centro + Vector2(20, -245),
		centro + Vector2(90, -100),
		centro + Vector2(185, 100)
	)


# ============================================================
# RIOS DE LAVA
# ============================================================

func _desenhar_rio_lava(
	inicio: Vector2,
	meio: Vector2,
	fim: Vector2
) -> void:
	var pontos := PackedVector2Array()

	for i in 31:
		var t := float(i) / 30.0
		var u := 1.0 - t

		var p := (
			inicio * u * u
			+ meio * 2.0 * u * t
			+ fim * t * t
		)

		pontos.append(_tela(p))

	draw_polyline(pontos, Color("171316"), 23.0, true)
	draw_polyline(pontos, Color("e64a16"), 13.0, true)
	draw_polyline(pontos, Color("ffae32"), 4.0, true)


# ============================================================
# ROCHAS VULCÂNICAS
# ============================================================

func _desenhar_rocha_volcanica(p: Vector2, escala: float) -> void:
	var rocha := PackedVector2Array([
		p + Vector2(-22, 10) * escala,
		p + Vector2(-18, -12) * escala,
		p + Vector2(-5, -27) * escala,
		p + Vector2(12, -20) * escala,
		p + Vector2(24, 2) * escala,
		p + Vector2(19, 15) * escala
	])

	draw_colored_polygon(rocha, Color("211f21"))

	draw_colored_polygon(
		PackedVector2Array([
			p + Vector2(-18, -12) * escala,
			p + Vector2(-5, -27) * escala,
			p + Vector2(12, -20) * escala,
			p + Vector2(1, -5) * escala
		]),
		Color("625650")
	)

	draw_line(
		p + Vector2(-12, -7) * escala,
		p + Vector2(-3, -20) * escala,
		Color("89766b"),
		3.0 * escala
	)


# ============================================================
# FORMAS AUXILIARES
# ============================================================

func _elipse_pontos(
	centro: Vector2,
	rx: float,
	ry: float
) -> PackedVector2Array:
	var pontos := PackedVector2Array()

	for i in 48:
		var a := TAU * float(i) / 48.0

		pontos.append(
			centro + Vector2(
				cos(a) * rx,
				sin(a) * ry
			)
		)

	return pontos


# ============================================================
# GUARDIÃO DO BAÚ COM ANIMAÇÃO
# ============================================================

func _desenhar_inimigo(c: Vector2) -> void:
	var pulso := sin(_tempo * 5.0) * 2.0
	var p := c + Vector2(0, pulso)

	# O guardião avança durante o golpe.
	if _tempo_ataque_inimigo > 0.0:
		var progresso := 1.0 - (_tempo_ataque_inimigo / 0.38)
		var avancar := sin(progresso * PI) * 13.0
		p += _direcao_ataque * avancar

	# Pisca em vermelho quando recebe dano.
	var cor_corpo := Color("46302c")

	if _tempo_dano_inimigo > 0.0:
		if int(_tempo * 25.0) % 2 == 0:
			cor_corpo = Color("ff2929")

	# Sombra e corpo.
	draw_circle(p + Vector2(0, 15), 27.0, Color(0.0, 0.0, 0.0, 0.28))
	draw_circle(p, 23.0, cor_corpo)
	draw_circle(p + Vector2(0, -18), 17.0, Color("705044"))

	draw_arc(
		p + Vector2(0, -4),
		22.0,
		PI,
		TAU,
		24,
		Color("241b20"),
		5.0
	)

	# Chapéu.
	draw_colored_polygon(
		PackedVector2Array([
			p + Vector2(-25, -22),
			p + Vector2(-15, -38),
			p + Vector2(12, -38),
			p + Vector2(25, -22)
		]),
		Color("211c20")
	)

	draw_line(
		p + Vector2(-28, -21),
		p + Vector2(28, -21),
		Color("171518"),
		5.0
	)

	# Olhos.
	draw_circle(p + Vector2(-7, -18), 3.5, Color("ff3b32"))
	draw_circle(p + Vector2(8, -18), 3.5, Color("ff3b32"))
	draw_line(p + Vector2(-7, -5), p + Vector2(8, -5), Color("211719"), 3.0)

	# Braço esquerdo.
	draw_line(
		p + Vector2(-16, 2),
		p + Vector2(-31, 15),
		Color("705044"),
		8.0
	)

	# Espada: faz um arco durante a animação de ataque.
	var espada_inicio := p + Vector2(16, 2)
	var espada_fim := p + Vector2(42, -34)

	if _tempo_ataque_inimigo > 0.0:
		var progresso := 1.0 - (_tempo_ataque_inimigo / 0.38)
		var angulo := lerpf(-1.0, 1.7, progresso)
		var direcao := Vector2(cos(angulo), sin(angulo))

		espada_fim = espada_inicio + direcao * 48.0

		draw_arc(
			p + Vector2(18, -5),
			40.0,
			-1.0,
			1.8,
			20,
			Color(1.0, 0.85, 0.35, 0.9),
			4.0
		)

	draw_line(espada_inicio, espada_fim, Color("c9d0d1"), 5.0)

	draw_line(
		espada_inicio,
		espada_inicio + Vector2(-8, 9),
		Color("9a6b35"),
		5.0
	)

	# Barra de vida do inimigo.
	draw_rect(
		Rect2(p + Vector2(-24, -53), Vector2(48, 7)),
		Color("291b1b"),
		true
	)

	var largura := 48.0 * float(inimigo_vida) / 4.0

	if largura > 0.0:
		draw_rect(
			Rect2(p + Vector2(-24, -53), Vector2(largura, 7)),
			Color("d63b35"),
			true
		)


# ============================================================
# PATO
# ============================================================

func _desenhar_pato(c: Vector2, com_montador: bool) -> void:
	var pulinho := sin(_tempo * 5.0) * 2.0
	var p := c + Vector2(0, pulinho)

	draw_circle(
		p + Vector2(0, 13),
		25,
		Color(0.04, 0.08, 0.05, 0.20)
	)

	draw_circle(p + Vector2(0, 1), 22, Color("f2c83e"))
	draw_circle(p + Vector2(8, -20), 15, Color("ffe36a"))
	draw_circle(p + Vector2(-10, 2), 12, Color("e8b936"))

	draw_colored_polygon(
		PackedVector2Array([
			p + Vector2(19, -22),
			p + Vector2(35, -17),
			p + Vector2(19, -12)
		]),
		Color("ed8b25")
	)

	draw_circle(p + Vector2(13, -25), 2.5, Color("241b16"))
	draw_circle(p + Vector2(14, -26), 0.8, Color.WHITE)

	# Camiseta.
	draw_colored_polygon(
		PackedVector2Array([
			p + Vector2(-17, 2),
			p + Vector2(14, 2),
			p + Vector2(18, 17),
			p + Vector2(-15, 17)
		]),
		Color("f5f5f2")
	)

	draw_line(
		p + Vector2(-7, 4),
		p + Vector2(-6, 16),
		Color("171717"),
		5.0
	)

	draw_line(
		p + Vector2(5, 4),
		p + Vector2(7, 16),
		Color("171717"),
		5.0
	)

	draw_line(
		p + Vector2(-8, 21),
		p + Vector2(-11, 26),
		Color("e58a25"),
		4.0
	)

	draw_line(
		p + Vector2(8, 21),
		p + Vector2(11, 26),
		Color("e58a25"),
		4.0
	)

	if com_montador:
		draw_line(
			p + Vector2(-11, -2),
			p + Vector2(12, -2),
			Color("6b3e25"),
			4.0
		)


# ============================================================
# SOMBRA
# ============================================================

func draw_ellipse_sombra(
	centro: Vector2,
	rx: float,
	ry: float
) -> void:
	var pontos := PackedVector2Array()

	for i in 24:
		var a := TAU * float(i) / 24.0

		pontos.append(
			centro + Vector2(
				cos(a) * rx,
				sin(a) * ry
			)
		)

	draw_colored_polygon(
		pontos,
		Color(0.06, 0.12, 0.06, 0.22)
	)
