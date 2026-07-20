class_name GestorConstruccion
extends Node
## Colocación de unidades y torres durante FASE_PREPARACION.
##
## Controles del prototipo (sin UI):
##   - Click izquierdo: colocar defensor (si hay oro y la celda es válida).
##   - Click derecho: colocar torre estática, SOLO en rondas 6, 12 y 18.
## La economía es un contador de oro simple con ingreso por ronda.

const ORO_INICIAL: int = 100
const COSTO_DEFENSOR: int = 20
const COSTO_TORRE: int = 50
const INGRESO_BASE: int = 30
const INGRESO_POR_RONDA: int = 5

const STATS_DEFENSOR := {
	"equipo": Unidad.Equipo.DEFENSOR,
	"vida": 80.0,
	"dano": 12.0,
	"rango": 45.0,
	"cadencia": 0.6,
	"velocidad": 80.0,
}
const STATS_TORRE := {
	"equipo": Unidad.Equipo.DEFENSOR,
	"vida": 120.0,
	"dano": 20.0,
	"rango": 160.0,
	"cadencia": 1.2,
	"velocidad": 0.0,
	"es_torre": true,
}

var oro: int = ORO_INICIAL
var torres_habilitadas: bool = false

var _round_manager: RoundManager
var _grilla: GrillaCombate
var _contenedor_defensores: Node2D
var _contenedor_torres: Node2D
var _contenedores_rivales: Array = []


func inicializar(
	round_manager: RoundManager,
	grilla: GrillaCombate,
	contenedor_defensores: Node2D,
	contenedor_torres: Node2D,
	contenedores_rivales: Array,
) -> void:
	_round_manager = round_manager
	_grilla = grilla
	_contenedor_defensores = contenedor_defensores
	_contenedor_torres = contenedor_torres
	_contenedores_rivales = contenedores_rivales
	_round_manager.ronda_iniciada.connect(_al_iniciar_ronda)
	_round_manager.torres_estaticas_habilitadas.connect(_al_habilitar_torres)
	print("[GestorConstruccion] Oro inicial: %d" % oro)


func _al_iniciar_ronda(numero_ronda: int) -> void:
	# La señal torres_estaticas_habilitadas llega justo después si corresponde.
	torres_habilitadas = false
	if numero_ronda > 1:
		var ingreso := INGRESO_BASE + numero_ronda * INGRESO_POR_RONDA
		oro += ingreso
		print("[GestorConstruccion] Ingreso: +%d oro (total: %d)" % [ingreso, oro])


func _al_habilitar_torres(numero_ronda: int) -> void:
	torres_habilitadas = true
	print("[GestorConstruccion] Torres disponibles esta ronda (%d). Click derecho para colocar (costo: %d)." % [numero_ronda, COSTO_TORRE])


func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventMouseButton or not event.pressed:
		return
	if not _round_manager.puede_construir():
		return
	var celda := _grilla.mundo_a_celda(_grilla.get_global_mouse_position())
	match event.button_index:
		MOUSE_BUTTON_LEFT:
			_intentar_colocar(celda, STATS_DEFENSOR, COSTO_DEFENSOR, _contenedor_defensores)
		MOUSE_BUTTON_RIGHT:
			if torres_habilitadas:
				_intentar_colocar(celda, STATS_TORRE, COSTO_TORRE, _contenedor_torres)
			else:
				print("[GestorConstruccion] Torres bloqueadas: solo rondas 6, 12 y 18.")


func _intentar_colocar(
	celda: Vector2i,
	stats: Dictionary,
	costo: int,
	contenedor: Node2D,
) -> void:
	if not _grilla.es_construible(celda):
		print("[GestorConstruccion] Celda %s no construible." % celda)
		return
	if oro < costo:
		print("[GestorConstruccion] Oro insuficiente (%d / %d)." % [oro, costo])
		return

	oro -= costo
	var unidad := Unidad.new()
	unidad.position = _grilla.celda_a_mundo(celda)
	var config := stats.duplicate()
	config["rivales"] = _contenedores_rivales
	unidad.configurar(config)
	unidad.murio.connect(_al_morir_unidad.bind(celda))
	contenedor.add_child(unidad)
	_grilla.ocupar(celda)
	var es_torre: bool = config.get("es_torre", false)
	if es_torre:
		_grilla.agregar_obstaculo(celda)

	var tipo := "Torre" if es_torre else "Defensor"
	print("[GestorConstruccion] %s colocado en %s. Oro restante: %d" % [tipo, celda, oro])


func _al_morir_unidad(_unidad: Unidad, celda: Vector2i) -> void:
	_grilla.liberar(celda)
