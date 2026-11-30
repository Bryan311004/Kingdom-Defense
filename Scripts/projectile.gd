extends Area2D

func _ready() -> void:
	velocidad = Globals.proyectil_velocidad
@export var velocidad: float = 300.0
var danio: float = 3.0
var objetivo: Node2D

func inicializar(target: Node2D, danio_base: float) -> void:
	objetivo = target
	danio = danio_base

func _process(delta: float) -> void:
	if not is_instance_valid(objetivo) or not objetivo.get("activo"):
		queue_free()
		return
	var distancia := global_position.distance_to(objetivo.global_position)
	if distancia <= maxf(10.0, velocidad * delta):
		objetivo.recibir_danio(danio)
		queue_free()
		return
	var direccion := global_position.direction_to(objetivo.global_position)
	global_position += direccion * velocidad * delta
	rotation = direccion.angle()
