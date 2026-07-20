import { Room, Client } from "colyseus";
import { Equipo, Fase, Jugador, MedievalState } from "../schema/MedievalState.js";
import {
  COSTO_DEFENSOR,
  COSTO_TORRE,
  TOTAL_RONDAS,
  calcularIngreso,
  elegirEquipoBalanceado,
  rondaHabilitaTorres,
} from "../logica/reglas.js";

/**
 * Sala 4v4 (8 jugadores) — servidor autoritativo (SRS §3).
 *
 * Responsabilidades de este esqueleto (Fase 3 - "Configuración del
 * servidor multijugador" del roadmap):
 *   - Matchmaking básico: asigna equipo 1/2 balanceando por cantidad.
 *   - Máquina de estados de rondas, espejo de round_manager.gd (Godot).
 *   - Validación estricta de la regla de oro: rechaza colocar torres si
 *     la ronda actual no es 6, 12 o 18 (SRS §3: "el servidor rechazará
 *     paquetes de construcción de torres estáticas...").
 *   - Economía de equipo compartida (oro, vida del Rey).
 *
 * NO implementado todavía (deuda explícita para próximas fases):
 *   - Fin de combate real: hoy se usa un temporizador placeholder
 *     (TIEMPO_COMBATE_PLACEHOLDER_MS) porque el combate se simula en el
 *     cliente Godot de forma determinista (SRS §3: modelo lockstep) y
 *     el servidor aún no recibe una señal de "combate terminado" de los
 *     clientes. Cuando se implemente esa sincronización (Fase 4), esta
 *     sala debe esperar confirmación de ambos equipos en vez de un timer.
 *   - Daño real al Rey: sin combate simulado en servidor, vidaRey no
 *     baja todavía; víctoria/derrota no se resuelve más allá de las 30
 *     rondas.
 */

const TIEMPO_PREPARACION_MS = 15_000;
// Placeholder hasta que el servidor reciba la señal real de fin de combate
// desde los clientes (ver nota de la clase).
const TIEMPO_COMBATE_PLACEHOLDER_MS = 5_000;

const JUGADORES_POR_EQUIPO = 4;

interface MensajeColocacion {
  celda: { x: number; y: number };
}

export class MedievalRoom extends Room<{ state: MedievalState }> {
  state = new MedievalState();
  maxClients = JUGADORES_POR_EQUIPO * 2;

  onCreate(): void {
    this.state.equipos.set("1", new Equipo());
    this.state.equipos.set("2", new Equipo());

    this.onMessage("colocar_defensor", (client, mensaje: MensajeColocacion) => {
      this.manejarColocacion(client, mensaje, false);
    });
    this.onMessage("colocar_torre", (client, mensaje: MensajeColocacion) => {
      this.manejarColocacion(client, mensaje, true);
    });

    this.iniciarBuclePartida(); // la sala se bloquea sola al llegar a 8 (ver onJoin)
  }

  onJoin(client: Client): void {
    const equipo = elegirEquipoBalanceado(this.contarJugadoresEnEquipo(1), this.contarJugadoresEnEquipo(2));
    const jugador = new Jugador();
    jugador.sessionId = client.sessionId;
    jugador.equipo = equipo;
    this.state.jugadores.set(client.sessionId, jugador);

    if (this.state.jugadores.size >= this.maxClients) {
      this.lock();
    } else {
      this.unlock();
    }
  }

  onLeave(client: Client): void {
    this.state.jugadores.delete(client.sessionId);
    this.unlock();
  }

  private contarJugadoresEnEquipo(equipo: number): number {
    let total = 0;
    this.state.jugadores.forEach((jugador: Jugador) => {
      if (jugador.equipo === equipo) total += 1;
    });
    return total;
  }

  private manejarColocacion(client: Client, mensaje: MensajeColocacion, esTorre: boolean): void {
    const jugador = this.state.jugadores.get(client.sessionId);
    if (!jugador) return;

    if (this.state.fase !== Fase.PREPARACION) {
      client.send("construccion_rechazada", { razon: "fuera_de_fase_preparacion" });
      return;
    }
    if (esTorre && !rondaHabilitaTorres(this.state.rondaActual)) {
      client.send("construccion_rechazada", { razon: "ronda_sin_torres_habilitadas" });
      return;
    }

    const equipo = this.state.equipos.get(String(jugador.equipo));
    if (!equipo) return;
    const costo = esTorre ? COSTO_TORRE : COSTO_DEFENSOR;
    if (equipo.oro < costo) {
      client.send("construccion_rechazada", { razon: "oro_insuficiente" });
      return;
    }

    equipo.oro -= costo;
    this.broadcast("unidad_creada", {
      equipo: jugador.equipo,
      esTorre,
      celda: mensaje.celda,
      jugadorId: client.sessionId,
    });
  }

  private async iniciarBuclePartida(): Promise<void> {
    this.state.partidaActiva = true;
    for (let ronda = 1; ronda <= TOTAL_RONDAS; ronda++) {
      if (!this.state.partidaActiva) return;
      this.iniciarRonda(ronda);
      await this.esperar(TIEMPO_PREPARACION_MS);
      if (!this.state.partidaActiva) return;
      this.iniciarCombate();
      await this.esperar(TIEMPO_COMBATE_PLACEHOLDER_MS);
    }
    this.finalizarPartida(true);
  }

  private iniciarRonda(ronda: number): void {
    this.state.rondaActual = ronda;
    this.aplicarIngreso(ronda);
    this.state.torresHabilitadas = rondaHabilitaTorres(ronda);
    this.state.fase = Fase.PREPARACION;
    this.broadcast("ronda_iniciada", { ronda });
    if (this.state.torresHabilitadas) {
      this.broadcast("torres_estaticas_habilitadas", { ronda });
    }
    this.broadcast("fase_cambiada", { fase: this.state.fase });
  }

  private aplicarIngreso(ronda: number): void {
    const ingreso = calcularIngreso(ronda);
    if (ingreso <= 0) return;
    this.state.equipos.forEach((equipo: Equipo) => {
      equipo.oro += ingreso;
    });
  }

  private iniciarCombate(): void {
    this.state.fase = Fase.COMBATE;
    this.broadcast("fase_cambiada", { fase: this.state.fase });
  }

  private finalizarPartida(victoria: boolean): void {
    this.state.partidaActiva = false;
    this.broadcast("partida_terminada", { victoria });
    this.disconnect();
  }

  private esperar(ms: number): Promise<void> {
    return new Promise((resolve) => this.clock.setTimeout(resolve, ms));
  }
}
