extends Control
# Tela principal: o aluno segue as dicas (botões ou W A S D) e depois cava.

const Mapa := preload("res://mapa.gd")
const Pato := preload("res://pato.gd")
const MiniMapaTesouro := preload("res://mapa_tesouro.gd")

var _mapa: Mapa
var _lbl_rodada: Label
var _lbl_pontos: Label
var _vidas: Control
var _barra_vida: Control
var _lbl_msg: Label
var _lbl_dica: Label
var _lbl_pistas: Array[Label] = []
var _botoes: Dictionary = {}
var _btn_cavar: Button
var _btn_reiniciar: Button
var _lbl_coord: Label

var _cfg: Dictionary
var _cardeais := false
var _pistas: Array = []
var _tesouro := Vector2i.ZERO
var _pos := Mapa.CENTRO
var _passos_dados := 0
var _tentativas := 0
var _ativo := false

var _pato_cel := Vector2i(-1, -1)
var _pato_achado := false
var _montado_pato := false
var _montar_apos_dica := false
var _pato_perto := false
var _dica_pato := ""

# Combate com o guardião de cada baú.
var _combate_ativo := false
var _inimigo_derrotado := false
var _inimigo_vida := 4
var _tempo_ataque_inimigo := 0.8

var _overlay: Control
var _mini_mapa: MapaTesouro
var _bussola: Control


func _draw() -> void:
	Game.desenhar_fundo(self, Game.fase - 1)


func _ready() -> void:
	_cfg = Game.FASES[Game.fase - 1]
	_cardeais = _cfg["cardeais"]

	var margem: MarginContainer = $Interface/Margem
	var raiz: VBoxContainer = $Interface/Margem/Layout
	var hud: PanelContainer = $Interface/Margem/Layout/HUD
	var area: HBoxContainer = $Interface/Margem/Layout/AreaPrincipal
	_mapa = $Interface/Margem/Layout/AreaPrincipal/Mapa as Mapa
	var painel_lateral: PanelContainer = $Interface/Margem/Layout/AreaPrincipal/ShadowBox
	var conteudo_lateral: VBoxContainer = $Interface/Margem/Layout/AreaPrincipal/ShadowBox/PainelLateral

	for lado in ["left", "right", "top", "bottom"]:
		margem.add_theme_constant_override("margin_" + lado, 18)

	raiz.add_theme_constant_override("separation", 12)
	area.add_theme_constant_override("separation", 20)

	_mapa.fase = Game.fase
	_mapa.custom_minimum_size = Vector2(660, 660)
	_mapa.jogador_mudou.connect(_ao_mudou_celula)

	_criar_topo(hud)
	_criar_painel_direito(conteudo_lateral, painel_lateral)
	_configurar_interface_exploracao(margem, raiz, area, hud, painel_lateral)

	_nova_rodada()


func _dir_ok(d: int) -> bool:
	return (not _cardeais) or d % 2 == 0


# ---------- construção da interface ----------

func _criar_topo(painel: PanelContainer) -> void:
	painel.add_theme_stylebox_override("panel", Game.caixa(Color(0.05, 0.12, 0.2, 0.75), 12, 10, 18))

	var h := HBoxContainer.new()
	painel.add_child(h)

	_lbl_rodada = Game.rotulo("", 24, Color("f3e3b3"))
	_lbl_rodada.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(_lbl_rodada)

	_lbl_pontos = Game.rotulo("", 24, Color("f3e3b3"))
	_lbl_pontos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_pontos.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h.add_child(_lbl_pontos)

	_vidas = Control.new()
	_vidas.custom_minimum_size = Vector2(132, 32)
	_vidas.draw.connect(_desenhar_vidas)
	h.add_child(_vidas)


