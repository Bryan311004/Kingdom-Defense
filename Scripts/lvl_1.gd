extends Node2D

# KINGDOM DEFENSE - 12 rondas con dificultad progresiva, economia, puntuacion y mejoras.
@export var escena_enemigo: PackedScene = preload("res://Scenes/enemy_1.tscn")
@export var escena_enemigo_fuerte: PackedScene = preload("res://Scenes/enemy_2.tscn")
@export var escena_torre: PackedScene = preload("res://Scenes/tower.tscn")
@export_range(1, 50) var rondas_totales: int = 12
@export var costo_torre: int = 100
# Los valores reales se leen desde Globals en _ready().
@export var enemigos_base: int = 30
@export var intervalo_enemigos: float = 5.0

@onready var camino: Path2D = $Path2D
@onready var timer_spawner: Timer = $TimerSpawner
@onready var hud: CanvasLayer = $HUD
@onready var fondo: TileMap = $"Escenario 1/Background"
@onready var camara: Camera2D = $"Escenario 1/Camera2D"

var enemigos_a_generar: int = 0
var enemigos_generados: int = 0
var enemigos_vivos: int = 0
var danos_en_ronda: int = 0
var colocando_torre: bool = false
var terminado: bool = false
var esperando_ronda: bool = false
var comenzado: bool = false
var esperando_entre_rondas: bool = false
var torre_seleccionada: Node2D = null
var menu_inicio: PanelContainer
var menu_pausa: PanelContainer
var menu_opciones: PanelContainer
var menu_ranking: PanelContainer
var etiqueta_ranking_inicio: Label
var menu_final: PanelContainer
var panel_mejora: PanelContainer
var texto_mejora: Label
var boton_mejora: Button
var etiqueta_estado: Label
var etiqueta_puntuacion: Label
var etiqueta_progreso: Label
var boton_compra: Button
var boton_velocidad: Button
var etiqueta_oro: Label
var etiqueta_vida: Label
var barra_vida: ProgressBar
var ayuda: Label
var previsual: Polygon2D
var previsual_rango: Polygon2D
var borde_previsual_rango: Line2D
var estilo_vida: StyleBoxFlat
var vida_mostrada: int = -1
var feedback: String = ""
var feedback_hasta: float = 0.0
var velocidad_juego: int = 1
var duracion_ronda: float = 0.0
var servicio_ranking
var campo_nombre: LineEdit
var etiqueta_nube: Label
var boton_guardar_nube: Button
var boton_ver_ranking: Button
var nombre_jugador: String = "Jugador"
var partida_ganada: bool = false
var puntuacion_enviada: bool = false

func _ready() -> void:
	Engine.time_scale = 1.0
	get_tree().paused = false
	Globals.reiniciar_partida()
	rondas_totales = Globals.rondas_totales
	costo_torre = Globals.costo_torre
	enemigos_base = Globals.enemigos_base
	intervalo_enemigos = Globals.intervalo_entre_enemigos
	timer_spawner.wait_time = intervalo_enemigos
	servicio_ranking = Node.new()
	servicio_ranking.set_script(preload("res://Scripts/cloud_ranking.gd"))
	servicio_ranking.name = "CloudRanking"
	servicio_ranking.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(servicio_ranking)
	servicio_ranking.endpoint = Globals.cloud_api_url.strip_edges().trim_suffix("/")
	servicio_ranking.puntuacion_guardada.connect(_respuesta_guardar_nube)
	servicio_ranking.ranking_recibido.connect(_respuesta_ranking_nube)
	timer_spawner.one_shot = false
	timer_spawner.timeout.connect(_on_timer_spawner_timeout)
	_crear_interfaz()
	boton_compra.pressed.connect(_comprar_torre)
	var pausa_input := Node.new()
	pausa_input.set_script(preload("res://Scripts/pause_input.gd"))
	pausa_input.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(pausa_input)
	_crear_previsual()
	get_tree().paused = true
	menu_inicio.show()
	mostrar_mensaje("Protege la aldea. Construye solo sobre terreno verde.")

