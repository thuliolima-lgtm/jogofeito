extends Marker2D

## Pirata vetorial: desenho leve, animação procedural e compatível com Godot 4.
var tempo := 0.0
var passo := 0.0
var direcao := 1.0
var escala_personagem := 1.0

func _process(delta: float) -> void:
    tempo += delta
    passo = move_toward(passo, 0.0, delta * 4.5)
    queue_redraw()

func animar_movimento(delta_x: float) -> void:
    if not is_zero_approx(delta_x):
        direcao = signf(delta_x)
    passo = 1.0

func _draw() -> void:
    var s := escala_personagem
    var balanco := sin(tempo * 9.0) * 2.8 * passo
    var respiracao := sin(tempo * 2.4) * 0.7
    var bob := sin(tempo * (8.0 if passo > 0.05 else 2.2)) * (1.5 if passo > 0.05 else 0.65)
    draw_set_transform(Vector2(0, bob), 0.0, Vector2(s * direcao, s))
    # Sombra e botas
    draw_ellipse_placeholder()
    draw_line(Vector2(-4, 4), Vector2(-6 + balanco, 13), Color("3a2921"), 5.5)
    draw_line(Vector2(4, 4), Vector2(6 - balanco, 13), Color("3a2921"), 5.5)
    draw_line(Vector2(-6 + balanco, 13), Vector2(-1 + balanco, 14), Color("211a17"), 6.0)
    draw_line(Vector2(6 - balanco, 13), Vector2(11 - balanco, 14), Color("211a17"), 6.0)
    # Calça escura e casaco vermelho
    draw_colored_polygon(PackedVector2Array([Vector2(-7, -3), Vector2(7, -3), Vector2(6, 7), Vector2(-6, 7)]), Color("26364a"))
    draw_colored_polygon(PackedVector2Array([Vector2(-9, -13), Vector2(9, -13), Vector2(10, 5), Vector2(-10, 5)]), Color("a92e32"))
    draw_colored_polygon(PackedVector2Array([Vector2(-9, -13), Vector2(-3, -12), Vector2(-1, 4), Vector2(-8, 4)]), Color("7d2029"))
    # Lapelas douradas e camisa
    draw_colored_polygon(PackedVector2Array([Vector2(-4, -12), Vector2(0, -8), Vector2(-2, 0), Vector2(-6, -5)]), Color("e9c16b"))
    draw_colored_polygon(PackedVector2Array([Vector2(4, -12), Vector2(0, -8), Vector2(2, 0), Vector2(6, -5)]), Color("e9c16b"))
    # Braços animados
    draw_line(Vector2(-8, -10), Vector2(-12 - balanco * 0.55, -1), Color("a92e32"), 5.0)
    draw_line(Vector2(-12 - balanco * 0.55, -1), Vector2(-13 - balanco, 3), Color("d99b70"), 4.0)
    draw_line(Vector2(8, -10), Vector2(12 + balanco * 0.55, -2), Color("a92e32"), 5.0)
    draw_line(Vector2(12 + balanco * 0.55, -2), Vector2(13 + balanco, 2), Color("d99b70"), 4.0)
    # Cinto e fivela
    draw_line(Vector2(-9, 1), Vector2(9, 1), Color("5b351f"), 3.0)
    draw_rect(Rect2(-2, -1, 4, 4), Color("e7bd59"), false, 1.3)
    # Espada na cintura, bainha e guarda
    draw_line(Vector2(7, -1), Vector2(15, 5), Color("5b351f"), 3.0)
    draw_line(Vector2(14, 4), Vector2(21, -5), Color("d9e2e5"), 2.2)
    draw_line(Vector2(12, 2), Vector2(17, 6), Color("d5ad55"), 2.0)
    # Cabeça, cabelo, tapa-olho
    draw_circle(Vector2(0, -20 - respiracao), 8.3, Color("d99b70"))
    draw_arc(Vector2(0, -22 - respiracao), 8.2, PI, TAU, 18, Color("3b261f"), 3.2)
    draw_line(Vector2(-6, -22 - respiracao), Vector2(6, -22 - respiracao), Color("3b261f"), 2.0)
    draw_rect(Rect2(-7, -23 - respiracao, 7, 4), Color("171719"), true)
    draw_line(Vector2(-1, -21 - respiracao), Vector2(5, -20 - respiracao), Color("171719"), 1.6)
    draw_circle(Vector2(4, -20 - respiracao), 0.8, Color("241916"))
    # Lenço vermelho e chapéu tricórnio
    draw_colored_polygon(PackedVector2Array([Vector2(-7, -27-respiracao), Vector2(7, -27-respiracao), Vector2(5, -25-respiracao), Vector2(-5, -25-respiracao)]), Color("9d252b"))
    draw_colored_polygon(PackedVector2Array([Vector2(-12, -27), Vector2(-8, -34), Vector2(0, -32), Vector2(8, -35), Vector2(12, -27), Vector2(0, -24)]), Color("29252a"))
    draw_line(Vector2(-12, -27), Vector2(12, -27), Color("d5ad55"), 2.0)
    draw_circle(Vector2(0, -30), 1.5, Color("e4bd63"))
    draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func draw_ellipse_placeholder() -> void:
    # Elipse aproximada com círculo achatado: evita APIs inexistentes no Godot 4.
    var pontos := PackedVector2Array()
    for i in range(20):
        var a := TAU * float(i) / 20.0
        pontos.append(Vector2(cos(a) * 11.0, 14.0 + sin(a) * 3.0))
    draw_colored_polygon(pontos, Color(0.03, 0.08, 0.06, 0.24))
