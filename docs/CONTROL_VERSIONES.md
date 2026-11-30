# Control de versiones y flujo de trabajo

## Repositorio
- URL: https://github.com/Bryan311004/Kingdom-Defense
- Rama principal: `main`.
- Rama de documentación: `docs/apartado-11`.
- Visibilidad: según la configuración del propietario. Para que el docente revise un repositorio privado, debe recibir acceso de lectura o una invitación al repositorio.

## Flujo utilizado
1. Se crea una rama desde `main` para cambios acotados.
2. Se realizan commits descriptivos que indiquen qué se añadió o corrigió.
3. Se abre una solicitud de incorporación (pull request) con descripción, archivos afectados y criterios de aceptación.
4. Se comprueban pruebas y cambios. Después se integra en `main`.
5. Se documentan las modificaciones en `CHANGELOG.md`.

El flujo no implica contribuciones de otras personas si GitHub no las registra; la participación del equipo debe acreditarse mediante commits, incidencias o revisiones propios.

## Convención de commits
- `feat:` nueva funcionalidad.
- `fix:` corrección de defecto.
- `docs:` documentación.
- `test:` pruebas.
- `chore:` mantenimiento.

## Seguimiento de tareas
- GitHub Issues recoge solicitudes de cambio y defectos.
- **CR-01:** https://github.com/Bryan311004/Kingdom-Defense/issues/1
- Las tareas se cierran únicamente después de validar sus criterios de aceptación.

## Evidencia requerida para la entrega
1. Captura del repositorio con `project.godot`, `Scenes`, `Scripts`, `Assets`, `supabase` y `tests`.
2. Captura del historial de commits con mensajes descriptivos.
3. Captura de la rama y del pull request asociado.
4. Captura del issue CR-01.
5. Captura de GitHub Actions con ejecución real y resultado, una vez subido el código.
6. Captura de acceso de revisión docente, si el repositorio está privado.

## Protección de datos
Los archivos temporales de Godot y los secretos no se versionan. Se permite publicar una URL pública de Edge Function, nunca claves privadas, contraseñas, tokens administrativos ni archivos de respaldo que contengan datos personales.