func _process(delta: float) -> void:
	if comenzado and not terminado and not esperando_ronda:
		duracion_ronda += delta
	_actualizar_hud()
	if previsual:
		var mostrar: bool = colocando_torre and not terminado and not get_tree().paused
		previsual.visible = mostrar
		previsual_rango.visible = mostrar
		borde_previsual_rango.visible = mostrar
		if mostrar:
			var posicion: Vector2 = get_global_mouse_position()
			var permitido: bool = _posicion_valida(posicion)
			previsual.global_position = posicion
			previsual_rango.global_position = posicion
			borde_previsual_rango.global_position = posicion
			previsual.color = Color(0.25, 1.0, 0.35, 0.8) if permitido else Color(1.0, 0.3, 0.3, 0.8)
			previsual_rango.color = Color(0.2, 0.95, 0.35, 0.13) if permitido else Color(1.0, 0.2, 0.2, 0.12)
			borde_previsual_rango.default_color = Color(0.35, 1.0, 0.45, 0.8) if permitido else Color(1.0, 0.35, 0.35, 0.8)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE and comenzado and not terminado:
			if colocando_torre:
				colocando_torre = false
				mostrar_mensaje("Construccion cancelada")
			elif menu_opciones.visible:
				menu_opciones.hide()
				menu_pausa.show()
			else:
				_alternar_pausa()
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_V and comenzado:
			_cambiar_velocidad()
	if not comenzado or terminado or get_tree().paused:
		return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT and colocando_torre:
			_intentar_colocar_torre(get_global_mouse_position())
			get_viewport().set_input_as_handled()
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			_seleccionar_torre(get_global_mouse_position())
			get_viewport().set_input_as_handled()

func _crear_previsual() -> void:
	# El circulo grande es el alcance REAL de una torre de nivel 1.
	# Se consulta Globals para que cambiarlo en globals.gd actualice la previsualizacion.
	previsual_rango = Polygon2D.new()
	var puntos_rango := PackedVector2Array()
	for i in range(65):
		var angulo := TAU * float(i) / 64.0
		puntos_rango.append(Vector2(cos(angulo), sin(angulo)) * Globals.torre_alcance_base)
	previsual_rango.polygon = puntos_rango.slice(0, 64)
	previsual_rango.z_index = 48
	previsual_rango.visible = false
	add_child(previsual_rango)

	borde_previsual_rango = Line2D.new()
	borde_previsual_rango.points = puntos_rango
	borde_previsual_rango.width = 2.0
	borde_previsual_rango.z_index = 49
	borde_previsual_rango.visible = false
	add_child(borde_previsual_rango)

	previsual = Polygon2D.new()
	var vertices := PackedVector2Array()
	for i in range(32):
		var angulo := TAU * float(i) / 32.0
		vertices.append(Vector2(cos(angulo), sin(angulo)) * 16.0)
	previsual.polygon = vertices
	previsual.z_index = 50
	previsual.visible = false
	add_child(previsual)

func _comenzar_juego() -> void:
	menu_inicio.hide()
	nombre_jugador = campo_nombre.text.strip_edges().left(24)
	if nombre_jugador.is_empty():
		nombre_jugador = "Jugador"
	comenzado = true
	get_tree().paused = false
	_comenzar_ronda()

func _comenzar_ronda() -> void:
	if terminado:
		return
	esperando_ronda = false
	esperando_entre_rondas = false
	Globals.oleada_actual += 1
	enemigos_a_generar = enemigos_base + Globals.oleada_actual * Globals.aumento_enemigos_por_ronda
	enemigos_generados = 0
	enemigos_vivos = 0
	danos_en_ronda = 0
	duracion_ronda = 0.0
	# Cada tick del temporizador genera un GRUPO, no un enemigo individual.
	timer_spawner.wait_time = maxf(Globals.intervalo_minimo_entre_enemigos, Globals.intervalo_entre_enemigos - float(Globals.oleada_actual - 1) * Globals.reduccion_intervalo_por_ronda)
	timer_spawner.start()
	var cantidad_grupo: int = _cantidad_por_grupo()
	mostrar_mensaje("¡Ronda %d/%d! Llegan grupos de hasta %d monstruos" % [Globals.oleada_actual, rondas_totales, cantidad_grupo])