func _criar_painel_direito(v: VBoxContainer, shadow_box: PanelContainer) -> void:
	var shadow_style := StyleBoxFlat.new()
	shadow_style.bg_color = Color(0.04, 0.12, 0.19, 0.94)
	shadow_style.set_corner_radius_all(18)
	shadow_style.shadow_color = Color(0, 0, 0, 0.42)
	shadow_style.shadow_size = 18
	shadow_style.shadow_offset = Vector2(5, 7)
	shadow_box.add_theme_stylebox_override("panel", shadow_style)

	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	v.add_theme_constant_override("separation", 14)

	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 12)
	v.add_child(linha)

	var perg := PanelContainer.new()
	perg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	perg.add_theme_stylebox_override("panel", Game.caixa(Color("f0deb0"), 14, 12, 10))

	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 2)
	perg.add_child(pv)

	var titulo := Game.rotulo("MAPA DA ILHA", 20, Color("5a3a1c"))
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pv.add_child(titulo)

	_mini_mapa = MiniMapaTesouro.new()
	_mini_mapa.custom_minimum_size = Vector2(220, 132)
	pv.add_child(_mini_mapa)

	for i in 8:
		var l := Game.rotulo("", 17, Color("5a3a1c"))
		pv.add_child(l)
		_lbl_pistas.append(l)

	_lbl_dica = Game.rotulo("", 15, Color("8a2f1c"))
	_lbl_dica.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_dica.custom_minimum_size = Vector2(260, 66)
	pv.add_child(_lbl_dica)

	linha.add_child(perg)

	var centro := CenterContainer.new()
	linha.add_child(centro)

	var grade := GridContainer.new()
	grade.columns = 3
	grade.add_theme_constant_override("h_separation", 8)
	grade.add_theme_constant_override("v_separation", 8)
	centro.add_child(grade)

	var ordem := [7, 0, 1, 6, -1, 2, 5, 4, 3]

	for d in ordem:
		var b := Button.new()
		b.custom_minimum_size = Vector2(80, 60)
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", 20)

		if d == -1:
			b.text = "Cavar"
			Game.estilo_botao(b, Color("e8b93c"))
			b.pressed.connect(_cavar)
			_btn_cavar = b
		else:
			b.text = Game.SIGLAS[d]
			Game.estilo_botao(b, Color("f0deb0"))
			b.pressed.connect(_andar.bind(d))
			_botoes[d] = b

			if not _dir_ok(d):
				b.modulate.a = 0.0
				b.mouse_filter = Control.MOUSE_FILTER_IGNORE

		grade.add_child(b)

	var coord_painel := PanelContainer.new()
	coord_painel.name = "PainelCoordenadas_ShadowBox"

	var coord_style := StyleBoxFlat.new()
	coord_style.bg_color = Color(0.04, 0.12, 0.19, 0.9)
	coord_style.set_corner_radius_all(14)
	coord_style.shadow_color = Color(0, 0, 0, 0.35)
	coord_style.shadow_size = 10
	coord_style.shadow_offset = Vector2(3, 4)
	coord_painel.add_theme_stylebox_override("panel", coord_style)

	var coord_v := VBoxContainer.new()
	coord_v.add_theme_constant_override("separation", 6)
	coord_painel.add_child(coord_v)

	var coord_titulo := Game.rotulo("SUA POSIÇÃO NO MAPA", 19, Color("f3c64a"))
	coord_titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	coord_v.add_child(coord_titulo)

	_lbl_coord = Game.rotulo("X: 0   |   Y: 0", 20, Color("f3e3b3"))
	_lbl_coord.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	coord_v.add_child(_lbl_coord)

	var coord_instrucao := Game.rotulo("As coordenadas mudam conforme você explora a ilha.", 13, Color("d7c49c"))
	coord_instrucao.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	coord_instrucao.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	coord_v.add_child(coord_instrucao)

	v.add_child(coord_painel)

	_lbl_msg = Game.rotulo("", 20, Color("f3e3b3"))
	_lbl_msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_msg.custom_minimum_size = Vector2(0, 56)
	v.add_child(_lbl_msg)

	var teclas := "W A S D: mover   |   E: pato   |   J: atacar   |   Espaço: cavar"

	if not _cardeais:
		teclas = "W A S D + Q F Z C: mover   |   E: pato   |   J: atacar   |   Espaço: cavar"

	var lbl_teclas := Game.rotulo(teclas, 16, Color("cfe3ea"))
	lbl_teclas.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(lbl_teclas)

	_btn_reiniciar = Button.new()
	_btn_reiniciar.text = "Recomeçar percurso"
	_btn_reiniciar.focus_mode = Control.FOCUS_NONE
	_btn_reiniciar.custom_minimum_size = Vector2(0, 44)
	_btn_reiniciar.add_theme_font_size_override("font_size", 18)
	Game.estilo_botao(_btn_reiniciar, Color("2c6580"), Color("f3e3b3"))
	_btn_reiniciar.pressed.connect(_ao_reiniciar)
	v.add_child(_btn_reiniciar)


