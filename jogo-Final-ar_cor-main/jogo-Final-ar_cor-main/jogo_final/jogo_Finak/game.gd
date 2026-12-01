extends Node
# Autoload "Game": guarda pontos, vidas e rodada,
# troca de cena com fade e contém os helpers visuais.

const RODADAS_POR_FASE := 3
const VIDAS_INICIAIS := 6 # 6 metades = 3 corações

const FASES := [
	{
		"nome": "Ilha da Caveira",
		"texto": "Aqui o pirata só entende os pontos cardeais: Norte, Sul, Leste e Oeste.",
		"cardeais": true,
		"pistas": 6,
	},
	{
		"nome": "Ilha do Vulcão",
		"texto": "Agora entram as direções colaterais: Nordeste, Sudeste, Sudoeste e Noroeste. Cuidado com as lagoas!",
		"cardeais": false,
		"pistas": 8,
	},
]

const NOMES := [
	"Norte", "Nordeste", "Leste", "Sudeste",
	"Sul", "Sudoeste", "Oeste", "Noroeste"
]

const SIGLAS := [
	"N", "NE", "L", "SE", "S", "SO", "O", "NO"
]

const VETORES: Array[Vector2i] = [
	Vector2i(0, -1),
	Vector2i(1, -1),
	Vector2i(1, 0),
	Vector2i(1, 1),
	Vector2i(0, 1),
	Vector2i(-1, 1),
	Vector2i(-1, 0),
	Vector2i(-1, -1),
]

var pontos := 0
var vidas := VIDAS_INICIAIS
var fase := 1
var rodada := 1
var venceu := false

var _fade: ColorRect
var _trocando := false


func _ready() -> void:
	var camada := CanvasLayer.new()
	camada.layer = 100
	add_child(camada)

	_fade = ColorRect.new()
	_fade.color = Color("0d2233")
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.modulate.a = 0.0
	camada.add_child(_fade)


func novo_jogo() -> void:
	pontos = 0
	vidas = VIDAS_INICIAIS
	fase = 1
	rodada = 1
	venceu = false


# Transição entre cenas: fade out -> troca -> fade in.
func ir_para(caminho: String) -> void:
	if _trocando:
		return

	_trocando = true
	_fade.mouse_filter = Control.MOUSE_FILTER_STOP

	var t := create_tween()
	t.tween_property(_fade, "modulate:a", 1.0, 0.25)
	await t.finished

	get_tree().change_scene_to_file(caminho)
	await get_tree().process_frame

	var t2 := create_tween()
	t2.tween_property(_fade, "modulate:a", 0.0, 0.25)
	await t2.finished

	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_trocando = false


# ---------- helpers de visual ----------

func desenhar_fundo(ci: CanvasItem, tema: int = 0) -> void:
	var s: Vector2 = ci.get_rect().size

	var topo := Color("2a8aa6")
	var base := Color("14506b")

	if tema == 1:
		topo = Color("c9774a")
		base = Color("1b3a55")

	ci.draw_polygon(
		PackedVector2Array([
			Vector2(0, 0),
			Vector2(s.x, 0),
			Vector2(s.x, s.y),
			Vector2(0, s.y)
		]),
		PackedColorArray([topo, topo, base, base])
	)

	var linha := 0
	var y := 40.0

	while y < s.y:
		var x := 30.0 + (linha % 2) * 60.0

		while x < s.x:
			ci.draw_arc(
				Vector2(x, y),
				14.0,
				PI * 0.15,
				PI * 0.85,
				8,
				Color(1, 1, 1, 0.07),
				2.0
			)

			x += 120.0

		y += 70.0
		linha += 1


func desenhar_rosa(
	ci: CanvasItem,
	centro: Vector2,
	raio: float,
	todas := false
) -> void:
	var fonte := ThemeDB.fallback_font

	ci.draw_circle(
		centro,
		raio * 1.05,
		Color(0.96, 0.9, 0.7, 0.92)
	)

	ci.draw_arc(
		centro,
		raio * 1.05,
		0.0,
		TAU,
		48,
		Color("5a3a1c"),
		2.0
	)

	for i in 8:
		var ang := i * PI / 4.0 - PI / 2.0
		var comp := raio if i % 2 == 0 else raio * 0.6
		var cor := Color("c0392b") if i % 2 == 0 else Color("5a3a1c")

		var ponta := centro + Vector2(
			cos(ang),
			sin(ang)
		) * comp

		var l1 := centro + Vector2(
			cos(ang + PI / 2.0),
			sin(ang + PI / 2.0)
		) * raio * 0.16

		var l2 := centro + Vector2(
			cos(ang - PI / 2.0),
			sin(ang - PI / 2.0)
		) * raio * 0.16

		ci.draw_colored_polygon(
			PackedVector2Array([ponta, l1, l2]),
			cor
		)

	if todas:
		var tam := int(raio * 0.16)

		for i in 8:
			var ang := i * PI / 4.0 - PI / 2.0

			var p := centro + Vector2(
				cos(ang),
				sin(ang)
			) * raio * 1.3

			ci.draw_string(
				fonte,
				Vector2(p.x - 50.0, p.y + tam * 0.35),
				SIGLAS[i],
				HORIZONTAL_ALIGNMENT_CENTER,
				100.0,
				tam,
				Color("f3e3b3")
			)
	else:
		ci.draw_string(
			fonte,
			Vector2(centro.x - 50.0, centro.y - raio * 1.1 - 3.0),
			"N",
			HORIZONTAL_ALIGNMENT_CENTER,
			100.0,
			14,
			Color("f3e3b3")
		)


func caixa(
	cor: Color,
	raio: int,
	mv: int,
	mh: int = -1
) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()

	s.bg_color = cor
	s.set_corner_radius_all(raio)

	if mh < 0:
		mh = mv

	s.content_margin_top = mv
	s.content_margin_bottom = mv
	s.content_margin_left = mh
	s.content_margin_right = mh

	return s


func rotulo(texto: String, tam: int, cor: Color) -> Label:
	var l := Label.new()

	l.text = texto
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", cor)

	return l


func estilo_botao(
	b: Button,
	cor: Color = Color("e8b93c"),
	texto: Color = Color("2b1b0e")
) -> void:
	b.add_theme_stylebox_override(
		"normal",
		caixa(cor, 10, 8, 16)
	)

	b.add_theme_stylebox_override(
		"hover",
		caixa(cor.lightened(0.18), 10, 8, 16)
	)

	b.add_theme_stylebox_override(
		"pressed",
		caixa(cor.darkened(0.2), 10, 8, 16)
	)

	b.add_theme_stylebox_override(
		"disabled",
		caixa(cor.darkened(0.45), 10, 8, 16)
	)

	var foco := caixa(Color(0, 0, 0, 0), 10, 8, 16)
	foco.set_border_width_all(2)
	foco.border_color = Color(1, 1, 1, 0.7)

	b.add_theme_stylebox_override("focus", foco)

	for nome in [
		"font_color",
		"font_hover_color",
		"font_pressed_color",
		"font_focus_color"
	]:
		b.add_theme_color_override(nome, texto)

	b.add_theme_color_override(
		"font_disabled_color",
		texto.darkened(0.2) * Color(1, 1, 1, 0.6)
	)