func _cantidad_por_grupo() -> int:
	# Cada cierto número de rondas se suma un monstruo a cada grupo.
	var cada: int = maxi(1, Globals.rondas_por_aumento_grupo)
	var aumentos: int = (Globals.oleada_actual - 1) / cada
	return mini(Globals.enemigos_por_grupo_maximo, Globals.enemigos_por_grupo_base + aumentos)

func _on_timer_spawner_timeout() -> void:
	if terminado or enemigos_generados >= enemigos_a_generar:
		timer_spawner.stop()
		return

	# Varios enemigos aparecen en el mismo tick y siguen exactamente el mismo Path2D.
	# Los desplazamos unos píxeles sobre la ruta para que no se superpongan.
	var pendientes: int = enemigos_a_generar - enemigos_generados
	var cantidad: int = mini(_cantidad_por_grupo(), pendientes)
	for indice in range(cantidad):
		var numero_enemigo: int = enemigos_generados + 1
		var frecuencia_fuertes: int = maxi(Globals.fuertes_frecuencia_minima, Globals.fuertes_frecuencia_base - Globals.oleada_actual * Globals.fuertes_frecuencia_descenso)
		var tipo: int = 1 if Globals.oleada_actual >= Globals.fuertes_desde_ronda and numero_enemigo % frecuencia_fuertes == 0 else 0
		var enemigo = (escena_enemigo_fuerte if tipo == 1 else escena_enemigo).instantiate()
		camino.add_child(enemigo)
		enemigo.configurar(Globals.oleada_actual, tipo)
		enemigo.eliminado.connect(_enemigo_eliminado)
		enemigo.llego_al_final.connect(_enemigo_llego)
		enemigo.progress = float(indice) * Globals.separacion_enemigos_grupo
		enemigos_generados += 1
		enemigos_vivos += 1

	if enemigos_generados >= enemigos_a_generar:
		timer_spawner.stop()

func _enemigo_eliminado(recompensa: int, puntos: int) -> void:
	if terminado:
		return
	Globals.oro += recompensa
	Globals.puntuacion += puntos
	_enemigo_resuelto()

func _enemigo_llego() -> void:
	if terminado:
		return
	var danio: int = Globals.danio_enemigo_aldea + (1 if Globals.oleada_actual >= Globals.danio_extra_aldea_desde_ronda else 0)
	Globals.vida = maxi(0, Globals.vida - danio)
	danos_en_ronda += 1
	if Globals.vida == 0:
		_finalizar(false)
	else:
		_enemigo_resuelto()

func _enemigo_resuelto() -> void:
	enemigos_vivos = maxi(0, enemigos_vivos - 1)
	if terminado or esperando_ronda or enemigos_generados < enemigos_a_generar or enemigos_vivos > 0:
		return
	esperando_ronda = true
	timer_spawner.stop()
	var bono := Globals.bono_ronda_base + Globals.bono_ronda_incremento * Globals.oleada_actual
	Globals.oro += bono
	Globals.puntuacion += Globals.oleada_actual * 2
	if danos_en_ronda == 0:
		Globals.puntuacion += Globals.oleada_actual * 3
	if Globals.oleada_actual >= rondas_totales:
		_finalizar(true)
	else:
		mostrar_mensaje("¡Ronda superada! +%d oro. Preparacion: 8 segundos" % bono)
		esperando_entre_rondas = true
		await get_tree().create_timer(8.0, false).timeout
		if is_inside_tree() and not terminado:
			_comenzar_ronda()

