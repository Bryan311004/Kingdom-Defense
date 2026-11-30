# Registro de defectos y solicitud de cambio - Kingdom Defense

## Defectos documentados

| ID | Síntoma/origen | Corrección o control | Regresión | Estado verificable |
|---|---|---|---|---|
| D-01 | Torre leía `activo` en CharacterBody2D incorrecto (error Godot reportado) | Grupo enemigo solo en entidad PathFollow2D del juego, no el cuerpo | TC-11 | Reportado y corregido anteriormente; requiere revalidación en nueva versión |
| D-02 | Imposible construir en césped (validación rechazaba terrenos verdes) | Validar terreno y distancia al camino | TC-11 | Reportado corregido; confirmar en Godot |
| D-03 | Error de lectura en API por permisos `service_role` | Otorgar permisos explícitos a rol de servicio | TC-02 | Lectura confirmada con respuesta `ranking: []` en conversación anterior |
| D-04 | Modelo de datos anterior sin `id_partida` ni FK | Migración a `jugadores` y `partidas`; UUID por partida | TC-01, TC-08, TC-09 | Código preparado; despliegue y regresión pendientes |
| D-05 | Un reintento podría producir puntuaciones duplicadas | Conservación de UUID en cliente y `ON CONFLICT` controlado en backend | TC-08, TC-09 | Implementado en archivos; test real pendiente |
| D-06 | Ranking solo accesible al finalizar partida | CR-01, nuevo botón en menú principal | TC-12 | Implementado en código; prueba visual en Godot pendiente |

## CR-01: Consultar ranking global desde el menú principal

- **Solicitud:** Permitir que el jugador vea el TOP 10 sin completar primero una partida.
- **Motivo:** Facilitar la comparación y demostrar persistencia tras cerrar/abrir el juego.
- **Alcance:** `Scripts/lvl_1.gd` (nuevo botón, menú y callback de consulta). Se reutiliza `cloud_ranking.gd` sin duplicar peticiones.
- **Compatibilidad:** Mantiene botones `JUGAR`, `CONTROLES`, y el ranking del menú de resultados. El juego queda en pausa mientras se consulta.
- **Criterios de aceptación:** Consulta desde inicio; muestra TOP 10 real o error comprensible; VOLVER regresa al inicio; JUGAR inicia partida; ranking de resultados sigue funcionando.
- **Pruebas:** TC-03, TC-05, TC-11, TC-12. Ejecutar también las 18 pruebas automáticas.
- **GitHub:** Registro de cambios asociado a CR-01. La integración continua está definida en `.github/workflows/validacion.yml`; conservar como evidencia el commit y los resultados de las pruebas ejecutadas en GitHub Actions.
- **Estado:** Cambio realizado en archivos del proyecto, aún no confirmado en Godot ni subido a GitHub.
