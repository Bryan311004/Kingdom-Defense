# Registro de cambios — Kingdom Defense

Este documento resume características y correcciones de la versión actual. El historial verificable de cada publicación está disponible en los commits de GitHub; los cambios anteriores a la subida inicial no se presentan como commits del repositorio.

## Versión 0.1 — Estado funcional revisado (30 de noviembre de 2026)
### Funcionalidades
- 12 oleadas con generación de enemigos en grupos, torres con mejoras y puntuación.
- Menús de inicio, pausa, resultados y ranking global.
- Guardado y consulta de resultados mediante Godot, Supabase y PostgreSQL.
- Modelo de datos de jugadores y partidas con identificadores independientes.
- Visualización de alcance durante la construcción y barra de salud.

### Correcciones y calidad
- Corrección de selección del nodo enemigo y validación del terreno de construcción.
- Corrección de permisos de lectura del servicio remoto.
- Resolución del error de despliegue por dependencia `validacion.ts` ausente.
- Manejo de errores de conectividad sin cerrar el juego.
- 18 pruebas locales de validación ejecutadas correctamente.

### Solicitudes de cambio
- **CR-01:** Consulta del TOP 10 desde el menú principal, sin eliminar la consulta al terminar la partida. Registro: [issue #1](https://github.com/Bryan311004/Kingdom-Defense/issues/1).

### Pendientes de verificación
- Publicar el código completo y obtener una ejecución real del workflow de GitHub Actions.
- Confirmar los créditos y licencias específicas de los recursos externos.
- Realizar una prueba de regresión completa de las doce rondas en la versión publicada.
