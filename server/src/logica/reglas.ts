/**
 * Reglas puras de partida — servidor autoritativo (SRS §3).
 * Espejo intencional de las constantes en round_manager.gd y
 * gestor_construccion.gd (Godot, Fase 2): ambos runtimes deben coincidir
 * exactamente en rondas totales, rondas con torres y economía, porque el
 * servidor valida lo que el cliente propone. Si se cambia un valor acá,
 * cambiarlo también del lado de Godot (no hay paquete compartido todavía).
 */

export const TOTAL_RONDAS = 30;
export const RONDAS_CON_TORRES: readonly number[] = [6, 12, 18];

export const COSTO_DEFENSOR = 20;
export const COSTO_TORRE = 50;

const INGRESO_BASE = 30;
const INGRESO_POR_RONDA = 5;

/** Regla de oro: solo estas tres rondas habilitan la construcción de torres. */
export function rondaHabilitaTorres(ronda: number): boolean {
  return RONDAS_CON_TORRES.includes(ronda);
}

/** Sin ingreso en la ronda 1 (el jugador empieza con el oro inicial). */
export function calcularIngreso(ronda: number): number {
  if (ronda <= 1) return 0;
  return INGRESO_BASE + ronda * INGRESO_POR_RONDA;
}

/** Autobalanceo simple: une al equipo con menos jugadores; empate -> equipo 1. */
export function elegirEquipoBalanceado(jugadoresEquipo1: number, jugadoresEquipo2: number): 1 | 2 {
  return jugadoresEquipo1 <= jugadoresEquipo2 ? 1 : 2;
}
