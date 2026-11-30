extends Node
# Escuchar ESC aun con el arbol pausado; el juego permanece detenido.
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

func _unhandled_input(event: InputEvent) -> void:
	if not get_tree().paused:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		var juego = get_tree().current_scene
		if juego == null or not juego.comenzado or juego.terminado:
			return
		if juego.menu_opciones.visible:
			juego._volver_opciones()
		else:
			juego._reanudar()
		get_viewport().set_input_as_handled()
