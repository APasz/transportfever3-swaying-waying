# Swaying Waying — Guía para autores de vehículos

[🌐 Idiomas](../../readme.md) · [Guía del jugador](readme.md) · [Guía para autores de vías](tracks.md)

La mayoría de los vehículos funcionan automáticamente. Conserva los metadatos y el transformador original. El modelo no requiere Swaying Waying. Añade los campos de los ejemplos a las tablas existentes.

## Etiquetas de funciones

Añade etiquetas a `metadata.transportVehicle.filterTags` en el archivo `.mdl`. Conserva las existentes.

```lua
filterTags = { "default", "swaying_waying_none" },
```

| Etiqueta | Efecto |
| --- | --- |
| `swaying_waying_none` | Deja intacto todo el modelo. Tiene prioridad. |
| `swaying_waying_only_camera` | Conserva el movimiento original. Omite las opciones de balanceo y permite solo cámaras estables. |
| `swaying_waying_no_camera` | Permite el balanceo sin añadir cámaras ni etiquetas de cámara. |

Las dos últimas juntas desactivan ambas funciones. Se respetan los ajustes del jugador. Con solo cámaras, **Estable** y **Ambas** permiten vistas estables, incluso en sus variantes adicionales. Las cámaras existentes se conservan.

## Respuesta del vehículo

Combina una etiqueta de intensidad con un perfil. Si hay etiquetas contradictorias, el mod avisa e ignora el par en conflicto.

```lua
filterTags = { "default", "swaying_waying_smoother", "swaying_waying_slow" },
```

| Etiqueta de intensidad | Factor |
| --- | --- |
| `swaying_waying_rougher` | 1,25× |
| `swaying_waying_smoother` | 0,7× |

| Perfil | Inicio (km/h) | Máximo (km/h) | Onda corta (m) | Tercera onda (m) |
| --- | --- | --- | --- | --- |
| `swaying_waying_quick` | 5 | 90 | 30 | 73 |
| Predeterminado | 8 | 120 | 40 | 97 |
| `swaying_waying_slow` | 18 | 160 | 56 | 137 |

Con **Activado**, la intensidad se mantiene al 5% desde 5 km/h hasta la velocidad inicial. Después aumenta hasta el máximo. **Balanceo independiente de la velocidad** omite este aumento. La onda larga siempre mide 65 m.

Con variación normal, los valores 0, 0,5 y 1 de `metadata.transportVehicle.comfortFactor` dan factores de 1,1, 1 y 0,9. Solo cuentan cargas que incluyan expresamente `PASSENGERS`. Los valores ausentes, automáticos (−1) o inválidos dan 1. Las fechas de disponibilidad no influyen.

El mantenimiento varía de 0,95 en el mejor estado a 1,1 en el peor. Antes de multiplicar los factores automáticos, el mod ajusta su diferencia respecto a 1. Las etiquetas de intensidad siempre se aplican íntegramente.

| Variación entre vehículos | Escala |
| --- | --- |
| Desactivado | 0% |
| Reducida | 50% |
| Normal | 100% |
| Aumentada | 150% |
| Fuerte | 200% |

## Una sola caja

Añade `swayingWaying` a `metadata`. Indica en `group` el nombre de un nodo. Debe aparecer exactamente una vez por nivel de detalle (LOD) activo.

```lua
swayingWaying = {
    sections = {
        { group = "body", lag = 0.0 },
    },
},
```

Solo se mueven los grupos indicados y sus descendientes aptos. Si falla una sección obligatoria en un LOD activo, el modelo permanece intacto.

## Vehículos articulados y ténderes

Define una sección por cada caja con movimiento independiente.

```lua
swayingWaying = {
    skipFromLod = 2,
    wheelbase = 12.0,
    sections = {
        { group = "engine_body", lag = 0.0 },
        { group = "tender_body", lag = 8.0, wheelbase = 8.0 },
    },
},
```

- Usa de 1 a 32 entradas consecutivas desde el índice 1. No anides secciones ni compartas nombres o alias.
- `lag` es una distancia finita obligatoria de 0 m o más. Usa 0 delante. Un desfase de 8 m toma la muestra 8 m atrás. La onda larga tiene en cuenta la orientación. Las secciones comparten la inclinación en curvas.
- Usa `wheelbase` para indicar la distancia entre apoyos (2–30 m). Es opcional y afecta al cabeceo y al movimiento vertical. El valor de sección prevalece sobre el del modelo. En su defecto se usan las posiciones de los bogies virtuales, el 65% de la longitud dentro de los límites o finalmente 10 m.

La detección automática requiere grupos de caja coherentes entre los LOD activos. Cada grupo necesita al menos dos apoyos. Los extremos deben distar entre 2 y 30 m. Los puntos medios de tramos adyacentes deben distar al menos 2 m. De lo contrario, los grupos aptos pueden compartir balanceo.

## Nombres por LOD

Usa un mapa `groupsByLod` no vacío para indicar distintos nombres. Solo admite LOD existentes, desde 0.

```lua
swayingWaying = {
    skipFromLod = 2,
    sections = {
        {
            group = "body",
            lag = 0.0,
            groupsByLod = {
                [0] = "body_high",
                [1] = "body_medium",
                [2] = "body_low",
            },
        },
    },
},
```

Los LOD omitidos usan `group`. Si el mapa está completo, basta un nombre lógico. Incluye los LOD inactivos si los accesorios necesitan anclajes sin animación.

## Pivote y ejes

El pivote usa X e Y del grupo en coordenadas del modelo. Los límites del modelo determinan Z. Para cambiarlo, indica tres coordenadas finitas en metros desde el origen del modelo. El pivote es común a todos los LOD.