func _comprar_torre() -> void:
	if terminado or not comenzado or get_tree().paused:
		return
	if Globals.oro < costo_torre:
		mostrar_mensaje("Necesitas %d de oro para construir" % costo_torre)
		return
	colocando_torre = not colocando_torre
	_cerrar_mejora()
	mostrar_mensaje("Clic izquierdo en el terreno verde" if colocando_torre else "Construccion cancelada")

func _intentar_colocar_torre(pos: Vector2) -> void:
	if Globals.oro < costo_torre:
		colocando_torre = false
		mostrar_mensaje("Oro insuficiente")
		return
	if not _posicion_valida(pos):
		mostrar_mensaje("Zona ocupada: elige cesped libre, lejos del camino y de otras torres")
		return
	var torre := escena_torre.instantiate()
	add_child(torre)
	torre.global_position = pos
	Globals.oro -= costo_torre
	colocando_torre = false
	mostrar_mensaje("Torre construida. Clic derecho para mejorar.")
	if previsual:
		previsual.hide()
		previsual_rango.hide()
		borde_previsual_rango.hide()

func _posicion_valida(pos: Vector2) -> bool:
	# Solo baldosas del terreno verde que existen en el fondo del mapa.
	var celda := fondo.local_to_map(fondo.to_local(pos))
	if fondo.get_cell_source_id(0, celda) == -1:
		return false
	# La capa Road tambien tiene cesped: no sirve para identificar zonas prohibidas.
	# Restringimos al area del mapa y protegemos la ruta real de los enemigos.
	var limites: Rect2i = fondo.get_used_rect()
	if not limites.has_point(celda):
		return false
	var longitud := camino.curve.get_baked_length()
	var recorrido := 0.0
	while recorrido <= longitud:
		var punto := camino.to_global(camino.curve.sample_baked(recorrido))
		if pos.distance_to(punto) < 27.0:
			return false
		recorrido += 12.0
	for torre in get_tree().get_nodes_in_group("Torres"):
		if pos.distance_to(torre.global_position) < 42.0:
			return false
	return true

func _seleccionar_torre(pos: Vector2) -> void:
	_cerrar_mejora()
	for torre in get_tree().get_nodes_in_group("Torres"):
		if torre.global_position.distance_to(pos) <= 32.0:
			torre_seleccionada = torre
			torre.seleccionar(true)
			panel_mejora.show()
			_actualizar_mejora()
			return

func _actualizar_mejora() -> void:
	if not is_instance_valid(torre_seleccionada):
		_cerrar_mejora()
		return
	var torre = torre_seleccionada
	texto_mejora.text = "TORRE NIVEL %d/3\nDaño: %.0f  |  Alcance: %.0f\nAtaques cada %.2f s" % [torre.nivel, torre.danio, torre.rango, torre.cadencia]
	boton_mejora.disabled = torre.nivel >= 3 or Globals.oro < torre.costo_mejora()
	boton_mejora.text = "Nivel maximo" if torre.nivel >= 3 else "Mejorar (%d oro)" % torre.costo_mejora()

func _mejorar_torre() -> void:
	if not is_instance_valid(torre_seleccionada):
		return
	if torre_seleccionada.mejorar():
		mostrar_mensaje("Torre mejorada al nivel %d" % torre_seleccionada.nivel)
	else:
		mostrar_mensaje("No se puede mejorar: revisa oro o nivel maximo")
	_actualizar_mejora()

func _cerrar_mejora() -> void:
	if is_instance_valid(torre_seleccionada):
		torre_seleccionada.seleccionar(false)
	torre_seleccionada = null
	if panel_mejora:
		panel_mejora.hide()

func mostrar_mensaje(texto: String) -> void:
	feedback = texto
	feedback_hasta = Time.get_ticks_msec() / 1000.0 + 4.0

