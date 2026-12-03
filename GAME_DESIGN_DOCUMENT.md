# OFF THE BOOKS — Documento de diseño (v0.1)

## Concepto
Juego de atracos cooperativo en primera persona en una ciudad estadounidense ficticia, en tono "caos entretenido": interacciones físicas, NPCs con reacciones creíbles y situaciones que se tuercen. Referencias de sensación: One-Armed Robber, PAYDAY 2, Crime Boss: Rockay City. Todo el contenido (mapa, personajes, marcas, sonidos) es original.

## Pilares
1. **Interacción física**: coger, soltar y lanzar objetos; puertas con bisagra; cristales que se rompen.
2. **NPCs que reaccionan**: cada civil tiene personalidad y su miedo se ve (manos arriba, agazaparse, huir).
3. **Planificar o improvisar**: fase de reconocimiento sin máscara, y después el atraco con decisiones (intimidar, forzar, correr).
4. **Violencia no gráfica**: impacto cinematográfico (fogonazo, sonido, polvo, desplomes) sin sangre ni gore.
5. **Rendimiento ante todo**: mapas pequeños y densos.

## Bucle de juego (misión 1)
Reconocer → Enmascararse → Controlar a los civiles → Caja registradora → Llave → Caja fuerte → Bolsas a la furgoneta → Escapar.
Presión: la alarma (botón del pánico, testigo que huye) inicia una cuenta atrás de 150 s. Penalización por civil abatido: −500 $.

## Sistemas implementados
| Sistema | Implementación |
|---|---|
| Jugador | CharacterBody3D, caminar/correr/agacharse/saltar, balanceo de cabeza, pasos según el suelo |
| Interacción | Rayo de 2,4 m, avisos contextuales, interacciones instantáneas o "mantener E" con barra de progreso |
| Física | Props RigidBody3D (Jolt) que se cogen por velocidad dirigida, se lanzan y suenan al chocar |
| Arma | Pistola estilizada semiautomática: retroceso, fogonazo, impactos con partículas, agujeros de bala, impulsos físicos |
| Intimidación | Apuntar a un NPC o gritar (F) llena su barra de intimidación hasta que se rinde |
| NPC | Máquina de estados: IDLE, WANDER, WORK, INVESTIGATE, ALERT, FLEE, COWER, SURRENDER, ALARM_RUN, DOWN, ESCAPED |
| Percepción | Cono de visión de ±70° y 16 m con línea de visión a 5 Hz; oído a través del bus de eventos (disparos, cristales, golpes, taladro) |
| Misión | Cadena de objetivos con comprobaciones. Admite completar pasos fuera de orden |
| UI | Objetivo, botín, temporizador de policía, aviso de interacción, munición, notificaciones, ayuda, pausa, resultados |
| Audio | 48 sonidos procedurales, pool de voces 3D, ambiente de tienda, hilo musical, calle, alarma y sirena |

## Personajes (misión 1)
- **Raymond**, dependiente (valiente): corre al botón del pánico. Si se rinde, abre la caja y entrega la llave.
- **Denise**, clienta (huye): sale corriendo y llama a la policía.
- **Marcus**, cliente (se paraliza): se agazapa y se esconde.
- **Walt**, cliente mayor (curioso): investiga ruidos antes del atraco.
- **Tina**, reponedora (curiosa): mueve cajas en el almacén.
- **Kev**, fumador de fuera (huye).

## Nivel: Pelican Mart
Tienda de 16 × 11 m con 3 góndolas, estantería de pared, 7 neveras, mostrador en L con tabaco y lotería, café, congelador de helados y cajero. Almacén con estanterías metálicas, palés, tablero de llaves y salida de emergencia. Oficina con escritorio, monitores CCTV, archivador y caja fuerte. Fuera: acera, aparcamiento con la furgoneta, calle, farolas y dos locales vecinos cerrados.
Ambientación: noche, interior frío fluorescente frente a un exterior cálido de farolas de sodio.
