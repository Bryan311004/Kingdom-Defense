extends Node2D

@export var escena_proyectil: PackedScene = preload("res://Scenes/projectile.tscn")
@export var danio: float = 3.0
@export var cadencia: float = 0.8
@export var rango: float = 105.0
var nivel: int = 1
var seleccionada: bool = false
@onready var timer_ataque: Timer = $TimerAtaque

func _ready() -> void:
	add_to_group("Torres")
	danio = Globals.torre_danio_base
	cadencia = maxf(0.05, Globals.torre_cadencia_base)
	rango = Globals.torre_alcance_base
	timer_ataque.wait_time = cadencia
	timer_ataque.timeout.connect(_disparar)
	timer_ataque.start()
	_actualizar_aspecto()

func _disparar() -> void:
	var objetivo: Node2D = null
	var mejor_progreso := -1.0
	for enemigo in get_tree().get_nodes_in_group("Enemys"):
		if not is_instance_valid(enemigo) or not enemigo.get("activo"):
			continue
		if global_position.distance_to(enemigo.global_position) <= rango and enemigo.progress > mejor_progreso:
			objetivo = enemigo
			mejor_progreso = enemigo.progress
	if objetivo == null:
		return
	var proyectil = escena_proyectil.instantiate()
	get_tree().current_scene.add_child(proyectil)
	proyectil.global_position = $PuntoDisparo.global_position
	proyectil.inicializar(objetivo, danio)

func costo_mejora() -> int:
	return 0 if nivel >= Globals.torre_nivel_maximo else Globals.torre_mejora_costo_base * nivel

func mejorar() -> bool:
	if nivel >= Globals.torre_nivel_maximo or Globals.oro < costo_mejora():
		return false
	Globals.oro -= costo_mejora()
	nivel += 1
	danio += Globals.torre_mejora_danio
	cadencia = maxf(Globals.torre_cadencia_minima, cadencia - Globals.torre_mejora_reduccion_cadencia)
	rango += Globals.torre_mejora_alcance
	timer_ataque.wait_time = cadencia
	_actualizar_aspecto()
	return true

func seleccionar(valor: bool) -> void:
	seleccionada = valor
	queue_redraw()

func _draw() -> void:
	if seleccionada:
		draw_arc(Vector2.ZERO, rango, 0.0, TAU, 64, Color(0.4, 0.95, 0.4, 0.65), 2.0)
		draw_circle(Vector2.ZERO, 12, Color(0.4, 0.95, 0.4, 0.24))

func _actualizar_aspecto() -> void:
	$"Lvl 1".visible = nivel == 1
	$"Lvl 2".visible = nivel == 2
	$"Lvl 3".visible = nivel == 3
	$"Lvl 1/Upgrading_lvl1".visible = false
	$"Lvl 1/Tower1Idle".visible = nivel == 1
	$"Lvl 2/Upgrading_lvl2".visible = false
	$"Lvl 2/Tower2Idle".visible = nivel == 2
	$"Lvl 3/Upgrading_lvl3".visible = false
	$"Lvl 3/Tower3Idle".visible = nivel == 3
	if nivel == 2:
		$"Lvl 2/Tower2Idle".play("idle2")
	elif nivel == 3:
		$"Lvl 3/Tower3Idle".play("idle3")
