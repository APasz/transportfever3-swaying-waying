# Swaying Waying — Guía para autores de vías

[🌐 Idiomas](../../README.md) · [Guía del jugador](README.md) · [Guía para autores de vehículos](vehicles.md)

La calidad de la vía cambia la intensidad y el ritmo del balanceo. La vía funciona sin Swaying Waying. No requiere importaciones ni dependencias.

## Categorías de vía

Añade una categoría a la lista `categories` del nivel superior del archivo `.street.lua`. Conserva las entradas existentes.

```lua
categories = { "tracks", "swaying_waying_rougher" },
```

| Categoría | Efecto |
| --- | --- |
| `swaying_waying_rough` | Fija el factor en 1,25. |
| `swaying_waying_smooth` | Fija el factor en 0,7. |
| `swaying_waying_rougher` | Multiplica el factor automático por 1,25. |
| `swaying_waying_smoother` | Multiplica el factor automático por 0,7. |

Los valores fijos tienen prioridad. Dos valores fijos generan un aviso y restauran el factor automático. Los multiplicadores incompatibles tienen el mismo efecto si no hay valor fijo.

## Respuesta automática

Al 100% de influencia, las vías sin etiquetas usan estos valores. El mod interpola entre los límites de velocidad.

| Límite (km/h) | Factor | Onda corta | Onda larga | Tercera onda |
| --- | --- | --- | --- | --- |
| ≤ 100 | 1,25× | 64% | 16% | 20% |
| 160 | 1× | 52% | 28% | 20% |
| ≥ 350 | 0,7× | 36% | 44% | 20% |

**Influencia de la vía** ajusta las diferencias respecto a 160 km/h, incluidas las categorías. **Desactivado** aplica esa respuesta en todas partes. Por encima del 100%, las diferencias aumentan. El factor combinado de vía y vehículo se limita a 0,35–2.

La transición es gradual con la distancia, sin reiniciar las fases. La inclinación depende por separado de la velocidad y la curvatura.

## Puentes y túneles

El vehículo recuerda la última vía normal. Las etiquetas de la estructura sustituyen a las de la línea y usan el factor de velocidad original. Sin historial, el mod busca en ambos sentidos y prefiere el límite mayor. Si falla, reintenta tras 100 m sin dejar de comprobar la vía actual.

## Probar la vía

1. Compara tramos con y sin etiqueta a igual velocidad y límite.
2. Ajusta **Influencia de la vía** al 100%. Vuelve a cargar la partida.
3. Cruza el límite en ambos sentidos. Comprueba la entrada en un túnel o puente.
4. Repite la prueba sin influencia de la vía. La diferencia debe desaparecer.

<!-- en: 58ad4b4ef462efea06a1476b0ac24d2c059b42f75765317bcd409ae74a5b8766 -->
