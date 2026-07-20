import { Schema, MapSchema, type } from "@colyseus/schema";

/**
 * Estado sincronizado de la sala (Fase 3 - Prototipo servidor autoritativo).
 * Espeja la máquina de estados de RoundManager (Godot, Fase 2): dos fases,
 * 30 rondas, torres estáticas solo en 6/12/18. El cliente Godot NO decide
 * estas reglas por su cuenta en modo multijugador — solo obedece los
 * eventos que este estado transmite.
 */
export enum Fase {
  PREPARACION = "FASE_PREPARACION",
  COMBATE = "FASE_COMBATE",
}

export class Jugador extends Schema {
  @type("string") sessionId: string = "";
  @type("number") equipo: number = 1; // 1 o 2
}

export class Equipo extends Schema {
  @type("number") oro: number = 100;
  @type("number") vidaRey: number = 200;
  @type("number") vidaMaxRey: number = 200;
}

export class MedievalState extends Schema {
  @type("number") rondaActual: number = 0;
  @type("string") fase: string = Fase.PREPARACION;
  @type("boolean") torresHabilitadas: boolean = false;
  @type("boolean") partidaActiva: boolean = false;
  @type({ map: Jugador }) jugadores = new MapSchema<Jugador>();
  @type({ map: Equipo }) equipos = new MapSchema<Equipo>();
}
