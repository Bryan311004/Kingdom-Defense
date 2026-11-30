extends PathFollow2D

signal eliminado(recompensa: int, puntos: int)
signal llego_al_final

@export var velocidad: float = 65.0
var nivel: int = 1
var salud: float = 5.0
var salud_maxima: float = 5.0
var recompensa: int = 15
var activo: bool = true
var clase: int = 0
@onready var sprite: AnimatedSprite2D = $CharacterBody2D/AnimatedSprite2D

func configurar(oleada: int, tipo: int = 0) -> void:
	clase = tipo
	nivel = 1 + int((oleada - 1) / maxi(1, Globals.enemigo_rondas_por_nivel))
	var multiplicador := 1.0 if clase == 0 else Globals.fuerte_multiplicador_vida
	salud_maxima = (Globals.enemigo_vida_base + float(oleada - 1) * Globals.enemigo_vida_extra_por_ronda + pow(float(oleada - 1), 2.0) * Globals.enemigo_vida_escalado_cuadratico) * multiplicador
	salud = salud_maxima
	velocidad = (Globals.enemigo_velocidad_base + minf(Globals.enemigo_velocidad_extra_maxima, (oleada - 1) * Globals.enemigo_velocidad_extra_por_ronda)) * (1.0 if clase == 0 else Globals.fuerte_multiplicador_velocidad)
	recompensa = (Globals.enemigo_oro_base + (nivel - 1) * Globals.enemigo_oro_extra_por_nivel) * (1 if clase == 0 else Globals.fuerte_multiplicador_oro)

func _ready() -> void:
	rotates = false
	add_to_group("Enemys")
	if sprite:
		_reproducir("Run_Down")
	queue_redraw()

func _process(delta: float) -> void:
	if not activo:
		return
	var antes := global_position
	progress += velocidad * delta
	var movimiento := global_position - antes
	if sprite and movimiento.length_squared() > 0.01:
		if absf(movimiento.x) > absf(movimiento.y):
			_reproducir("Run_Right", movimiento.x < 0)
		elif movimiento.y < 0:
			_reproducir("Run_Up")
		else:
			_reproducir("Run_Down")
	if progress_ratio >= 0.999:
		activo = false
		llego_al_final.emit()
		queue_free()

func _reproducir(nombre: String, invertir: bool = false) -> void:
	if sprite.sprite_frames and sprite.sprite_frames.has_animation(nombre):
		if sprite.animation != nombre:
			sprite.play(nombre)
		sprite.flip_h = invertir

func recibir_danio(cantidad: float) -> void:
	if not activo:
		return
	salud = maxf(0.0, salud - cantidad)
	queue_redraw()
	if salud <= 0.0:
		activo = false
		eliminado.emit(recompensa, nivel + (1 if clase == 1 else 0))
		queue_free()

func _draw() -> void:
	if not activo or salud >= salud_maxima:
		return
	var width := 26.0
	draw_rect(Rect2(Vector2(-width / 2.0, -33), Vector2(width, 4)), Color(0.2, 0.05, 0.05, 0.9))
	draw_rect(Rect2(Vector2(-width / 2.0, -33), Vector2(width * salud / salud_maxima, 4)), Color(0.27, 0.92, 0.38))
