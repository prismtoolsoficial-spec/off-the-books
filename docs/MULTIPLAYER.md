# Preparación para el cooperativo a 4

Esta noche **no se ha implementado red**. Sí se ha diseñado el código para que añadirla no obligue a reescribirlo.

## Lo que ya ayuda
- **Estado central en `Game`** (botín, alarma, temporizador, flags): en red pasa a ser propiedad del host y se replica.
- **Bus `Events`**: todos los sucesos importantes (disparo, ruido, alarma, botín, NPC abatido) pasan por señales. Es el punto natural para convertirlos en RPC.
- **Interacciones con una API común** (`get_prompt / get_hold_time / interact(player)`): reciben el jugador como parámetro, sin suponer que solo hay uno.
- **Los NPC deciden en un solo sitio** (`_threat`, `on_aimed_at`, `on_shout`): basta con ejecutarlo solo en el host.
- **Fábrica de props** (`LevelProps`): punto único para spawnear objetos en red con MultiplayerSpawner.

## Cambios necesarios por sistema
| Sistema | Cambio |
|---|---|
| `Player` | Instanciar uno por peer. Solo el dueño procesa la entrada (`is_multiplayer_authority`) y la posición se sincroniza con MultiplayerSynchronizer. La cámara y el HUD, solo en local |
| `NPC._get_player()` | Ahora busca "el" jugador. Debe elegir el **jugador más cercano o visible** (grupo `player`) |
| `NPC` (IA) | Se ejecuta solo en el host. Se replican estado, posición y pose |
| `PlayerInteractor` | La interacción se convierte en petición al host (`rpc_id(1, "request_interact", path)`) y el host valida la distancia |
| Props sostenidos | El host da autoridad temporal sobre el RigidBody a quien lo coge o lo simula él con el objetivo del cliente |
| `Weapon.fire` | El cliente predice el efecto visual y el host resuelve el rayo, los impactos y las reacciones |
| `Game` / `Mission` | Solo en el host. Se replican objetivo, botín y temporizador |
| `Door`, `Safe`, `Register`, `GlassPane` | Estado replicado (abierta, saqueada, rota) con sincronización al conectarse a mitad de partida |
| UI | Lista de jugadores, nombres sobre las cabezas y botín por jugador |
| Fin de misión | Escapar cuando **todos** los vivos estén en la furgoneta o al votar |

## Orden recomendado
1. Lobby con ENetMultiplayerPeer (IP directa) y 2 jugadores moviéndose.
2. Puertas y props replicados.
3. NPC con autoridad del host.
4. Misión, botín y fin de partida.
5. Steam o relay para jugar online sin abrir puertos.