func _actualizar_hud() -> void:
	etiqueta_oro.text = "ORO  %d" % Globals.oro
	etiqueta_vida.text = "ALDEA  %d/%d PV" % [Globals.vida, Globals.vida_inicial]
	boton_compra.text = "Torre (%d oro)%s" % [costo_torre, " [LISTO]" if colocando_torre else ""]
	boton_compra.disabled = terminado or not comenzado or Globals.oro < costo_torre
	barra_vida.value = Globals.vida
	if vida_mostrada != Globals.vida:
		vida_mostrada = Globals.vida
		var proporcion: float = clampf(float(Globals.vida) / maxf(1.0, float(Globals.vida_inicial)), 0.0, 1.0)
		# Verde con vida alta -> amarillo en media vida -> rojo en nivel critico.
		var color_critico := Color("e23c3c")
		var color_medio := Color("f2c14e")
		var color_sano := Color("37d46d")
		estilo_vida.bg_color = color_critico.lerp(color_medio, proporcion * 2.0) if proporcion < 0.5 else color_medio.lerp(color_sano, (proporcion - 0.5) * 2.0)
	etiqueta_puntuacion.text = "Puntos: %d   |   Velocidad: x%d" % [Globals.puntuacion, velocidad_juego]
	etiqueta_progreso.text = "Ronda: %d/%d   |   Enemigos: %d/%d   |   Tiempo: %02d:%02d" % [Globals.oleada_actual, rondas_totales, enemigos_generados, enemigos_a_generar, int(duracion_ronda / 60.0), int(duracion_ronda) % 60]
	etiqueta_estado.text = feedback if Time.get_ticks_msec() / 1000.0 < feedback_hasta else ("Preparando la siguiente oleada..." if esperando_ronda else "Defiende la aldea")
	if panel_mejora.visible:
		_actualizar_mejora()

