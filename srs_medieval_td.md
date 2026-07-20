# Software Requirements Specification (SRS)
**Proyecto:** Tower Defense Medieval (Web 4v4)
**Estudio:** RollanSoft (Cochabamba, Bolivia)
**Autores / Leads de Proyecto:** Alejandro Rollano, Luis Rollano

---

## 1. Arquitectura General del Sistema

El ecosistema del juego operará bajo una arquitectura distribuida optimizada para el rendimiento en navegador y la sincronización en tiempo real.

*   **Cliente Web (Frontend):** Desarrollado en **Next.js**. Actuará como el portal de entrada. Gestionará la autenticación, la visualización de perfiles, los *leaderboards* (MMR) y las interfaces de creación/búsqueda de salas (*matchmaking*).
*   **Cliente de Juego (Motor):** **Godot 4** compilado a WebAssembly (HTML5). Se embeberá dentro del frontend de Next.js mediante un canvas interactivo. Se encargará exclusivamente del renderizado del pixel art (16-bits), animaciones, inputs del jugador y la simulación local de la física/pathfinding.
*   **Servidor de Juego (Backend Autoritativo):** **Node.js** utilizando el framework **Colyseus**. Manejará las conexiones mediante WebSockets. Su rol es validar la lógica del juego, manejar el *matchmaking* de las salas de 8 jugadores (4 vs 4) y emitir los estados del juego.
*   **Persistencia de Datos:** **PostgreSQL** para el almacenamiento relacional de información crítica del ecosistema (usuarios, estadísticas, históricos).

---

## 2. Esquema de Base de Datos (PostgreSQL)

Para asegurar la escalabilidad sin cuellos de botella al finalizar múltiples partidas, el esquema inicial constará de las siguientes tablas principales:

### `users`
Almacena la información de autenticación y datos básicos.
*   `id` (UUID, Primary Key)
*   `username` (Varchar, Unique)
*   `email` (Varchar, Unique)
*   `password_hash` (Varchar)
*   `created_at` (Timestamp)

### `profiles`
Estadísticas de juego actualizadas dinámicamente.
*   `user_id` (UUID, Foreign Key -> users.id)
*   `mmr` (Integer) - *Matchmaking Rating para emparejamiento equitativo*
*   `wins` (Integer)
*   `losses` (Integer)
*   `total_units_spawned` (Integer) - *Métrica de estilo de juego*
*   `favorite_faction` (Varchar)

### `match_history`
Registro de partidas para auditoría y visualización del usuario.
*   `match_id` (UUID, Primary Key)
*   `start_time` (Timestamp)
*   `end_time` (Timestamp)
*   `winning_team` (Integer: 1 o 2)
*   `rounds_survived` (Integer, max 30)

### `match_participants`
Tabla puente para relacionar jugadores con partidas.
*   `match_id` (UUID, Foreign Key)
*   `user_id` (UUID, Foreign Key)
*   `team` (Integer: 1 o 2)
*   `is_winner` (Boolean)

---

## 3. Modelo de Red y Sincronización

*   **Topología Client-Server Autoritativo:** El servidor Node.js/Colyseus es la única fuente de verdad. Los clientes envían "Intenciones" (ej. "Comprar Unidad X en coordenada Y"), el servidor valida si el jugador tiene economía suficiente, y si es válido, envía el comando de creación a todos los clientes de la sala.
*   **Modelo de Sincronización (Lockstep / Determinista):** Debido a que el juego puede tener cientos de unidades en pantalla al mismo tiempo, enviar la posición X/Y de cada unidad cada frame saturaría la red. El servidor solo enviará los comandos de creación y eventos clave (ej. "Oleada 6 iniciada: Torres habilitadas"). El cliente de Godot simulará el movimiento y combate de forma determinista.
*   **Validación de Fases:** El servidor controlará estrictamente que los paquetes de construcción de torres estáticas sean rechazados si la ronda actual no es la 6, 12 o 18.

---

## 4. Flujos de Usuario (User Flows)

1.  **Autenticación:** El usuario ingresa al portal (Next.js) y se autentica (JWT).
2.  **Lobby y Matchmaking:** El usuario selecciona "Jugar". Next.js hace un request al backend para encontrar una sala en Colyseus con jugadores de MMR similar.
3.  **Transición:** Una vez que la sala alcanza los 8 jugadores, Colyseus bloquea la sala y envía una señal al frontend para inicializar el canvas de Godot (WASM).
4.  **Gameplay Loop:** Durante las 30 rondas, el cliente y el servidor se comunican vía WebSockets (paquetes binarios optimizados).
5.  **Resolución:** Al finalizar (victoria de un equipo o derrota global), el servidor de Colyseus escribe los resultados en PostgreSQL de forma asíncrona, cierra la conexión de la sala y devuelve a los jugadores al lobby en Next.js.

---

## 5. Requisitos No Funcionales

*   **Rendimiento del Cliente:** El motor Godot debe mantener 60 FPS estables gestionando hasta 1000 sprites activos simultáneamente, aprovechando las ventajas de las texturas de 16-bits.
*   **Carga del Navegador:** El tamaño inicial del *bundle* compilado (WASM + Assets) no debe superar los 25 MB para garantizar una carga rápida incluso en conexiones inestables.
*   **Concurrencia del Backend:** La infraestructura de Node.js debe ser capaz de soportar múltiples *workers* de Colyseus para escalar horizontalmente si el número de jugadores concurrentes aumenta.