func _configurar_interface_exploracao(margem: MarginContainer, raiz: VBoxContainer, area: HBoxContainer, hud: PanelContainer, painel_lateral: PanelContainer) -> void:
	hud.visible = false
	painel_lateral.visible = false

	for lado in ["left", "right", "top", "bottom"]:
		margem.add_theme_constant_override("margin_" + lado, 0)

	raiz.add_theme_constant_override("separation", 0)
	area.add_theme_constant_override("separation", 0)

	_mapa.custom_minimum_size = Vector2.ZERO
	_mapa.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mapa.size_flags_vertical = Control.SIZE_EXPAND_FILL

	if _mini_mapa.get_parent() != null:
		_mini_mapa.get_parent().remove_child(_mini_mapa)

	$Interface.add_child(_mini_mapa)
	_mini_mapa.name = "Minimapa"
	_mini_mapa.custom_minimum_size = Vector2(190, 190)
	_mini_mapa.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_mini_mapa.offset_left = -205.0
	_mini_mapa.offset_top = 16.0
	_mini_mapa.offset_right = -15.0
	_mini_mapa.offset_bottom = 206.0
	_mini_mapa.mouse_filter = Control.MOUSE_FILTER_IGNORE

	_bussola = Control.new()
	_bussola.name = "Bussola"
	_bussola.custom_minimum_size = Vector2(108, 108)
	_bussola.position = Vector2(16, 16)
	_bussola.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bussola.draw.connect(_desenhar_bussola)
	$Interface.add_child(_bussola)

	# Painel flutuante das coordenadas.
	var pai_coord := _lbl_coord.get_parent()
	if pai_coord != null:
		pai_coord.remove_child(_lbl_coord)

	var painel_coord := PanelContainer.new()
	painel_coord.name = "CoordenadasAtuais"
	painel_coord.set_anchors_preset(Control.PRESET_TOP_LEFT)
	painel_coord.offset_left = 16.0
	painel_coord.offset_top = 132.0
	painel_coord.offset_right = 190.0
	painel_coord.offset_bottom = 222.0

	var estilo_coord := StyleBoxFlat.new()
	estilo_coord.bg_color = Color(0.04, 0.12, 0.19, 0.9)
	estilo_coord.set_corner_radius_all(12)
	painel_coord.add_theme_stylebox_override("panel", estilo_coord)

	var caixa_coord := VBoxContainer.new()
	caixa_coord.add_theme_constant_override("separation", 2)
	painel_coord.add_child(caixa_coord)

	var titulo_coord := Game.rotulo("POSIÇÃO ATUAL", 13, Color("f3c64a"))
	titulo_coord.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caixa_coord.add_child(titulo_coord)

	_lbl_coord.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caixa_coord.add_child(_lbl_coord)

	var controles_coord := Game.rotulo("J: atacar  |  E: pato  |  Espaço: cavar", 10, Color("d7c49c"))
	controles_coord.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caixa_coord.add_child(controles_coord)

	$Interface.add_child(painel_coord)

	# Barra de vida fixa na tela durante a exploração.
	_barra_vida = Control.new()
	_barra_vida.name = "BarraDeVida"
	_barra_vida.custom_minimum_size = Vector2(230, 52)
	_barra_vida.position = Vector2(16, 232)
	_barra_vida.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_barra_vida.draw.connect(_desenhar_barra_vida)
	$Interface.add_child(_barra_vida)


