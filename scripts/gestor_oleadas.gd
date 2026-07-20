class_name GestorOleadas
extends Node
## Genera la oleada enemiga al iniciar FASE_COMBATE y avisa al RoundManager
## cuando no quedan enemigos vivos. Escalado lineal simple para el prototipo;
## el balanceo fino llega en Fase 6.

const ENEMIGOS_BASE: int = 4
const ENEMIGOS_POR_RONDA: int = 2
const VIDA_BASE: float = 40.0
const VIDA_POR_RONDA: float = 10.0
const DANO_BASE: float = 4.0
const DANO_POR_RONDA: float = 1.0
const VELOCIDAD_ENEMIGO: float = 70.0
const JITTER_SPAWN: float = 12.0

var enemigos_vivos: int = 0

var _round_manager: RoundManager
var _grilla: GrillaCombate
var _contenedor_enemigos: Node2D
var _contenedores_rivales: Array = []
var _rey: Rey


func inicializar(
	round_manager: RoundManager,
	grilla: GrillaCombate,
	contenedor_enemigos: Node2D,
	contenedores_rivales: Array,
	rey: Rey,
) -> void:
	_round_manager = round_manager
	_grilla = grilla
	_contenedor_enemigos = contenedor_enemigos
	_contenedores_rivales = contenedores_rivales
	_rey = rey
	_round_manager.fase_cambiada.connect(_al_cambiar_fase)


func _al_cambiar_fase(nueva_fase: RoundManager.Fase) -> void:
	if nueva_fase == RoundManager.Fase.FASE_COMBATE:
		_generar_oleada(_round_manager.ronda_actual)


func _generar_oleada(ronda: int) -> void:
	var cantidad := ENEMIGOS_BASE + ronda * ENEMIGOS_POR_RONDA
	for i in cantidad:
		_generar_enemigo(ronda)
	enemigos_vivos = cantidad
	print("[GestorOleadas] Oleada de la ronda %d: %d enemigos." % [ronda, cantidad])


func _generar_enemigo(ronda: int) -> void:
	var enemigo := Unidad.new()
	var columna := randi() % GrillaCombate.COLUMNAS
	var jitter := Vector2(
		randf_range(-JITTER_SPAWN, JITTER_SPAWN),
		randf_range(-JITTER_SPAWN, JITTER_SPAWN)
	)
	enemigo.position = _grilla.celda_a_mundo(Vector2i(columna, GrillaCombate.FILA_SPAWN)) + jitter
	enemigo.configurar({
		"equipo": Unidad.Equipo.ENEMIGO,
		"vida": VIDA_BASE + ronda * VIDA_POR_RONDA,
		"dano": DANO_BASE + ronda * DANO_POR_RONDA,
		"velocidad": VELOCIDAD_ENEMIGO,
		"rivales": _contenedores_rivales,
		"rey": _rey,
	})
	enemigo.murio.connect(_al_morir_enemigo)
	_contenedor_enemigos.add_child(enemigo)


func _al_morir_enemigo(_enemigo: Unidad) -> void:
	enemigos_vivos -= 1
	if enemigos_vivos <= 0:
		print("[GestorOleadas] Oleada eliminada.")
		_round_manager.notificar_fin_combate()
