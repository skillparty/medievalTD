import assert from "node:assert/strict";
import { after, before, beforeEach, test } from "node:test";
import { boot, ColyseusTestServer } from "@colyseus/testing";
import appConfig from "../src/app.config";

/**
 * Prueba de integración de la regla de oro (SRS §3): el servidor debe
 * rechazar la colocación de torres estáticas si la ronda actual no es
 * 6, 12 o 18. No esperamos 15s reales de preparación: verificamos la
 * regla directamente contra el estado inicial (ronda 0 -> torres no
 * habilitadas todavía, el bucle de partida recién arranca en onCreate).
 */

let colyseus: ColyseusTestServer;

before(async () => {
  colyseus = await boot(appConfig);
});

after(async () => {
  await colyseus.shutdown();
});

beforeEach(async () => {
  await colyseus.cleanup();
});

test("rechaza colocar torre antes de que la ronda habilite torres", async () => {
  // Arrange
  const room = await colyseus.createRoom("medieval_td", {});
  const cliente = await colyseus.connectTo(room);
  await room.waitForNextPatch(); // deja que onCreate/iniciarRonda(1) corra

  // Act
  cliente.send("colocar_torre", { celda: { x: 2, y: 6 } });
  const mensaje = await cliente.waitForMessage("construccion_rechazada");

  // Assert
  assert.equal(mensaje.razon, "ronda_sin_torres_habilitadas");
  assert.equal(room.state.equipos.get("1")?.oro, 100, "no debió cobrarse oro por una colocación rechazada");
});

test("asigna jugadores a equipos balanceados 4v4", async () => {
  // Arrange
  const room = await colyseus.createRoom("medieval_td", {});

  // Act
  const clientes = await Promise.all(
    Array.from({ length: 4 }, () => colyseus.connectTo(room)),
  );
  await room.waitForNextPatch();

  // Assert
  const equipos = clientes.map((cliente) => room.state.jugadores.get(cliente.sessionId)?.equipo);
  assert.deepEqual(equipos.sort(), [1, 1, 2, 2]);
});