```lua
swayingWaying = {
    sections = {
        {
            group = "offset_body",
            lag = 0.0,
            pivot = { x = 4.0, y = 0.0, z = 0.8 },
        },
    },
},
```

Con `axes = "model"`, X es longitudinal, Y transversal y Z apunta arriba. El mod compensa rotación, reflexión y escala. Para la orientación local usa `axes = "group"` con ejes ortogonales. El pivote conserva las coordenadas del modelo. Las transformaciones deben ser afines e invertibles.

## Piezas fijas

Selecciona `body`. Coloca los mecanismos fijos fuera del grupo. Las ramas con ejes de `metadata.railVehicle.config.axles` permanecen fijas.

```text
RootNode
  body
    body_mesh
    windows
    doors
  bogie_front
  bogie_rear
  fixed_mechanism
```

Los demás hijos heredan el movimiento. Selecciona directamente la caja si el padre contiene también los ejes. Un localizador vacío con nombre puede moverse si carece de hijos y animaciones.

Para la detección automática, sitúa la caja basculante al mismo nivel que los bogies. Añade directamente debajo la geometría rígida y las mallas deformables de accesorios. Cada malla necesita un hueso animado. Usa solo huesos terminales sin mallas ni colocación propia. Deja los fuelles fuera. Los enganches contiguos se mueven independientemente.

## Alcance del balanceo

`skipFromLod` indica el primer LOD sin balanceo. Usa de 1 al número de LOD, con o sin secciones. El valor 2 incluye los LOD 0 y 1. Se mantienen los intervalos más largos de las funciones originales. Antes de ampliar un transformador propio, comprueba cada LOD adicional.

La selección automática toma el límite `visibleTo` más próximo a 500 m, con un mínimo de 350 m. En caso de empate elige el menor. Si todos quedan por debajo de 350 m, admite todos los LOD. Sin distancias válidas usa el número de LOD. Respeta los límites personalizados.

Con fuelles deformables, el mod puede excluir los últimos LOD sin ejes. Los demás deben coincidir en caja y número de bogies y ejes. Los límites explícitos son estrictos. Las distancias de visibilidad no cambian.

## Transformadores y anclajes personalizados

Usa referencias por nombre. Los pivotes nuevos pueden invalidar índices guardados. El mod reenvía las funciones de actualización, partículas y emisión de modelos con sus parámetros. Si falta una función declarada, cancela la adaptación.

El mod conserva las suspensiones reconocidas en todos los LOD activos. USRA usa `sway` y `tender_sway` con `::/vehicle/shared/ani/tilt.ani`. AM415 usa `am_lift`, `am_pitch` y `am_roll` con los archivos `ani/am_*.ani` correspondientes. Usa la etiqueta de solo cámaras para permitir vistas.

Los valores numéricos de `seatProvider.seats[].group`, `particleSystem.emitters[].child` y `cameraConfig.positions[].group` cuentan nodos en preorden desde la raíz del LOD 0, con índice 0. Cada destino necesita un nombre único. Los números de `cargoEntry.seats` indican asientos desde 0. Evita huecos.

Usa el mismo nombre de anclaje de cámara en cada LOD. Compartirlo entre variantes de malla requiere marcos rígidos idénticos sin colocación propia, animación ni conflictos de nombres.

En cada entrada de `metadata.transformatorConfig.params.randomGroups` usa listas consecutivas de nombres de recursos en `models` y de nodos padre en `locators`. Una lista de modelos no vacía cuenta como parte de la caja. Solo estas referencias siguen automáticamente los anclajes móviles.

## Errores de configuración

Busca el modelo y el campo en `stdout.txt`. Los campos desconocidos y los valores inválidos impiden la adaptación. Reserva `metadata.transformatorConfig.params.swayingWaying` para el mod.

| Registro | Acción |
| --- | --- |
| `swayingWaying.sections[2].lag must be a finite distance >= 0 metres (got nil)` | Indica el desfase de la segunda sección. |
| `swayingWaying.sections[1] group 'body_medium' must occur exactly once in LOD 1 (found 0)` | Comprueba el nombre y las mayúsculas en el segundo LOD. |
| `has no movable body content` | Comprueba las ramas fijas con ejes. |

## Comprobar un modelo

Ejecuta estos comandos en el [repositorio](https://github.com/APasz/transportfever3-swaying-waying) con Python 3.10+ y Lua 5.2+. Los recursos tipados necesitan `tl`. El paquete del juego no incluye el comprobador.

```sh
python3 scripts/check_game_models.py /path/to/my_mod/content/vehicle/train/example.mdl --strict --verbose
```

```sh
python3 scripts/check_game_models.py /path/to/my_mod --dependency /path/to/required_mod --strict
```

- Omite el destino para comprobar el juego base. Las carpetas de mods requieren `mod.json`.
- Para un archivo independiente, usa `--namespace` si es necesario. Repite `--dependency` por cada proveedor adicional.
- Selecciona la instalación con `--game-dir` o `TPF3_GAME_DIR`. Usa `--verbose` para ver los detalles por LOD.

La comprobación falla por errores de carga, cambios de geometría o materiales en reposo o ausencia de modelos ferroviarios. `--strict` también rechaza avisos y modelos ferroviarios omitidos. Admite exclusiones explícitas, modelos de solo cámaras y suspensiones reconocidas. No genera cámaras.

Prueba ambos sentidos y los cambios de LOD en el juego. Comprueba ruedas, articulaciones, puertas, asientos, rótulos, partículas y cámaras con los mods previstos.

<!-- en: de9f410c0c09975adea24a59dfad381b742c3d4ac0f4c182f8cbf5323f791d0b -->
