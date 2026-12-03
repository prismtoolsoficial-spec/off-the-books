# Hoja de ruta

## Siguiente sprint (prioridad alta)
1. **Probar en tu PC**: FPS con F3 en calidad HIGH y LOW, y cualquier fallo de controles o colisión.
2. **Modelos de personajes reales**: sustituir las cápsulas por humanoides riggeados (por ejemplo Mixamo o Quaternius, con licencia CC0) con AnimationTree.
3. **Navegación**: pasar del grafo AStar3D a NavigationRegion3D horneado, con avoidance entre NPC.
4. **Policía**: llegada física (coches, agentes con IA básica) en lugar de solo la cuenta atrás. Estados de asalto.
5. **Audio**: sustituir los sonidos procedurales por grabaciones con licencia (Freesound CC0/CC-BY) y añadir voces de NPC.

## Medio plazo
- Multijugador cooperativo para 4 (ver `docs/MULTIPLAYER.md`): MultiplayerSynchronizer y autoridad del host.
- Rehenes: atar con bridas y moverlos.
- Equipamiento: elegir la máscara, herramientas (taladro, palanca) y armas no letales.
- Sigilo: cámaras CCTV funcionales (las cúpulas ya están colocadas), ruido de pasos y desactivar alarmas.
- Opciones persistentes (sensibilidad, gráficos, audio, FOV) y reasignación de teclas.
- Segunda localización: casa de empeños o gasolinera.

## Largo plazo
- Campaña con mapa de la ciudad y gestión de la banda.
- Personalización de personajes.
- Assets de entorno modelados (Blender) sustituyendo a las primitivas.
