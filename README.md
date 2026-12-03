# OFF THE BOOKS — prototipo jugable 0.1

Prototipo 3D en primera persona de un atraco cooperativo, hecho en **Godot 4.4.1**. Esta versión es para un solo jugador.
Misión 1: **The Pelican Mart Job**, en una pequeña tienda de conveniencia de una ciudad estadounidense ficticia.

![Exterior](docs/screenshots/01_exterior.jpg)

| | |
|---|---|
| ![Entrada](docs/screenshots/02_entrance.jpg) | ![Mostrador](docs/screenshots/03_counter.jpg) |
| ![Atraco](docs/screenshots/08_heist_clerk.jpg) | ![Oficina](docs/screenshots/07_office.jpg) |

*Capturas reales del juego, renderizadas en la nube con GPU por software. En tu PC se verá igual o mejor.*

---

## Cómo jugar en Windows (la forma más rápida)

1. Descarga `release/OffTheBooks_Windows_v0.1.zip` de este repositorio: abre el archivo en GitHub y pulsa el botón **Download raw file**.
2. Descomprímelo en cualquier carpeta, por ejemplo `C:\Juegos\OffTheBooks\`.
3. Haz doble clic en `OffTheBooks.exe`.
4. Si aparece **"Windows protegió tu PC"** (SmartScreen), pulsa **Más información → Ejecutar de todas formas**. Sale porque el ejecutable no está firmado digitalmente, algo normal en builds de prueba.
5. En el menú, pulsa **PLAY**.

Requisitos: Windows 10/11 de 64 bits y una GPU compatible con Vulkan (tu RTX 3050 lo es). Conviene tener los drivers de NVIDIA actualizados.

## Cómo abrir el proyecto en Godot (para editarlo)

1. Instala **Godot 4.4.1 estándar** (no la versión .NET): https://godotengine.org/download/archive/4.4.1-stable/
2. Clona o descarga este repositorio.
3. Abre Godot → **Import** → selecciona `project.godot` → **Import & Edit**.
4. Pulsa **F5** (o el botón ▶) para jugar.

### Exportar tú mismo el .exe

1. En Godot: **Editor → Manage Export Templates → Download and Install** (versión 4.4.1).
2. **Project → Export…** → el preset "Windows Desktop" ya está configurado.
3. **Export Project** → guarda como `OffTheBooks.exe`. El paquete del juego va incrustado en el .exe (un solo archivo).

---

## Controles

| Tecla | Acción |
|---|---|
| **WASD** | Moverse |
| **Ratón** | Mirar |
| **Espacio** | Saltar |
| **Shift** | Correr |
| **Ctrl / C** | Agacharse |
| **E** | Interactuar / coger / soltar |
| **Mantener E** | Forzar la caja, abrir la caja fuerte, escapar en la furgoneta |
| **G** | Ponerse la máscara (empieza el atraco) |
| **Clic izquierdo** | Disparar / lanzar el objeto que llevas |
| **Clic derecho** | Apuntar (intimida a los NPC a los que apuntas) |
| **F** | Gritar "¡Todos al suelo!" (intimida a los NPC cercanos) |
| **R** | Recargar |
| **F1 / H** | Mostrar u ocultar la ayuda de controles |
| **F3** | Contador de FPS |
| **Esc** | Pausa: reanudar, reiniciar, calidad gráfica, sensibilidad del ratón, salir |

## La misión

1. **Reconoce la tienda**: entra sin máscara. Nadie sospecha de ti y el dependiente te saluda.
2. **Ponte la máscara [G]**: empieza el atraco y sacas el arma.
3. **Vacía la caja registradora**. Si el dependiente coopera (le apuntas o gritas), te la abre al instante. Si no, tienes que forzarla manteniendo E.
4. **Consigue la llave de la oficina**: cuelga en el tablero de llaves del almacén, o puedes exigírsela al dependiente rendido.
5. **Abre la caja fuerte** de la oficina del encargado: mantén E y ten en cuenta que hace ruido.
6. **Lleva las 2 bolsas de dinero a la furgoneta**: cógelas con E y suéltalas o lánzalas dentro de la parte trasera abierta.
7. **Escapa**: puerta del conductor de la furgoneta, mantén E.

Tensión y fracaso:
- Si el dependiente llega al **botón del pánico**, si un testigo **huye** de la tienda o si pulsas tú el botón, suena la **alarma** y empieza una **cuenta atrás de 2:30**. Si llega a 0, **BUSTED** (pierdes).
- Disparar a un civil lo deja **fuera de combate** (se desploma, sin sangre ni gore) y te descuenta **500 $** del botín final.
- Hay botín opcional: billetes de lotería, bote de propinas y el reloj del encargado.
- Al final verás una pantalla de resultados con tu parte y una valoración (PROFESSIONAL / SOLID / SLOPPY / AMATEUR HOUR).

Los NPC tienen personalidades distintas:

| NPC | Rol | Reacción |
|---|---|---|
| Raymond | Dependiente | Valiente: corre al botón del pánico |
| Denise y Kev | Clienta y fumador de fuera | Huyen y llaman a la policía |
| Marcus | Cliente | Se queda paralizado y se esconde |
| Walt y Tina | Cliente y reponedora | Curiosos: investigan los ruidos antes del atraco |

---

## Rendimiento

- Diseñado para hardware modesto. Todo es geometría simple: productos agrupados en MultiMesh, solo 4 luces con sombra, unas 25 físicas activas y 6 NPC con percepción a 5 Hz.
- **No he podido medir FPS reales**: la nube no tiene GPU, solo render por software. Pulsa **F3** en el juego para ver tus FPS.
- Si va lento: **Esc → Graphics: LOW**. Desactiva SSAO, glow, MSAA y sombras de la luna, y renderiza al 77 % con escalado FSR.

## Estructura del proyecto

```
project.godot            Configuración (Jolt Physics, Forward+, autoloads)
scenes/                  Escenas raíz (menú y partida). El nivel se construye por código.
scripts/
  systems/               Autoloads: Events (bus de señales), Sfx (audio), Game (estado)
  environment/           StoreBuilder (nivel + navegación), MatLib, BuildUtils, LevelProps
  player/                Player (movimiento), PlayerInteractor (rayo/coger), Weapon
  interactions/          Door, Prop, LootPickup, Register, Safe, GlassPane, Van…
  npcs/                  NPC (máquina de estados), NPCBody (cuerpo y poses)
  missions/              Mission (cadena de objetivos)
  ui/                    HUD, menú principal, pausa, pantalla final, estilo
  tests/                 autotest.gd (partida automática + capturas)
