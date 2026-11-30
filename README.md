# Kingdom Defense

**Kingdom Defense** es un videojuego de estrategia tipo Tower Defense, desarrollado en **Godot 4**. El jugador protege una aldea de oleadas de enemigos colocando y mejorando torres. Incluye economía, puntuación por partida y clasificación global.

**Desarrollador único:** Bryan Antonio Cabrera Sanchez ([Bryan311004](https://github.com/Bryan311004)).  
**Responsabilidades:** diseño y planificación del videojuego, programación en Godot, integración con Supabase, pruebas, control de versiones y documentación. El proyecto se desarrolla individualmente.

## Funcionalidades

- 12 rondas con enemigos normales y fuertes que pueden aparecer en grupos.
- Construcción en zonas verdes, previsualización del alcance y mejoras de torres.
- Economía, puntuación, salud de la aldea, pausa y pantallas de victoria/derrota.
- Cambio de velocidad **x1 / x2 / x4** mediante **V**.
- Guardado de puntuaciones y consulta del **TOP 10** desde el menú principal o los resultados.
- Gestión de fallos de conexión sin cerrar la partida.

## Tecnologías y requisitos

| Componente | Tecnología |
|---|---|
| Motor | Godot Engine 4; `project.godot` declara característica **4.7** |
| Lenguaje del juego | GDScript |
| Renderizado | GL Compatibility |
| Plataforma principal | Windows (teclado y ratón) |
| Comunicación de nube | `HTTPRequest` de Godot, HTTPS y JSON |
| API | Supabase Edge Functions / TypeScript |
| Base de datos | PostgreSQL de Supabase |
| Pruebas de validación | Node.js **22** (sin dependencias npm adicionales) |
| Servicio remoto | Internet necesario solo para guardar o consultar el ranking |

## Descargar y ejecutar

1. Descarga o clona este repositorio con GitHub Desktop o `git clone`.
2. Abre Godot 4 compatible con la característica 4.7 declarada en el proyecto.
3. En el administrador de proyectos, elige **Importar** y selecciona el archivo **`project.godot`** de la carpeta raíz.
4. Espera a que se importen los recursos y pulsa **F5**.
5. Si vas a utilizar un proyecto propio de Supabase, configura la URL pública de la función en `Scripts/globals.gd`, variable `cloud_api_url`.

No es necesario abrir ni extraer un ZIP desde el importador de Godot cuando la carpeta del repositorio ya está descargada.

## Controles

| Acción | Control |
|---|---|
| Seleccionar / construir una torre | Clic izquierdo (en zona permitida) |
| Seleccionar una torre / abrir mejoras | Clic derecho |
| Pausar o cancelar construcción | Esc |
| Cambiar velocidad de juego x1 / x2 / x4 | V |
| Comprar torre / navegar menús | Botones de la interfaz |

El HUD muestra oro, salud, ronda, puntuación y estado del sistema.

## Configurar Supabase sin exponer claves

La arquitectura es **Godot → HTTPS → Edge Function `ranking` → PostgreSQL**.

1. Crea un proyecto Supabase.
2. En **SQL Editor**, ejecuta `supabase/schema.sql` si la base aún no existe. Para el modelo nuevo, ejecuta después `supabase/migracion_09_jugadores_partidas.sql`, conservando antes un respaldo de puntuaciones antiguas.
3. Despliega `supabase/functions/ranking/index.ts` y `validacion.ts` como una misma función llamada `ranking` (ambos archivos en la misma carpeta). Si se utiliza una versión de archivo único, la validación queda incorporada en `index.ts`.
4. Configura la autenticación de la función de acuerdo con su implementación. Esta API pública no pide inicio de sesión al jugador; se deben aplicar límites de solicitudes y controles adicionales si se publica a gran escala.
5. En `Scripts/globals.gd`, establece **solo la URL pública HTTPS** del endpoint: `https://PROYECTO.supabase.co/functions/v1/ranking`.
6. **Nunca** incluyas la contraseña de PostgreSQL, la clave `service_role` ni otros secretos en Godot, archivos versionados o el historial de Git. Las credenciales administrativas se mantienen únicamente en el entorno seguro del servidor.

La política RLS limita el acceso directo de los clientes a las tablas. La función aplica validaciones de entrada antes del registro de resultados.

## Pruebas y verificación del ranking

Para ejecutar las **18 pruebas unitarias** de validación:

```bash
node --experimental-strip-types --test tests/validacion.test.mjs
```

Con el repositorio completo, el flujo de GitHub Actions definido en `.github/workflows/validacion.yml` ejecuta las pruebas en cada `push` o pull request. El resultado debe verificarse en la pestaña **Actions**.

Para probar la integración: ejecuta una partida, registra un alias y guarda el resultado; consulta el TOP 10, abre Supabase Table Editor (`public.jugadores` y `public.partidas`) y comprueba el registro. Cierra/reabre el juego y verifica que la puntuación se conserva. Desconecta Internet y comprueba que aparece un aviso sin interrumpir el juego.

## Estructura del proyecto

```text
Assets/                            Recursos visuales
Scenes/                            Escenas de Godot
Scripts/                           Lógica del juego y cliente HTTP
supabase/                          SQL y función remota
tests/                             Pruebas de validación
docs/                              Documentación técnica y evidencias
.github/workflows/                Pruebas automáticas en GitHub
project.godot                      Configuración del juego
```

## Limitaciones conocidas

- El ranking público no impide por completo que un cliente manipulado envíe puntajes falsos; requiere medidas adicionales antitrampas.
- Las funciones remotas dependen de la disponibilidad de Supabase y de la conexión a Internet; el modo de juego local sigue siendo utilizable.
- La versión objetivo del proyecto se identifica en `project.godot`; abrirla con una versión anterior del motor puede provocar incompatibilidades.
- Las licencias concretas de algunos recursos externos deben verificarse antes de distribuir comercialmente el juego.

## Versionado, incidencias y recursos

- [Registro de cambios](CHANGELOG.md)
- [Flujo de trabajo en GitHub](docs/CONTROL_VERSIONES.md)
- [CR-01: ranking en el menú principal](https://github.com/Bryan311004/Kingdom-Defense/issues/1)
- [Créditos y licencias de recursos](docs/RECURSOS_Y_LICENCIAS.md)

Los gráficos procedentes de paquetes de terceros se acreditarán con los nombres y licencias originales de sus autores; consultar el documento de recursos antes de una distribución pública.