func _desenhar_barra_vida() -> void:
	if _barra_vida == null:
		return

	var total := 6.0
	var atual := clampf(float(Game.vidas), 0.0, total)
	var largura := 190.0
	var altura := 15.0

	_barra_vida.draw_string(
		ThemeDB.fallback_font,
		Vector2(10, 15),
		"VIDA: %s/3 corações" % ("%.1f" % (atual / 2.0)),
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		14,
		Color.WHITE
	)

	_barra_vida.draw_rect(
		Rect2(10, 23, largura, altura),
		Color("292020"),
		true
	)

	if atual > 0.0:
		_barra_vida.draw_rect(
			Rect2(10, 23, largura * atual / total, altura),
			Color("df4545"),
			true
		)

	_barra_vida.draw_rect(
		Rect2(10, 23, largura, altura),
		Color("f3e3b3"),
		false,
		2.0
	)


func _desenhar_bussola() -> void:
	var c := _bussola.size * 0.5

	_bussola.draw_circle(c + Vector2(0, 3), 49.0, Color(0.0, 0.0, 0.0, 0.30))
	_bussola.draw_circle(c, 46.0, Color(0.035, 0.10, 0.14, 0.88))
	_bussola.draw_arc(c, 43.0, 0.0, TAU, 64, Color("e8d3a0"), 2.0, true)

	_bussola.draw_string(ThemeDB.fallback_font, c + Vector2(-5, -29), "N", HORIZONTAL_ALIGNMENT_CENTER, -1, 14, Color("f3d36b"))
	_bussola.draw_string(ThemeDB.fallback_font, c + Vector2(-5, 39), "S", HORIZONTAL_ALIGNMENT_CENTER, -1, 12, Color("e8d3a0"))
	_bussola.draw_string(ThemeDB.fallback_font, c + Vector2(-34, 5), "O", HORIZONTAL_ALIGNMENT_CENTER, -1, 12, Color("e8d3a0"))
	_bussola.draw_string(ThemeDB.fallback_font, c + Vector2(24, 5), "L", HORIZONTAL_ALIGNMENT_CENTER, -1, 12, Color("e8d3a0"))

	_bussola.draw_colored_polygon(PackedVector2Array([
		c + Vector2(0, -32),
		c + Vector2(-10, 5),
		c,
		c + Vector2(10, 5)
	]), Color("c83c35"))

	_bussola.draw_colored_polygon(PackedVector2Array([
		c,
		c + Vector2(-10, 5),
		c + Vector2(0, 32),
		c + Vector2(10, 5)
	]), Color("eee4cf"))

	_bussola.draw_circle(c, 4.0, Color("e8c45c"))


func _desenhar_vidas() -> void:
	for i in 3:
		var c := Vector2(18 + i * 42, 15)
		var restantes := clampi(Game.vidas - i * 2, 0, 2)
		var vazio := Color(1, 1, 1, 0.22)
		var vermelho := Color("e8505b")

		_vidas.draw_circle(c + Vector2(-5.5, -3), 6.5, vazio)
		_vidas.draw_circle(c + Vector2(5.5, -3), 6.5, vazio)
		_vidas.draw_colored_polygon(PackedVector2Array([
			c + Vector2(-11.5, -1),
			c + Vector2(11.5, -1),
			c + Vector2(0, 12)
		]), vazio)

		if restantes == 2:
			_vidas.draw_circle(c + Vector2(-5.5, -3), 6.5, vermelho)
			_vidas.draw_circle(c + Vector2(5.5, -3), 6.5, vermelho)
			_vidas.draw_colored_polygon(PackedVector2Array([
				c + Vector2(-11.5, -1),
				c + Vector2(11.5, -1),
				c + Vector2(0, 12)
			]), vermelho)
		elif restantes == 1:
			_vidas.draw_circle(c + Vector2(-5.5, -3), 6.5, vermelho)
			_vidas.draw_colored_polygon(PackedVector2Array([
				c + Vector2(-11.5, -1),
				c,
				c + Vector2(0, 12)
			]), vermelho)


