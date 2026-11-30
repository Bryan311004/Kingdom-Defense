extends Node
# Lógica de acceso a datos aislada del juego. Sin claves privadas en Godot.
signal puntuacion_guardada(correcto: bool, mensaje: String)
signal ranking_recibido(correcto: bool, jugadores: Array, mensaje: String)

var endpoint: String = ""
var id_partida: String = ""
var _peticion_guardar: HTTPRequest
var _peticion_ranking: HTTPRequest
var _enviando: bool = false
var _consultando: bool = false

func _ready() -> void:
    process_mode = Node.PROCESS_MODE_ALWAYS
    id_partida = _crear_uuid_v4()
    _peticion_guardar = HTTPRequest.new()
    _peticion_guardar.process_mode = Node.PROCESS_MODE_ALWAYS
    _peticion_guardar.timeout = 12.0
    add_child(_peticion_guardar)
    _peticion_guardar.request_completed.connect(_guardar_completado)
    _peticion_ranking = HTTPRequest.new()
    _peticion_ranking.process_mode = Node.PROCESS_MODE_ALWAYS
    _peticion_ranking.timeout = 12.0
    add_child(_peticion_ranking)
    _peticion_ranking.request_completed.connect(_ranking_completado)

func _crear_uuid_v4() -> String:
    var bytes: PackedByteArray = Crypto.new().generate_random_bytes(16)
    bytes[6] = (int(bytes[6]) & 15) | 64
    bytes[8] = (int(bytes[8]) & 63) | 128
    var hex: String = bytes.hex_encode()
    return "%s-%s-%s-%s-%s" % [hex.substr(0, 8), hex.substr(8, 4), hex.substr(12, 4), hex.substr(16, 4), hex.substr(20, 12)]

func configurado() -> bool:
    return endpoint.begins_with("https://") and endpoint.contains(".supabase.co/functions/v1/ranking")

func guardar(nombre: String, puntuacion: int, ronda: int, vida: int, victoria: bool) -> void:
    if _enviando:
        puntuacion_guardada.emit(false, "Ya hay un guardado en curso")
        return
    if not configurado():
        puntuacion_guardada.emit(false, "Configura Globals.cloud_api_url con la URL HTTPS")
        return
    # No regenerar el ID cuando hay un error: reintentar sin crear duplicados.
    var datos := {"id_partida": id_partida, "nombre": nombre.strip_edges(), "puntuacion": puntuacion, "ronda": ronda, "vida": vida, "victoria": victoria}
    _enviando = true
    var error := _peticion_guardar.request(endpoint, PackedStringArray(["Content-Type: application/json"]), HTTPClient.METHOD_POST, JSON.stringify(datos))
    if error != OK:
        _enviando = false
        puntuacion_guardada.emit(false, "No se pudo iniciar el envío (%d)" % error)

func consultar() -> void:
    if _consultando:
        ranking_recibido.emit(false, [], "Ya hay una consulta en curso")
        return
    if not configurado():
        ranking_recibido.emit(false, [], "Configura Globals.cloud_api_url con la URL HTTPS")
        return
    _consultando = true
    var error := _peticion_ranking.request(endpoint, PackedStringArray(), HTTPClient.METHOD_GET)
    if error != OK:
        _consultando = false
        ranking_recibido.emit(false, [], "No se pudo iniciar la consulta (%d)" % error)

func _guardar_completado(resultado: int, codigo: int, _cabeceras: PackedStringArray, cuerpo: PackedByteArray) -> void:
    _enviando = false
    if resultado != HTTPRequest.RESULT_SUCCESS:
        puntuacion_guardada.emit(false, "No hay conexión. Puedes reintentar el guardado.")
        return
    if codigo >= 200 and codigo < 300:
        var datos: Variant = JSON.parse_string(cuerpo.get_string_from_utf8())
        if datos is Dictionary and datos.get("guardado") == true:
            puntuacion_guardada.emit(true, "Puntuación ya registrada (sin duplicar)" if datos.get("duplicado", false) else "¡Puntuación guardada en la nube!")
        else:
            puntuacion_guardada.emit(false, "Respuesta de guardado inesperada")
    else:
        puntuacion_guardada.emit(false, "No se guardó la puntuación (HTTP %d). Reintenta." % codigo)

func _ranking_completado(resultado: int, codigo: int, _cabeceras: PackedStringArray, cuerpo: PackedByteArray) -> void:
    _consultando = false
    if resultado != HTTPRequest.RESULT_SUCCESS:
        ranking_recibido.emit(false, [], "Sin Internet. Intenta consultar otra vez.")
        return
    if codigo < 200 or codigo >= 300:
        ranking_recibido.emit(false, [], "No se pudo consultar el ranking (HTTP %d)" % codigo)
        return
    var datos: Variant = JSON.parse_string(cuerpo.get_string_from_utf8())
    if datos is Dictionary and datos.get("ranking") is Array:
        ranking_recibido.emit(true, datos["ranking"], "")
    else:
        ranking_recibido.emit(false, [], "Respuesta del servidor no válida")
