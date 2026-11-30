extends Node
# ============================================================
# KINGDOM DEFENSE - AJUSTES DE DIFICULTAD
# Edita los numeros en este archivo para equilibrar el juego.
# Estos valores son la CONFIGURACION (no cambian al jugar).
# ============================================================

# --- PARTIDA Y ALDEA ---
@export_group("Partida")
@export var oro_inicial: int = 200
@export var vida_inicial: int = 50
@export_range(1, 30) var rondas_totales: int = 12
@export var costo_torre: int = 100
@export var enemigos_base: int = 30 # Primera ronda: base + 1 * aumento
@export var aumento_enemigos_por_ronda: int = 5
@export var intervalo_entre_enemigos: float = 3.6 # segundos entre GRUPOS, no entre enemigos
@export var reduccion_intervalo_por_ronda: float = 0.10
@export var intervalo_minimo_entre_enemigos: float = 2.4
# --- APARICION EN GRUPOS ---
# Los enemigos de un grupo entran a la misma ruta con una pequeña separación.
# Rondas 1-3: 2 simultáneos; 4-7: 3; 8+: 4 (valores iniciales).
@export_group("Grupos de enemigos")
@export_range(1, 8) var enemigos_por_grupo_base: int = 2
@export_range(1, 12) var rondas_por_aumento_grupo: int = 4
@export_range(1, 8) var enemigos_por_grupo_maximo: int = 4
@export_range(0.0, 36.0, 1.0) var separacion_enemigos_grupo: float = 17.0 # píxeles sobre el camino

@export_group("Partida")
@export var bono_ronda_base: int = 25
@export var bono_ronda_incremento: int = 7
@export var danio_enemigo_aldea: int = 1
@export var danio_extra_aldea_desde_ronda: int = 7 # A partir de esta ronda, cada enemigo que llega quita 2 PV

# --- TORRES ---
@export_group("Torres")
@export var torre_danio_base: float = 3.0
@export var torre_cadencia_base: float = 0.8 # segundos entre disparos (menor = mejor)
@export var torre_alcance_base: float = 105.0 # pixeles
@export var torre_nivel_maximo: int = 3 # Los sprites existentes tienen niveles 1, 2, 3
@export var torre_mejora_costo_base: int = 75 # costo = base * nivel actual
@export var torre_mejora_danio: float = 2.0
@export var torre_mejora_reduccion_cadencia: float = 0.15
@export var torre_cadencia_minima: float = 0.3
@export var torre_mejora_alcance: float = 15.0
@export var proyectil_velocidad: float = 300.0

# --- ENEMIGOS NORMALES ---
@export_group("Enemigos normales")
@export var enemigo_vida_base: float = 9.0
@export var enemigo_vida_extra_por_ronda: float = 3.8
@export var enemigo_vida_escalado_cuadratico: float = 0.9 # Refuerza la dificultad en rondas avanzadas
@export var enemigo_velocidad_base: float = 66.0 # pixeles por segundo
@export var enemigo_velocidad_extra_por_ronda: float = 3.0
@export var enemigo_velocidad_extra_maxima: float = 30.0
@export var enemigo_oro_base: int = 7
@export var enemigo_oro_extra_por_nivel: int = 2
@export var enemigo_rondas_por_nivel: int = 2

# --- ENEMIGOS FUERTES ---
@export_group("Enemigos fuertes")
@export var fuerte_multiplicador_vida: float = 2.3
@export var fuerte_multiplicador_velocidad: float = 0.75
@export var fuerte_multiplicador_oro: int = 2
@export var fuertes_desde_ronda: int = 2
@export var fuertes_frecuencia_base: int = 9
@export var fuertes_frecuencia_descenso: int = 1
@export var fuertes_frecuencia_minima: int = 2

# --- ESTADO ACTUAL DE LA PARTIDA (se actualiza solo) ---
var oro: int = 0
var vida: int = 0
var oleada_actual: int = 0
var puntuacion: int = 0

func reiniciar_partida() -> void:
	oro = oro_inicial
	vida = vida_inicial
	oleada_actual = 0
	puntuacion = 0

# --- NUBE ---
# URL pública del endpoint. NO coloques claves privadas ni service_role en Godot.
# Ejemplo: https://TU-PROYECTO.supabase.co/functions/v1/ranking
@export_group("Nube")

@export var cloud_api_url: String = "https://hfshfhzmjzoyklrmiqrw.supabase.co/functions/v1/ranking"
