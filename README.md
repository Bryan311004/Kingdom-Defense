# Kingdom Defense

Videojuego de estrategia **Tower Defense** desarrollado en **Godot 4** y **GDScript**. El jugador debe defender una aldea utilizando torres que atacan automáticamente a enemigos que avanzan en oleadas.

## Características
- 12 rondas con enemigos que avanzan por una ruta y aparecen en grupos.
- Construcción de torres, mejoras, economía y sistema de puntuación.
- Barra de salud, menús de inicio/pausa/resultado y visualización del alcance.
- Ranking global mediante **Godot `HTTPRequest` → HTTPS → Supabase Edge Function (TypeScript) → PostgreSQL**.
- Registro de jugador y partida, puntuación, ronda alcanzada y fecha.
- Consulta de ranking desde el menú principal y al finalizar (solicitud de cambio CR-01).

## Cómo ejecutar
1. Importa el archivo `project.godot` con el gestor de proyectos de Godot 4.
2. Comprueba en `Scripts/globals.gd` la URL HTTPS pública de la función `ranking`.
3. Ejecuta con **F5**. El juego puede ejecutarse sin acceso a Internet; solo las funciones de ranking requieren conexión.

## Estructura
- `Assets/`: sprites, tilesets y recursos gráficos.
- `Scenes/`: escenas de Godot.
- `Scripts/`: lógica del juego, torres, enemigos y cliente del ranking.
- `supabase/`: migración SQL y código de la Edge Function.
- `tests/`: pruebas automatizadas de validación del ranking.
- `docs/`: requisitos, diagramas, evidencias y documentación del GDD.
- `.github/workflows/`: validación automatizada en GitHub Actions.

## Pruebas
Para ejecutar los casos de validación de datos mediante Node.js 22+:

```bash
node --experimental-strip-types --test tests/validacion.test.mjs
```

Se documentaron 18 pruebas unitarias en el paquete de entrega. El resultado en GitHub Actions debe verificarse después de subir el proyecto completo. Las pruebas de Godot y Supabase se registran por separado.

## Seguridad
No se publican contraseñas ni claves administrativas. La clave `service_role` debe permanecer exclusivamente en Supabase. Las puntuaciones recibidas por la función se validan; la protección antitrampas de un ranking público sigue siendo limitada.

## Entrega académica
Proyecto del Game Design Document (GDD), apartados 7–10. La documentación y las evidencias deben reflejar los resultados reales de pruebas.

> Los recursos de terceros conservan sus licencias y créditos originales.
