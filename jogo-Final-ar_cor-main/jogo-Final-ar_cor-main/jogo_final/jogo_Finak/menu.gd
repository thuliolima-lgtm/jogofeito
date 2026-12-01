extends Control

func _draw() -> void:
	Game.desenhar_fundo(self)

func _ready() -> void:
	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	$Interface.add_child(centro)
	var painel := PanelContainer.new()
	painel.add_theme_stylebox_override("panel", Game.caixa(Color(0.04, 0.12, 0.19, 0.94), 24, 34, 48))
	centro.add_child(painel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 18)
	painel.add_child(v)
	var titulo := Game.rotulo("CAÇA AO TESOURO", 52, Color("f3c64a"))
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(titulo)
	var subtitulo := Game.rotulo("Explore as ilhas, siga as pistas e descubra as coordenadas!", 20, Color("f3e3b3"))
	subtitulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(subtitulo)
	var btn := Button.new()
	btn.text = "JOGAR"
	btn.custom_minimum_size = Vector2(260, 62)
	btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn.add_theme_font_size_override("font_size", 26)
	Game.estilo_botao(btn)
	btn.pressed.connect(func():
		Game.novo_jogo()
		Game.ir_para("res://fase.tscn"))
	v.add_child(btn)
