# Assets y licencias

**No se ha descargado ningún asset externo.** Todo el contenido de este repositorio es original y se creó para este proyecto:

| Tipo | Origen | Licencia |
|---|---|---|
| Geometría 3D (tienda, muebles, furgoneta, coche, NPC, arma) | Primitivas de Godot (Box, Cylinder, Capsule, Sphere, Quad) montadas por código en `scripts/environment/*` y `scripts/npcs/npc_body.gd` | Original del proyecto |
| Texturas (`assets/textures/*.png`) | Generadas con `tools/gen_textures.py` (Python + Pillow): suelo, techo, ladrillo, asfalto, hormigón, carteles y etiquetas de productos con marcas inventadas | Original del proyecto |
| Sonidos (`assets/audio/*.wav`, 48) | Sintetizados con `tools/gen_audio.py` (Python + NumPy): disparo, pasos, puertas, cristal, caja registradora, alarma, sirena, ambientes, hilo musical original, voces sin palabras por síntesis de formantes, UI | Original del proyecto |
| Fuente | Fuente por defecto del motor Godot | MIT (motor Godot) |
| Motor | Godot Engine 4.4.1 | MIT. https://godotengine.org/license |

Los nombres de tiendas y marcas del juego ("Pelican Mart", "Crunchos", "Fizz Up", "R&J Plumbing", "Steelguard"…) son ficticios.

Para regenerar los assets: `python3 tools/gen_audio.py` y `python3 tools/gen_textures.py` (necesitan NumPy y Pillow).
