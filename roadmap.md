# Roadmap de Desarrollo: Tower Defense Medieval (Web 4v4)

## Visión General del Proyecto
*   **Género:** Tower Defense Competitivo (Inspirado en mecánicas de *Squadron Tower Defense*).
*   **Plataforma:** Web (Navegador).
*   **Estilo Visual:** Pixel Art 16-bits (Temática Medieval).
*   **Multijugador:** 4 vs 4 (8 jugadores por sala).
*   **Core Loop:** 30 rondas de oleadas. Defensa híbrida basada en la creación de unidades dinámicas, con torres estáticas estrictamente limitadas a las rondas 6, 12 y 18.

---

## Fase 1: Pre-producción y Arquitectura (Mes 1)
*   [ ] Redacción del **Game Design Document (GDD)**: Definición detallada de clases de unidades medievales, atributos, tabla de debilidades/fortalezas y mecánicas de economía.
*   [ ] Redacción del **Software Requirements Specification (SRS)**: Diseño de la arquitectura de servidores, esquemas de base de datos y flujos de usuario.
*   [ ] Configuración del entorno de trabajo (Repositorios, control de versiones).
*   [ ] Pruebas iniciales de exportación del motor (Godot 4) a WebAssembly (HTML5).

## Fase 2: Prototipo Core - Single Player (Mes 2)
*   [x] Implementación de la grilla de combate (2D ortogonal; ver nota abajo sobre isométrico).
*   [x] Desarrollo del sistema de *pathfinding* para cientos de unidades atacantes y defensoras simultáneas.
*   [x] Gestor de rondas (Round Manager): Programación del ciclo de 30 rondas.
*   [x] Lógica de construcción: Habilitar el *spawning* de unidades en cualquier momento de la fase de preparación y programar la restricción del menú de torres exclusivamente para las rondas 6, 12 y 18.
*   [x] Integración de *placeholders* (arte temporal con figuras geométricas) para validar el *game feel*.

> Nota: grilla implementada en 2D ortogonal, no isométrica. Cambiar a isométrico después implicaría reescribir `celda_a_mundo`/`mundo_a_celda` en `grilla_combate.gd` (proyección) y el `_draw()`; el resto (RoundManager, pathfinding, economía) no depende de la proyección. Deuda de balance para Fase 6: con 5 defensores fijos sin refuerzo la partida cae en ronda 3 contra oleadas crecientes.

## Fase 3: Networking y Servidor Autoritativo (Mes 3)
*   [x] Configuración del servidor multijugador (Node.js + Colyseus). Ver `server/`.
*   [x] Creación del sistema de salas (*Matchmaking* básico para 8 jugadores, autobalanceo 4v4).
*   [~] Implementación del modelo de red: eventos clave (ronda/fase/torres) ya se transmiten vía broadcast; el modelo lockstep completo (cliente simula combate determinista) queda para cuando el cliente Godot se conecte de verdad (Fase 4).
*   [~] Sincronización de estados: oro y vida del Rey por equipo ya están en el schema y se validan en servidor (rechaza torres fuera de ronda 6/12/18, rechaza si no alcanza el oro). Falta: el servidor todavía no recibe daño real al Rey ni fin de combate real de los clientes (usa un timer placeholder) — deuda explícita para Fase 4.

> Servidor validado end-to-end: compila (`npm run build`), pasa type-check estricto, 6/6 tests (unitarios de reglas + integración con `@colyseus/testing`), y se probó levantado de verdad contra el endpoint HTTP de matchmaking real.

## Fase 4: Integración Web y Base de Datos (Mes 4)
*   [ ] Desarrollo del portal web principal con **Next.js**.
*   [ ] Sistema de autenticación de usuarios.
*   [ ] Diseño y despliegue de la base de datos en **PostgreSQL**: Creación de tablas relacionales para perfiles de jugador, MMR (Matchmaking Rating), estadísticas de victorias/derrotas e historial de partidas.
*   [ ] Embebido del canvas interactivo del juego dentro de la aplicación de Next.js para una experiencia fluida.

## Fase 5: Arte 16-bits y Pulido (Mes 5)
*   [ ] Reemplazo de placeholders por los assets definitivos: Sprites 16-bits (caballeros, arqueros, magos, catapultas) con paletas de colores legibles para diferenciar facciones.
*   [ ] Implementación de animaciones de *idle*, ataque, movimiento y muerte.
*   [ ] Diseño de la UI (Interfaz de Usuario) en pantalla: Menú de construcción ágil, minimapa general del 4v4, contador de rondas y panel de economía (ingresos/recursos).
*   [ ] Integración de diseño sonoro: Efectos de impacto, fanfarrias para alertar la llegada de las rondas críticas de torres (6, 12, 18) y música ambiental.

## Fase 6: Balanceo, QA y Lanzamiento (Mes 6)
*   [ ] Pruebas de estrés y carga del servidor con múltiples salas 4v4 operando simultáneamente.
*   [ ] Balanceo exhaustivo de las 30 rondas: Ajuste milimétrico de la vida (HP) y daño de los enemigos neutrales versus el coste de las unidades defensivas.
*   [ ] Pruebas beta cerradas para identificar *desyncs* (errores de sincronización entre jugadores).
*   [ ] Optimización final de memoria y tamaño del bundle web para garantizar tiempos de carga rápidos.
*   [ ] Lanzamiento y monitoreo.
