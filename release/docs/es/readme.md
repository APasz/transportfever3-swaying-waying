# Swaying Waying — Guía del jugador

[🌐 Idiomas](../../readme.md) · [Guía para autores de vehículos](vehicles.md) · [Guía para autores de vías](tracks.md)

El mod añade balanceo visual, inclinación hacia el exterior de las curvas y cámaras opcionales a trenes, coches, vagones y tranvías. El rendimiento del vehículo no cambia. Activa el mod al iniciar o cargar una partida. **Vuelve a cargar la partida después de cambiar los ajustes.**

## Ajustes

| Ajuste | Predeterminado | Efecto |
| --- | --- | --- |
| Modo de balanceo | Activado | **Desactivado** elimina el balanceo y la inclinación en curvas. |
| Cámaras a bordo | Desactivadas | Elige una vista por vehículo compatible. |
| Intensidad del balanceo | 1× | Intensidad conjunta de los tres ejes (0,25× a 2×). |
| Balance lateral | 1× | Oscilación lateral (desactivada a 2×). |
| Balance longitudinal | 1× | Los extremos suben y bajan en sentidos opuestos (desactivado a 2×). |
| Movimiento vertical | 1× | Desplazamiento vertical de toda la caja (desactivado a 2×). |
| Intensidad de inclinación en curvas | 1× | Inclinación hacia fuera independiente del balanceo (desactivada a 2×). |
| Balanceo en recta / curva | 100 / 100 | Porcentaje de balanceo en rectas y curvas. |
| Intervalo de muestreo de curvas | 1 m | Distancia entre mediciones de curvatura. |
| Influencia de la vía | 100% | Efecto de la calidad de la vía en la intensidad y el ritmo (desactivado a 150%). |
| Intervalo de muestreo de vía | 5 m | Distancia entre comprobaciones de la vía. |
| Variación entre vehículos | Normal | Efecto de la comodidad y el mantenimiento. |
| Registro detallado de modelos | Desactivado | Registra las piezas móviles de cada nivel de detalle (LOD). |
| Uso de memoria | Estándar | Número de historiales de vehículos que se conservan. |

Por debajo de 5 km/h, ambos efectos disminuyen hasta desaparecer en ambos sentidos. **Activado** empieza al 5% a 5 km/h. El perfil normal alcanza el máximo a 120 km/h. **Balanceo independiente de la velocidad** usa la intensidad máxima desde 5 km/h. El ritmo depende de la distancia y la inclinación de la velocidad.

El factor de cada eje multiplica la **Intensidad del balanceo**. Para conservar solo la inclinación, mantén activo el **Modo de balanceo**. Desactiva los tres ejes.

**100 / 0** mantiene el balanceo en rectas y lo elimina en curvas de radio de hasta 1000 m. **0 / 100** invierte el efecto. Las curvas suaves usan valores intermedios. La media cubre 40 m delante y detrás. Las curvas opuestas pueden compensarse. Sin datos de curvatura, hay balanceo normal sin inclinación.

Los intervalos cortos siguen mejor los cambios. Los largos ahorran CPU, pero pueden causar saltos visibles. Ambos controles ofrecen Cada fotograma / 1 m / 3 m / 5 m / 10 m / 15 m.

Por defecto, una vía de 160 km/h da un balanceo normal. A 100 km/h aumenta un 25% y a 350 km/h disminuye un 30%. Al desactivar **Variación entre vehículos** se omiten la comodidad de los pasajeros y el mantenimiento. Se mantienen las etiquetas del vehículo.

## Cámaras a bordo

| Modo | Vistas disponibles |
| --- | --- |
| Desactivadas | Solo las cámaras existentes. |
| Estable | Sigue al vehículo sin balanceo añadido. Las pendientes y la inclinación propia pueden afectar a la vista. |
| Balanceo | Sigue la caja en movimiento. Requiere balanceo. |
| Ambas | Compara ambas vistas desde la misma posición en reposo. Sin balanceo solo queda la vista estable. |

El mod conserva las cámaras existentes y reutiliza las vistas equivalentes. Elige un puesto de tripulación o, si hace falta, una cámara existente.

Los modos como **Ambas + Extra** prueban, por orden, un puesto de tripulación, un asiento de pasajero, una cámara existente y una vista exterior. Esta mira hacia delante desde la parte trasera, 0,5 m por encima del vehículo y su carga. El mod omite las vistas sin anclaje seguro.

## Compatibilidad

- **Cayde's Track Cant** es incompatible. Desactiva uno de los dos mods.
- En **James' Reusable US Assets**, desactiva **Enable Railcar Swaying** para evitar el doble balanceo.
- Real Track Cant, Realistic Environment Pro y Auto Passenger Cameras son opcionales. Funcionan en ambos órdenes de carga. Otros mods pueden sustituir la lista de cámaras.

## Solución de problemas

- El balanceo puede cesar en los LOD lejanos. Los ajustes gráficos afectan a la distancia de cambio. Los autores pueden desactivar el movimiento o las cámaras.
- En vagones sin cabina, prueba **Ambas + Extra**.
- Si el registro indica un límite de historiales, aumenta **Uso de memoria** si es posible.

Activa **Registro detallado de modelos**. Vuelve a cargar la partida. Busca en `stdout.txt` la ruta del archivo `.mdl`. Antes de reiniciar, copia el registro de `crash_dump` en la carpeta de datos del usuario. Tras un fallo, usa la copia con fecha y hora. Incluye vehículo, ajustes, pasos y registro en el informe.

<!-- en: 53f9a3327f4f27d9f0ef6c25cab1f748eeb7c712b222b92a7ed69305053756ec -->
