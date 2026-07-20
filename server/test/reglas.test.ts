import assert from "node:assert/strict";
import { test } from "node:test";
import {
  RONDAS_CON_TORRES,
  calcularIngreso,
  elegirEquipoBalanceado,
  rondaHabilitaTorres,
} from "../src/logica/reglas";

test("rondaHabilitaTorres: regla de oro, solo 6, 12 y 18 habilitan torres", () => {
  // Arrange
  const rondasEsperadasHabilitadas = [6, 12, 18];

  // Act & Assert
  for (let ronda = 1; ronda <= 30; ronda++) {
    const esperado = rondasEsperadasHabilitadas.includes(ronda);
    assert.equal(rondaHabilitaTorres(ronda), esperado, `ronda ${ronda} no coincide`);
  }
  assert.deepEqual(RONDAS_CON_TORRES, [6, 12, 18]);
});

test("calcularIngreso: la ronda 1 no da ingreso (solo el oro inicial)", () => {
  // Act
  const ingreso = calcularIngreso(1);

  // Assert
  assert.equal(ingreso, 0);
});

test("calcularIngreso: crece linealmente con la ronda a partir de la 2", () => {
  // Act & Assert
  assert.equal(calcularIngreso(2), 40);
  assert.equal(calcularIngreso(6), 60);
  assert.equal(calcularIngreso(30), 180);
});

test("elegirEquipoBalanceado: manda al equipo con menos jugadores", () => {
  assert.equal(elegirEquipoBalanceado(0, 0), 1);
  assert.equal(elegirEquipoBalanceado(2, 3), 1);
  assert.equal(elegirEquipoBalanceado(3, 2), 2);
  assert.equal(elegirEquipoBalanceado(4, 4), 1);
});