func _crear_interfaz() -> void:
	# HUD en paneles separados: los textos nunca se dibujan sobre el camino.
	var original := hud.get_node_or_null("MarginContainer")
	if original:
		original.queue_free()
	var raiz := Control.new()
	raiz.name = "InterfazPartida"
	raiz.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(raiz)

	var superior := PanelContainer.new()
	superior.name = "BarraSuperior"
	superior.set_anchors_preset(Control.PRESET_TOP_WIDE)
	superior.offset_left = 10
	superior.offset_top = 8
	superior.offset_right = -10
	superior.offset_bottom = 88
	superior.add_theme_stylebox_override("panel", _estilo_hud())
	superior.mouse_filter = Control.MOUSE_FILTER_STOP
	raiz.add_child(superior)
	var columnas := HBoxContainer.new()
	columnas.add_theme_constant_override("separation", 20)
	superior.add_child(columnas)

	var reino := VBoxContainer.new()
	reino.custom_minimum_size = Vector2(195, 0)
	columnas.add_child(reino)
	etiqueta_oro = Label.new()
	etiqueta_oro.add_theme_color_override("font_color", Color("ffdc86"))
	reino.add_child(etiqueta_oro)
	etiqueta_vida = Label.new()
	reino.add_child(etiqueta_vida)
	barra_vida = ProgressBar.new()
	barra_vida.max_value = Globals.vida_inicial
	barra_vida.value = Globals.vida_inicial
	barra_vida.custom_minimum_size = Vector2(190, 10)
	barra_vida.show_percentage = false
	estilo_vida = StyleBoxFlat.new()
	estilo_vida.bg_color = Color("37d46d")
	estilo_vida.set_corner_radius_all(4)
	barra_vida.add_theme_stylebox_override("fill", estilo_vida)
	var fondo_vida := StyleBoxFlat.new()
	fondo_vida.bg_color = Color("442828")
	fondo_vida.set_corner_radius_all(4)
	barra_vida.add_theme_stylebox_override("background", fondo_vida)
	reino.add_child(barra_vida)

	var ronda_info := VBoxContainer.new()
	ronda_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columnas.add_child(ronda_info)
	etiqueta_progreso = Label.new()
	ronda_info.add_child(etiqueta_progreso)
	etiqueta_puntuacion = Label.new()
	ronda_info.add_child(etiqueta_puntuacion)

	var acciones := VBoxContainer.new()
	acciones.custom_minimum_size = Vector2(190, 0)
	columnas.add_child(acciones)
	boton_compra = Button.new()
	boton_compra.text = "CONSTRUIR TORRE"
	acciones.add_child(boton_compra)
	var instruccion := Label.new()
	instruccion.text = "Selecciona y haz clic en verde"
	instruccion.add_theme_font_size_override("font_size", 12)
	acciones.add_child(instruccion)

	var inferior := PanelContainer.new()
	inferior.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	inferior.offset_left = 10
	inferior.offset_right = -10
	inferior.offset_top = -65
	inferior.offset_bottom = -10
	inferior.add_theme_stylebox_override("panel", _estilo_hud())
	inferior.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(inferior)
	var abajo := VBoxContainer.new()
	inferior.add_child(abajo)
	etiqueta_estado = Label.new()
	etiqueta_estado.add_theme_color_override("font_color", Color("ffe085"))
	etiqueta_estado.clip_text = true
	abajo.add_child(etiqueta_estado)
	ayuda = Label.new()
	ayuda.text = "IZQ: construir    DER: mejorar torre    ESC: pausa/cancelar    V: velocidad"
	ayuda.add_theme_font_size_override("font_size", 12)
	abajo.add_child(ayuda)

	panel_mejora = PanelContainer.new()
	panel_mejora.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	panel_mejora.offset_left = -280
	panel_mejora.offset_right = -12
	panel_mejora.offset_top = -215
	panel_mejora.offset_bottom = -78
	panel_mejora.add_theme_stylebox_override("panel", _estilo_hud())
	var columna := VBoxContainer.new()
	panel_mejora.add_child(columna)
	texto_mejora = Label.new()
	columna.add_child(texto_mejora)
	boton_mejora = Button.new()
	boton_mejora.pressed.connect(_mejorar_torre)
	columna.add_child(boton_mejora)
	_agregar_boton(columna, "Cerrar mejoras", _cerrar_mejora)
	raiz.add_child(panel_mejora)
	panel_mejora.hide()

	menu_inicio = _crear_menu("KINGDOM DEFENSE", "El rey ha caido. Como heredero, protege la aldea durante %d rondas.\nConstruye torres y mejoralas con oro. La aldea tiene %d PV." % [rondas_totales, Globals.vida_inicial], ["JUGAR", "CONTROLES", "RANKING GLOBAL"])
	menu_inicio.get_meta("botones")[0].pressed.connect(_comenzar_juego)
	menu_inicio.get_meta("botones")[1].pressed.connect(_mostrar_controles)
	menu_inicio.get_meta("botones")[2].pressed.connect(_mostrar_ranking_inicio)
	var entrada_nombre := VBoxContainer.new()
	var titulo_nombre := Label.new()
	titulo_nombre.text = "Nombre para el ranking (máx. 24 caracteres):"
	entrada_nombre.add_child(titulo_nombre)
	campo_nombre = LineEdit.new()
	campo_nombre.text = "Jugador"
	campo_nombre.max_length = 24
	campo_nombre.placeholder_text = "Tu nombre"
	entrada_nombre.add_child(campo_nombre)
	menu_inicio.get_child(0).add_child(entrada_nombre)
	menu_pausa = _crear_menu("JUEGO EN PAUSA", "Tu reino sigue esperando tus ordenes.", ["CONTINUAR", "OPCIONES", "REINICIAR", "SALIR"])
	menu_pausa.get_meta("botones")[0].pressed.connect(_reanudar)
	menu_pausa.get_meta("botones")[1].pressed.connect(_abrir_opciones)
	menu_pausa.get_meta("botones")[2].pressed.connect(_reiniciar)
	menu_pausa.get_meta("botones")[3].pressed.connect(_salir)
	menu_pausa.hide()
	menu_opciones = _crear_menu("CONTROLES", "Izq.: construir y ubicar torre\nDer.: seleccionar torre y abrir mejoras\nESC: pausar o cancelar construccion\nV: alternar velocidad x1/x2/x4", ["VOLVER"])
	menu_opciones.get_meta("botones")[0].pressed.connect(_volver_opciones)
	menu_opciones.hide()
	# CR-01: consultar el ranking antes de comenzar, sin iniciar una partida.
	menu_ranking = _crear_menu("RANKING GLOBAL", "Consulta el TOP 10 en línea", ["VOLVER"])
	etiqueta_ranking_inicio = menu_ranking.get_meta("descripcion")
	menu_ranking.offset_top = -230
	menu_ranking.offset_bottom = 230
	menu_ranking.get_meta("botones")[0].pressed.connect(_volver_ranking_inicio)
	menu_ranking.hide()
	menu_final = _crear_menu("FIN DE PARTIDA", "", ["VOLVER A JUGAR", "SALIR"])
	boton_guardar_nube = _agregar_boton(menu_final.get_child(0), "GUARDAR PUNTUACIÓN EN LA NUBE", _enviar_puntuacion_nube)
	boton_ver_ranking = _agregar_boton(menu_final.get_child(0), "VER RANKING GLOBAL", _consultar_ranking_nube)
	etiqueta_nube = Label.new()
	etiqueta_nube.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	etiqueta_nube.custom_minimum_size = Vector2(0, 32)
	menu_final.get_child(0).add_child(etiqueta_nube)
	menu_final.offset_top = -260
	menu_final.offset_bottom = 260
	menu_final.get_meta("botones")[0].pressed.connect(_reiniciar)
	menu_final.get_meta("botones")[1].pressed.connect(_salir)
	menu_final.hide()