# ---------- teclado ----------

func _unhandled_input(event: InputEvent) -> void:
	var k := event as InputEventKey

	if k == null or not k.pressed or k.echo:
		return

	if _overlay != null:
		if k.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE]:
			_fechar_pato()
			get_viewport().set_input_as_handled()
		return

	if k.keycode == KEY_E:
		_interagir_pato()
		get_viewport().set_input_as_handled()
		return

	if k.keycode == KEY_J:
		_atacar_inimigo()
		get_viewport().set_input_as_handled()
		return

	if k.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
		_cavar()
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if not _ativo or _overlay != null:
		return

	var direcao := Vector2.ZERO

	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		direcao.y -= 1.0

	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		direcao.y += 1.0

	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		direcao.x -= 1.0

	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		direcao.x += 1.0

	if not _cardeais:
		if Input.is_key_pressed(KEY_Q):
			direcao += Vector2(-1, -1)
		if Input.is_key_pressed(KEY_F):
			direcao += Vector2(1, -1)
		if Input.is_key_pressed(KEY_Z):
			direcao += Vector2(-1, 1)
		if Input.is_key_pressed(KEY_C):
			direcao += Vector2(1, 1)
	elif absf(direcao.x) > 0.0 and absf(direcao.y) > 0.0:
		if absf(direcao.x) > absf(direcao.y):
			direcao.y = 0.0
		else:
			direcao.x = 0.0

	if direcao.length_squared() > 0.0:
		_mapa.mover_livre(direcao, delta)

	if _combate_ativo:
		_atualizar_combate(delta)

	var perto_agora := _mapa.perto_do_pato()

	if perto_agora != _pato_perto:
		_pato_perto = perto_agora

		if perto_agora and not _combate_ativo:
			_msg("Pato encontrado! Pressione E para subir nele.")
		elif _lbl_msg.text.begins_with("Pato encontrado!"):
			_msg("")

	if _montado_pato:
		_mini_mapa.atualizar_pato(_mapa.jogador)


func _ao_mudou_celula(nova: Vector2i) -> void:
	var anterior := _pos
	_pos = nova

	_passos_dados += maxi(absi(nova.x - anterior.x), absi(nova.y - anterior.y))

	_lbl_coord.text = "X: %d   |   Y: %d" % [
		_pos.x - Mapa.CENTRO.x,
		Mapa.CENTRO.y - _pos.y
	]

	_atualizar_pistas()
	_mini_mapa.atualizar_pato(_mapa.jogador)
	_mini_mapa.atualizar_jogador(_mapa.jogador)
	_verificar_encontro_inimigo()


# ---------- lógica do jogo ----------

func _gerar_pistas() -> void:
	var dirs: Array[int] = []

	for k in 8:
		if _dir_ok(k):
			dirs.append(k)

	var total: int = _cfg["pistas"]

	while true:
		var pos := Mapa.CENTRO
		var lista: Array = []
		var ok := true

		for i in total:
			var d: int = dirs.pick_random()

			while i > 0 and d == lista[i - 1]["dir"]:
				d = dirs.pick_random()

			var n: int = [1, 1, 2, 2, 3].pick_random()
			var sub := pos

			for s in n:
				sub += Game.VETORES[d]

				if not _mapa.terra(sub):
					ok = false
					break

			if not ok:
				break

			pos = sub
			lista.append({"dir": d, "passos": n})

		if ok and pos != Mapa.CENTRO:
			_pistas = lista
			_tesouro = pos
			break


func _texto_dica() -> String:
	var d := _tesouro - Mapa.CENTRO
	var ang := atan2(float(d.x), float(-d.y))
	var mult := 2 if _cardeais else 1
	var k := int(round(ang / (PI / 4.0 * mult)))
	var idx := ((k * mult) % 8 + 8) % 8
	var minimo := absi(d.x) + absi(d.y) if _cardeais else maxi(absi(d.x), absi(d.y))

	return "o tesouro fica pro lado %s do ponto de partida, a pelo menos %d passos de lá." % [
		Game.NOMES[idx],
		minimo
	]


