extends PathFollow2D
@onready var enemy_1: CharacterBody2D = $Enemy_1
var enemy_level = 0
@export var velocidad: float = 70 # Píxeles por segundo

func _ready() -> void:
	enemy_level = enemy_1.nivel
	velocidad = velocidad * enemy_level

func _process(delta: float) -> void:
	# Avanza la posición en píxeles
	progress += velocidad * delta
	
	# Detectar cuando llega al final del camino
	if progress_ratio >= 1.0:
		# Lógica al terminar la ruta (por ejemplo, hacer daño al jugador o eliminar la entidad)
		queue_free()