func _estilo_hud() -> StyleBoxFlat:
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.09, 0.13, 0.13, 0.92)
	estilo.border_color = Color(0.40, 0.64, 0.46, 0.9)
	estilo.set_border_width_all(1)
	estilo.set_corner_radius_all(9)
	estilo.content_margin_left = 14
	estilo.content_margin_right = 14
	estilo.content_margin_top = 8
	estilo.content_margin_bottom = 7
	return estilo

func _agregar_boton(columna: VBoxContainer, texto: String, accion: Callable) -> Button:
	var boton := Button.new()
	boton.text = texto
	columna.add_child(boton)
	boton.pressed.connect(accion)
	return boton

func _crear_menu(titulo: String, descripcion: String, textos: Array) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.process_mode = Node.PROCESS_MODE_ALWAYS
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -225
	panel.offset_right = 225
	panel.offset_top = -115
	panel.offset_bottom = 115
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 12)
	panel.add_child(columna)
	var encabezado := Label.new()
	encabezado.text = titulo
	encabezado.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	encabezado.add_theme_font_size_override("font_size", 25)
	columna.add_child(encabezado)
	var descripcion_label := Label.new()
	descripcion_label.text = descripcion
	descripcion_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	descripcion_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	columna.add_child(descripcion_label)
	var botones: Array[Button] = []
	for texto in textos:
		var boton := Button.new()
		boton.text = texto
		columna.add_child(boton)
		botones.append(boton)
	panel.set_meta("botones", botones)
	panel.set_meta("descripcion", descripcion_label)
	hud.add_child(panel)
	return panel

func _mostrar_controles() -> void:
	menu_inicio.hide()
	menu_opciones.show()

func _mostrar_ranking_inicio() -> void:
	menu_inicio.hide()
	menu_ranking.show()
	etiqueta_ranking_inicio.text = "Cargando ranking global..."
	servicio_ranking.consultar()

func _volver_ranking_inicio() -> void:
	menu_ranking.hide()
	menu_inicio.show()