func _nova_rodada() -> void:
	_gerar_pistas()

	_mapa.set_tesouro(_tesouro)

	_tentativas = 0
	_mapa.buracos.clear()
	_mapa.bau_visivel = false
	_mapa.queue_redraw()

	var terras: Array[Vector2i] = []

	for y in Mapa.GRADE:
		for x in Mapa.GRADE:
			var cel := Vector2i(x, y)

			if _mapa.terra(cel) and cel != Mapa.CENTRO and cel != _tesouro:
				terras.append(cel)

	_pato_cel = terras.pick_random()
	_pato_achado = false
	_montado_pato = false
	_montar_apos_dica = false
	_pato_perto = false
	_combate_ativo = false
	_inimigo_derrotado = false
	_inimigo_vida = 4
	_tempo_ataque_inimigo = 1.0
	_mapa.remover_inimigo()

	_mapa.definir_pato(_pato_cel)
	_mapa.alternar_montaria(false)
	_mini_mapa.definir_pato(_pato_cel)

	_dica_pato = _texto_dica()
	_lbl_dica.text = ""
	_lbl_coord.text = "X: 0   |   Y: 0"

	for i in 8:
		_lbl_pistas[i].visible = i < _pistas.size()

	_reiniciar_percurso()
	_atualizar_hud()
	_msg("Siga as pistas e as coordenadas. O X está escondido no terreno; derrote o guardião antes de abrir o baú.")

	_ativo = true
	_definir_botoes(true)


func _reiniciar_percurso() -> void:
	_pos = Mapa.CENTRO
	_passos_dados = 0
	_montado_pato = false
	_combate_ativo = false
	_inimigo_derrotado = false
	_inimigo_vida = 4
	_tempo_ataque_inimigo = 0.8
	_mapa.remover_inimigo()

	_mapa.alternar_montaria(false)
	_mapa.resetar()
	_lbl_coord.text = "X: 0   |   Y: 0"

	_mini_mapa.atualizar_pato(_pato_cel)
	_atualizar_pistas()


func _ao_reiniciar() -> void:
	if not _ativo:
		return

	_reiniciar_percurso()
	_msg("Percurso reiniciado.")


func _andar(d: int) -> void:
	if not _ativo or not _dir_ok(d):
		return

	var nova: Vector2i = _pos + Game.VETORES[d]

	if not _mapa.terra(nova):
		_msg("Opa, aí é água! O pirata não sabe nadar.")
		return

	_pos = nova
	_passos_dados += 1

	_lbl_coord.text = "X: %d   |   Y: %d" % [
		_pos.x - Mapa.CENTRO.x,
		Mapa.CENTRO.y - _pos.y
	]

	_msg("")
	_mapa.mover_para(nova)
	_atualizar_pistas()
	_verificar_encontro_inimigo()
	_mini_mapa.atualizar_pato(_mapa.jogador)


func _verificar_encontro_inimigo() -> void:
	if not _ativo or _inimigo_derrotado or _combate_ativo:
		return

	if _mapa.jogador == _tesouro:
		_combate_ativo = true
		_inimigo_vida = 4
		_tempo_ataque_inimigo = 1.0
		_mapa.mostrar_inimigo(_tesouro, _inimigo_vida)
		_msg("Um guardião apareceu no baú! Aperte J para atacar. Montado no pato: 1 golpe; a pé: 4 golpes.")


func _atualizar_combate(delta: float) -> void:
	if not _combate_ativo or _inimigo_derrotado:
		return

	var perto := _mapa.perseguir_jogador(_mapa.posicao_mundo, delta)

	if not perto:
		return

	_tempo_ataque_inimigo -= delta

	if _tempo_ataque_inimigo > 0.0:
		return

	# O guardião inicia a animação do golpe.
	_mapa.animar_ataque_inimigo()

	# O personagem reage visualmente ao dano.
	_mapa.animar_dano_jogador()

	# Cada golpe tira meia vida.
	Game.vidas = maxi(0, Game.vidas - 1)
	_tempo_ataque_inimigo = 1.4

	_atualizar_hud()
	_msg("O guardião acertou você! Você perdeu meio coração.")

	if Game.vidas <= 0:
		_ativo = false
		_combate_ativo = false
		_definir_botoes(false)
		Game.venceu = false
		Game.ir_para("res://fim.tscn")


