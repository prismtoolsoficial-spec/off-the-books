# Registro de decisiones

| # | Decisión | Motivo | ¿Reversible? |
|---|---|---|---|
| 1 | **Godot 4.4.1 estable** | Versión estable y madura. Incluye Jolt Physics integrado | Sí: el proyecto abre en 4.4.x y 4.5 |
| 2 | **GDScript** | Lo pide la especificación. No requiere el SDK de .NET | — |
| 3 | **Jolt Physics** como motor 3D | Física más estable para props apilados y colisiones | Sí: una línea en `project.godot` |
| 4 | **Nivel construido por código** (StoreBuilder) en vez de un `.tscn` gigante | Se puede generar y revisar sin editor, y es fácil de iterar. Coste: el editor muestra la escena vacía hasta ejecutarla | Sí: se puede "hornear" a `.tscn` más adelante |
| 5 | **Assets 100 % originales y generados** (Python + primitivas) | Sin riesgo de licencias y sin dependencias externas | Sí: sustituibles por assets CC0 |
| 6 | **Navegación con AStar3D sobre waypoints** | Determinista, barata y fiable en una tienda pequeña. NavMesh generado en tiempo de ejecución era más arriesgado para una noche | Sí: interfaz `go_to(nombre)` aislada |
| 7 | **Disparos incluidos, violencia no gráfica** | Lo pidió el usuario. Los civiles alcanzados "caen" sin sangre y penalizan el botín | — |
| 8 | **La policía es un temporizador** | Una IA de combate completa ponía en riesgo la demo de esta noche | Sí |
| 9 | **Bus de eventos global** (`Events`) | Desacopla los sistemas y deja un único punto para replicar por red | — |
| 10 | **Puertas: el cuerpo físico es lo que rota** | Con Jolt, girar el nodo padre de un AnimatableBody3D no movía su colisión (detectado por el test) | — |
| 11 | **Exe con PCK incrustado** | Un único archivo, más fácil para empezar | Sí: preset de exportación |
| 12 | **El .exe va en un ZIP dentro del repo (`release/`)** | Esta sesión no puede crear GitHub Releases (403) y el .exe sin comprimir (99 MB) roza el límite de 100 MB de GitHub | Moverlo a Releases cuando sea posible |
| 13 | **Repositorio público** | Ya se creó así. El usuario confirmó que le da igual | Se cambia en GitHub → Settings |
| 14 | Docs para el usuario en español, código y comentarios en inglés | Comunicación con el usuario en español. Inglés estándar en el código | — |
