extends Control


func _draw() -> void:
	Game.desenhar_fundo(self)


func _ready() -> void:
	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	$Interface.add_child(centro)

	var painel := PanelContainer.new()
	painel.add_theme_stylebox_override("panel", Game.caixa(Color(0.05, 0.12, 0.2, 0.8), 20, 36, 56))
	centro.add_child(painel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	painel.add_child(v)

	var titulo_txt := "Tesouros encontrados!" if Game.venceu else "Fim de jogo"
	var titulo := Game.rotulo(titulo_txt, 56, Color("f3c64a"))
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(titulo)

	var detalhe_txt := "Você completou as %d fases e achou todos os tesouros." % Game.FASES.size() if Game.venceu \
		else "O pirata ficou sem vidas na fase %d." % Game.fase
	var detalhe := Game.rotulo(detalhe_txt, 22, Color("f3e3b3"))
	detalhe.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(detalhe)

	var pontos := Game.rotulo("Pontuação final: %d" % Game.pontos, 30, Color.WHITE)
	pontos.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(pontos)

	var espaco := Control.new()
	espaco.custom_minimum_size = Vector2(0, 8)
	v.add_child(espaco)

	var b1 := Button.new()
	b1.text = "Jogar de novo"
	b1.custom_minimum_size = Vector2(260, 52)
	b1.add_theme_font_size_override("font_size", 22)
	Game.estilo_botao(b1)
	b1.pressed.connect(func():
		Game.novo_jogo()
		Game.ir_para("res://fase.tscn"))
	v.add_child(b1)

	var b2 := Button.new()
	b2.text = "Menu"
	b2.custom_minimum_size = Vector2(260, 48)
	b2.add_theme_font_size_override("font_size", 20)
	Game.estilo_botao(b2, Color("2c6580"), Color("f3e3b3"))
	b2.pressed.connect(func(): Game.ir_para("res://menu.tscn"))
	v.add_child(b2)

	b1.grab_focus()