func _atacar_inimigo() -> void:
	if not _combate_ativo or _inimigo_derrotado:
		return

	if _mapa.inimigo_posicao.distance_to(_mapa.posicao_mundo) > 135.0:
		_msg("Chegue perto do guardião para atacá-lo.")
		return

	# Animação do golpe do personagem.
	_mapa.animar_ataque_jogador()

	var dano := 4 if _montado_pato else 1
	_inimigo_vida = maxi(0, _inimigo_vida - dano)

	# O guardião pisca quando recebe dano.
	_mapa.animar_dano_inimigo()
	_mapa.atualizar_vida_inimigo(_inimigo_vida)

	if _inimigo_vida <= 0:
		_combate_ativo = false
		_inimigo_derrotado = true
		_mapa.remover_inimigo()
		_msg("Guardião derrotado! Agora aperte Espaço para abrir o baú.")
	else:
		_msg("Você acertou o guardião! Vida restante: %d/4. Aperte J novamente." % _inimigo_vida)


func _cavar() -> void:
	if not _ativo:
		return

	var posicao_atual: Vector2i = _mapa.jogador

	if posicao_atual == _tesouro and not _inimigo_derrotado:
		if not _combate_ativo:
			_verificar_encontro_inimigo()
		_msg("Derrote o guardião primeiro! Aperte J para atacar.")
		return

	if posicao_atual != _tesouro:
		Game.vidas = maxi(0, Game.vidas - 2)
		_tentativas += 1
		_atualizar_hud()

		if Game.vidas <= 0:
			_ativo = false
			_definir_botoes(false)
			Game.venceu = false
			Game.ir_para("res://fim.tscn")
		else:
			_msg("Não há tesouro aqui! Você perdeu uma vida. Procure o X vermelho.")
		return

	_ativo = false
	_definir_botoes(false)

	var ganho := 100 if _tentativas == 0 else 50
	Game.pontos += ganho

	_mapa.bau_visivel = true
	_mapa.queue_redraw()

	_atualizar_hud()
	_msg("Achou o tesouro! +%d pontos" % ganho)

	await get_tree().create_timer(1.8).timeout

	if Game.rodada >= Game.RODADAS_POR_FASE:
		if Game.fase >= Game.FASES.size():
			Game.venceu = true
			Game.ir_para("res://fim.tscn")
		else:
			Game.fase += 1
			Game.rodada = 1
			Game.ir_para("res://fase.tscn")
	else:
		Game.rodada += 1
		_nova_rodada()


# ---------- pato montável ----------

func _interagir_pato() -> void:
	if not _ativo or _overlay != null:
		return

	if _montado_pato:
		_montado_pato = false
		_mapa.alternar_montaria(false)
		_pato_perto = false
		_mini_mapa.atualizar_pato(_pato_cel)
		_msg("Você desceu do pato. Pressione E perto dele para montar novamente.")
		return

	if not _mapa.perto_do_pato():
		_msg("Chegue mais perto do pato para montar nele.")
		return

	if not _pato_achado:
		_montar_apos_dica = true
		_achar_pato()
	else:
		_montado_pato = true
		_mapa.alternar_montaria(true)
		_msg("Você está montado! O pato corre mais rápido. Pressione E para descer.")