func _alternar_pausa() -> void:
	if get_tree().paused:
		_reanudar()
	else:
		_cerrar_mejora()
		menu_pausa.show()
		get_tree().paused = true

func _reanudar() -> void:
	menu_pausa.hide()
	menu_opciones.hide()
	get_tree().paused = false

func _abrir_opciones() -> void:
	menu_pausa.hide()
	menu_opciones.show()

func _volver_opciones() -> void:
	menu_opciones.hide()
	if comenzado:
		menu_pausa.show()
	else:
		menu_inicio.show()

func _cambiar_velocidad() -> void:
	velocidad_juego = 2 if velocidad_juego == 1 else (4 if velocidad_juego == 2 else 1)
	Engine.time_scale = float(velocidad_juego)
	mostrar_mensaje("Velocidad de juego x%d" % velocidad_juego)

func _finalizar(victoria: bool) -> void:
	if terminado:
		return
	terminado = true
	partida_ganada = victoria
	puntuacion_enviada = false
	if etiqueta_nube != null:
		etiqueta_nube.text = "Ranking en línea disponible al configurar Supabase" if not servicio_ranking.configurado() else "Puedes publicar tu puntuación o consultar el ranking."
	colocando_torre = false
	_cerrar_mejora()
	timer_spawner.stop()
	var encabezado: Label = menu_final.get_child(0).get_child(0)
	header_text(victoria, encabezado)
	var descripcion: Label = menu_final.get_meta("descripcion")
	descripcion.text = "Puntuacion final: %d\nRondas completadas: %d/%d\nPV restantes: %d/%d" % [Globals.puntuacion, Globals.oleada_actual if victoria else maxi(0, Globals.oleada_actual - 1), rondas_totales, Globals.vida, Globals.vida_inicial]
	menu_final.show()
	get_tree().paused = true

func header_text(victoria: bool, encabezado: Label) -> void:
	encabezado.text = "¡REINO DEFENDIDO!" if victoria else "LA ALDEA HA CAIDO"

func _reiniciar() -> void:
	Engine.time_scale = 1.0
	get_tree().paused = false
	get_tree().reload_current_scene()

func _salir() -> void:
	Engine.time_scale = 1.0
	get_tree().paused = false
	get_tree().quit()

func _enviar_puntuacion_nube() -> void:
	if puntuacion_enviada:
		etiqueta_nube.text = "Ya enviaste esta puntuación."
		return
	boton_guardar_nube.disabled = true
	etiqueta_nube.text = "Enviando puntuación..."
	servicio_ranking.guardar(nombre_jugador, Globals.puntuacion, Globals.oleada_actual, Globals.vida, partida_ganada)

func _respuesta_guardar_nube(correcto: bool, mensaje: String) -> void:
	puntuacion_enviada = correcto
	boton_guardar_nube.disabled = correcto
	etiqueta_nube.text = mensaje

func _consultar_ranking_nube() -> void:
	boton_ver_ranking.disabled = true
	etiqueta_nube.text = "Cargando ranking global..."
	servicio_ranking.consultar()

func _respuesta_ranking_nube(correcto: bool, jugadores: Array, mensaje: String) -> void:
	boton_ver_ranking.disabled = false
	if not correcto:
		if menu_ranking.visible:
			etiqueta_ranking_inicio.text = mensaje
		else:
			etiqueta_nube.text = mensaje
		return
	var lineas: Array[String] = ["TOP 10 GLOBAL"]
	for i in range(mini(jugadores.size(), 10)):
		var jugador: Dictionary = jugadores[i]
		lineas.append("%d. %s — %d pts (R%d)" % [i + 1, str(jugador.get("nombre", "Jugador")), int(jugador.get("puntuacion", 0)), int(jugador.get("ronda", 0))])
	if jugadores.is_empty():
		lineas.append("Todavía no hay puntuaciones")
	if menu_ranking.visible:
		etiqueta_ranking_inicio.text = "\n".join(lineas)
	else:
		etiqueta_nube.text = "\n".join(lineas)