assets/audio/            48 sonidos generados por tools/gen_audio.py
assets/textures/         Texturas generadas por tools/gen_textures.py
tools/                   Generadores y scripts de prueba
release/                 ZIP con el ejecutable de Windows
docs/                    Informe de pruebas, multijugador, capturas
```

## Documentación

- [GAME_DESIGN_DOCUMENT.md](GAME_DESIGN_DOCUMENT.md): diseño del juego
- [DEVELOPMENT_ROADMAP.md](DEVELOPMENT_ROADMAP.md): próximos pasos
- [DECISIONS.md](DECISIONS.md): decisiones técnicas tomadas
- [ASSET_AND_LICENSES.md](ASSET_AND_LICENSES.md): origen de todos los assets
- [docs/TEST_REPORT.md](docs/TEST_REPORT.md): qué se ha probado y qué no
- [docs/MULTIPLAYER.md](docs/MULTIPLAYER.md): qué hay que cambiar para el cooperativo a 4

## Problemas conocidos (honestos)

- **El .exe no se ha ejecutado en un Windows real.** Se exportó con las plantillas oficiales de Godot 4.4.1, y su contenido se verificó cargándolo con Godot y pasando el test automático completo (45/45). Wine no funciona en el contenedor de la nube.
- Los NPC son figuras low-poly hechas con cápsulas y se animan por código, sin esqueleto. Al arrodillarse, las piernas atraviesan el suelo.
- La navegación de los NPC usa un grafo de puntos fijo. Pueden rozar estanterías o quedarse atascados un momento. Atraviesan los objetos físicos sueltos.
- No hay policía física: la policía es una cuenta atrás con sirena y luces. El jugador no puede recibir daño.
- El audio es procedural (sintetizado). Funciona, pero suena a placeholder. Los NPC "hablan" con bocadillos de texto y sonidos sin palabras.
- Solo unos 15 productos son físicos. El resto de los productos de las estanterías son decorado.
- Las puertas del baño y la salida de emergencia son decorativas (cerradas).
- No se guardan ajustes entre sesiones, como la sensibilidad o la calidad gráfica.
- Los agujeros de bala solo aparecen en superficies estáticas, no en puertas ni objetos.