func _achar_pato() -> void:
	_pato_achado = true
	_ativo = false
	_definir_botoes(false)

	await get_tree().create_timer(0.25).timeout

	_overlay = Control.new()
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_overlay.gui_input.connect(_ao_overlay_input)
	add_child(_overlay)

	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.07, 0.12, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(dim)

	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(centro)

	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	centro.add_child(h)

	var pato := Pato.new()
	pato.custom_minimum_size = Vector2(260, 320)
	pato.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(pato)

	var balao := PanelContainer.new()
	balao.mouse_filter = Control.MOUSE_FILTER_IGNORE
	balao.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	balao.add_theme_stylebox_override("panel", Game.caixa(Color("fff4d6"), 18, 18, 22))

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	balao.add_child(vb)

	var t1 := Game.rotulo("Quack! Um pato montável!", 28, Color("5a3a1c"))
	vb.add_child(t1)

	var t2 := Game.rotulo("Suba em mim para correr mais rápido! Dica: " + _dica_pato, 21, Color("2b1b0e"))
	t2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t2.custom_minimum_size = Vector2(340, 0)
	vb.add_child(t2)

	var t3 := Game.rotulo("Clique ou aperte espaço para montar e continuar", 15, Color("8a6a3a"))
	vb.add_child(t3)

	h.add_child(balao)
	balao.modulate.a = 0.0

	var tw := create_tween()
	tw.tween_property(pato, "entrada", 1.0, 0.55).from(0.0).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(balao, "modulate:a", 1.0, 0.25)


func _ao_overlay_input(ev: InputEvent) -> void:
	var mb := ev as InputEventMouseButton

	if mb != null and mb.pressed:
		_fechar_pato()


func _fechar_pato() -> void:
	if _overlay == null:
		return

	var o := _overlay
	_overlay = null

	_lbl_dica.text = "Dica do pato: " + _dica_pato

	var tw := create_tween()
	tw.tween_property(o, "modulate:a", 0.0, 0.2)
	tw.tween_callback(o.queue_free)

	if _montar_apos_dica:
		_montar_apos_dica = false
		_montado_pato = true
		_mapa.alternar_montaria(true)
		_mini_mapa.atualizar_pato(_mapa.jogador)
		_msg("Você está montado! O pato corre mais rápido. Pressione E para descer.")

	_ativo = true
	_definir_botoes(true)


# ---------- atualização da tela ----------

func _atualizar_hud() -> void:
	_lbl_rodada.text = "Fase %d  -  Tesouro %d/%d" % [
		Game.fase,
		Game.rodada,
		Game.RODADAS_POR_FASE
	]

	_lbl_pontos.text = "Pontos: %d" % Game.pontos
	_vidas.queue_redraw()

	if _barra_vida != null:
		_barra_vida.queue_redraw()


func _atualizar_pistas() -> void:
	var acumulado := 0

	for i in _pistas.size():
		var p: Dictionary = _pistas[i]
		var ini := acumulado
		acumulado += p["passos"]

		var palavra := "passo" if p["passos"] == 1 else "passos"
		var txt := "%dº  %d %s para o %s" % [
			i + 1,
			p["passos"],
			palavra,
			Game.NOMES[p["dir"]]
		]

		var lbl := _lbl_pistas[i]

		if _passos_dados >= acumulado:
			lbl.add_theme_color_override("font_color", Color("8a9a6a"))
			lbl.add_theme_stylebox_override("normal", Game.caixa(Color(0, 0, 0, 0), 6, 3, 8))
		elif _passos_dados >= ini:
			txt += "  (%d/%d)" % [_passos_dados - ini, p["passos"]]
			lbl.add_theme_color_override("font_color", Color("2b1b0e"))
			lbl.add_theme_stylebox_override("normal", Game.caixa(Color("e8b93c", 0.55), 6, 3, 8))
		else:
			lbl.add_theme_color_override("font_color", Color("5a3a1c"))
			lbl.add_theme_stylebox_override("normal", Game.caixa(Color(0, 0, 0, 0), 6, 3, 8))

		lbl.text = txt


func _definir_botoes(ativo: bool) -> void:
	for d in _botoes:
		_botoes[d].disabled = not (ativo and _dir_ok(d))

	_btn_cavar.disabled = not ativo
	_btn_reiniciar.disabled = not ativo


func _msg(t: String) -> void:
	_lbl_msg.text = t
