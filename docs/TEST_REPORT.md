# Informe de pruebas — build 0.1 (2026-12-03)

## Entorno de pruebas
- Contenedor Linux en la nube, sin GPU física. **Godot 4.4.1** oficial, en modo headless y con render Vulkan por software (lavapipe) para las capturas.
- No disponible: Windows real, GPU real ni periféricos. **No hay medición de FPS real.**

## Pruebas automáticas — `tools/run_tests.sh` (`godot --headless --path . -- --autotest`)
Una partida completa jugada por script con entradas simuladas (moverse, saltar) y llamadas directas a los sistemas. **Resultado: 45/45 PASS.**

Lo que comprueba:
- El jugador aparece, se mueve con W (unos 3,7 m en 1 s), no atraviesa el suelo y salta.
- Hay 6 NPC, el grafo de navegación existe y los clientes deambulan solos.
- Los objetivos avanzan al entrar en la tienda.
- El aviso de interacción aparece al mirar la puerta. La puerta se abre y se cierra, y **su colisión se aparta del hueco al abrirse y lo bloquea al cerrarse**.
- Se coge un prop físico, sigue a la cámara y se lanza con velocidad.
- El preset de calidad LOW se aplica. La pausa congela el juego y reanudar lo descongela.
- La máscara inicia el atraco y saca el arma. El dependiente reacciona (corre al botón del pánico) y se rinde al apuntarle; la alarma no salta.
- La caja registradora es instantánea si el dependiente coopera. Se saquea (+640 $) y el dependiente entrega la llave.
- El arma dispara y gasta munición. La bala rompe una ventana. El disparo asusta a los clientes. Un NPC alcanzado cae (no gráfico) y cuenta como civil abatido.
- La caja fuerte requiere mantener E, se abre, genera 2 bolsas y **se pueden coger a través de la puerta abierta**.
- **Las 2 bolsas se llevan a mano** hasta la furgoneta y quedan aseguradas.
- Se escapa por la puerta del conductor. Misión completa con botín final mayor que 0.

## Verificación del ejecutable de Windows
- `OffTheBooks.exe` exportado con las plantillas oficiales 4.4.1 (`PE32+ executable (GUI) x86-64`), 98,8 MB, con el PCK incrustado.
- **El contenido exportado** se cargó con `godot --main-pack OffTheBooks.exe -- --autotest` → **45/45 PASS**. Esto confirma que scripts, texturas y sonidos exportados funcionan.
- **No se pudo ejecutar el .exe**: Wine se cuelga en este contenedor (`free(): invalid pointer`). Queda pendiente la prueba en Windows real.

## Verificación visual
9 capturas renderizadas con el pipeline Forward+ real (render por software) desde: exterior, entrada, mostrador, pasillo, neveras, almacén, oficina, atraco con el dependiente rendido y atraco en la sala. Revisadas a mano. Se corrigieron carteles sobredimensionados, productos que sobresalían de las góndolas, el dependiente oculto tras el mostrador al rendirse y alertas falsas al arrancar.

## Errores encontrados y corregidos
1. La colisión de la puerta no giraba con la bisagra (Jolt + AnimatableBody hijo) → el cuerpo físico rota directamente.
2. La caja fuerte tenía el mismo problema (las bolsas quedaban inaccesibles) → igual solución.
3. La puerta se abría hacia el jugador → dirección invertida.
4. El parámetro del shader del HUD era nulo al inicio → valor guardado en una variable.
5. Varios errores de inferencia de tipos en GDScript.
6. El modo de capturas no se activaba (argumento `--shots=` mal detectado).
7. Los NPC se alertaban por props asentándose al cargar → periodo de gracia de 3 s.

## No probado / limitaciones
- Rendimiento real en RTX 3050: usa F3.
- Sensación de control con ratón real (sensibilidad, aceleración).
- Mezcla de audio en altavoces o auriculares reales (en la nube se usa el driver de audio "dummy").
- Comportamiento de los NPC en partidas largas y caóticas (bloqueos de navegación poco frecuentes).
- Distintas resoluciones o pantallas ultrapanorámicas (el HUD usa anclajes y debería adaptarse).
