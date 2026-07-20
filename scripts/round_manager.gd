class_name RoundManager
extends Node
## Gestor del bucle principal de la partida (Fase 2 - Prototipo).
##
## Controla el ciclo de 30 rondas alternando entre FASE_PREPARACION y
## FASE_COMBATE. Emite señales para que otros sistemas (spawners, UI futura,
## menú de construcción) reaccionen sin acoplarse a este nodo.
## Regla de oro: las torres estáticas solo se habilitan en las rondas 6, 12 y 18.

# --- Señales ---

## Se emite cada vez que cambia la fase (PREPARACION <-> COMBATE).
signal fase_cambiada(nueva_fase: Fase)

## Se emite al comenzar una nueva ronda (antes de la preparación).
signal ronda_iniciada(numero_ronda: int)

## Se emite al terminar la partida (por completar 30 rondas o por derrota).
signal partida_terminada(victoria: bool)

## Regla de oro: se emite SOLO si la ronda entrante es la 6, la 12 o la 18.
signal torres_estaticas_habilitadas(numero_ronda: int)

# --- Constantes ---

const TOTAL_RONDAS: int = 30
const TIEMPO_PREPARACION: float = 15.0
const RONDAS_CON_TORRES: Array[int] = [6, 12, 18]

# --- Máquina de estados ---

enum Fase {
	FASE_PREPARACION,
	FASE_COMBATE,
}

var fase_actual: Fase = Fase.FASE_PREPARACION
var ronda_actual: int = 0
var partida_activa: bool = false

var _timer_fase: Timer

# --- Ciclo de vida ---

func _ready() -> void:
	_timer_fase = Timer.new()
	_timer_fase.one_shot = true
	_timer_fase.timeout.connect(_al_terminar_timer)
	add_child(_timer_fase)


## La llama main.gd una vez cableadas todas las señales, para que ningún
## sistema se pierda la primera ronda.
func iniciar_partida() -> void:
	if partida_activa:
		return
	partida_activa = true
	ronda_actual = 0
	print("[RoundManager] Partida iniciada. Total de rondas: %d" % TOTAL_RONDAS)
	_iniciar_siguiente_ronda()

# --- API pública ---

## Llamar desde el sistema de combate cuando mueran todos los enemigos
## (o todas las unidades defensoras). Reemplaza al timer de debug.
func notificar_fin_combate() -> void:
	if not partida_activa or fase_actual != Fase.FASE_COMBATE:
		return
	_timer_fase.stop()
	_terminar_combate()


## Llamar cuando la base/Rey pierda toda su vida.
func notificar_derrota() -> void:
	_finalizar_partida(false)


## Consulta usada por el menú de construcción para saber si puede
## ofrecer torres estáticas en la ronda dada.
func es_ronda_de_torres(numero_ronda: int) -> bool:
	return numero_ronda in RONDAS_CON_TORRES


## `true` solo durante FASE_PREPARACION: única ventana donde se construye.
func puede_construir() -> bool:
	return partida_activa and fase_actual == Fase.FASE_PREPARACION

# --- Lógica interna ---

func _iniciar_siguiente_ronda() -> void:
	if ronda_actual >= TOTAL_RONDAS:
		_finalizar_partida(true)
		return

	ronda_actual += 1
	print("[RoundManager] ===== Ronda %d / %d =====" % [ronda_actual, TOTAL_RONDAS])
	ronda_iniciada.emit(ronda_actual)

	_verificar_ronda_de_torres(ronda_actual)
	_cambiar_fase(Fase.FASE_PREPARACION)
	_timer_fase.start(TIEMPO_PREPARACION)
	print("[RoundManager] Preparación: %.0f segundos para colocar unidades." % TIEMPO_PREPARACION)


## Regla de oro: si la ronda entrante es exactamente 6, 12 o 18,
## emite la señal que desbloquea el menú de torres estáticas.
func _verificar_ronda_de_torres(numero_ronda: int) -> void:
	if es_ronda_de_torres(numero_ronda):
		print("[RoundManager] *** Ronda %d: TORRES ESTÁTICAS HABILITADAS ***" % numero_ronda)
		torres_estaticas_habilitadas.emit(numero_ronda)


func _cambiar_fase(nueva_fase: Fase) -> void:
	fase_actual = nueva_fase
	var nombre_fase: String = Fase.keys()[nueva_fase]
	print("[RoundManager] Fase cambiada a: %s" % nombre_fase)
	fase_cambiada.emit(nueva_fase)


func _al_terminar_timer() -> void:
	if partida_activa and fase_actual == Fase.FASE_PREPARACION:
		_iniciar_combate()


## El combate no usa timer: termina vía notificar_fin_combate() (enemigos
## eliminados) o notificar_derrota() (Rey muerto).
func _iniciar_combate() -> void:
	_cambiar_fase(Fase.FASE_COMBATE)
	print("[RoundManager] ¡Combate! Construcción bloqueada.")


func _terminar_combate() -> void:
	print("[RoundManager] Combate de la ronda %d terminado." % ronda_actual)
	_iniciar_siguiente_ronda()


func _finalizar_partida(victoria: bool) -> void:
	if not partida_activa:
		return
	partida_activa = false
	_timer_fase.stop()
	var resultado: String = "VICTORIA" if victoria else "DERROTA"
	print("[RoundManager] Partida terminada: %s (ronda alcanzada: %d)" % [resultado, ronda_actual])
	partida_terminada.emit(victoria)
