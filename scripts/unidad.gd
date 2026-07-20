class_name Unidad
extends Node2D
## Unidad de combate placeholder (Fase 2): círculo para unidades dinámicas,
## cuadrado para torres estáticas (velocidad 0).
##
## Comportamiento: busca al rival más cercano; si está en rango ataca,
## si no se mueve hacia él. Los enemigos atacan al Rey cuando no quedan
## defensores al alcance. Los defensores vuelven a su puesto sin objetivo.
##
## Pathfinding: los enemigos usan NavigationAgent2D sobre el navmesh de
## GrillaCombate para rodear las torres estáticas en vez de atravesarlas.
## Los defensores no lo necesitan (recorridos cortos, sin obstáculos).

signal murio(unidad: Unidad)

enum Equipo { DEFENSOR, ENEMIGO }

const RADIO: float = 13.0
const ALTO_BARRA_VIDA: float = 4.0
const DISTANCIA_LLEGADA_PUESTO: float = 4.0
const COLOR_DEFENSOR := Color(0.35, 0.62, 1.0)
const COLOR_ENEMIGO := Color(0.92, 0.3, 0.26)
const COLOR_TORRE := Color(0.55, 0.58, 0.72)

## Recalcular destino de navegación solo si el rival se movió más de esto,
## para no reconsultar NavigationServer2D cada frame por unidad.
const UMBRAL_RECALCULO_RUTA: float = 10.0

var equipo: Equipo = Equipo.DEFENSOR
var vida_max: float = 60.0
var vida: float = 60.0
var dano: float = 8.0
var rango_ataque: float = 45.0
var cadencia: float = 0.8
var velocidad: float = 70.0
var es_torre: bool = false
var posicion_puesto := Vector2.ZERO

var _cooldown: float = 0.0
var _contenedores_rivales: Array = []
var _rey_enemigo: Rey = null
var _agente_navegacion: NavigationAgent2D = null
var _ultimo_destino := Vector2.INF


func configurar(config: Dictionary) -> void:
	equipo = config.get("equipo", Equipo.DEFENSOR)
	vida_max = config.get("vida", 60.0)
	vida = vida_max
	dano = config.get("dano", 8.0)
	rango_ataque = config.get("rango", 45.0)
	cadencia = config.get("cadencia", 0.8)
	velocidad = config.get("velocidad", 70.0)
	es_torre = config.get("es_torre", false)
	_contenedores_rivales = config.get("rivales", [])
	_rey_enemigo = config.get("rey", null)
	posicion_puesto = position
	if equipo == Equipo.ENEMIGO and velocidad > 0.0:
		_agente_navegacion = NavigationAgent2D.new()
		_agente_navegacion.path_desired_distance = 4.0
		_agente_navegacion.target_desired_distance = 4.0
		_agente_navegacion.avoidance_enabled = false
		add_child(_agente_navegacion)


## Curación y regreso al puesto entre rondas (estilo Squadron TD).
func reiniciar_para_ronda() -> void:
	vida = vida_max
	position = posicion_puesto
	queue_redraw()


func recibir_dano(cantidad: float) -> void:
	if vida <= 0.0:
		return
	vida -= cantidad
	queue_redraw()
	if vida <= 0.0:
		murio.emit(self)
		queue_free()


func _process(delta: float) -> void:
	_cooldown = maxf(0.0, _cooldown - delta)
	var objetivo := _buscar_objetivo()
	if objetivo == null:
		_volver_a_puesto(delta)
		return
	var distancia := global_position.distance_to(objetivo.global_position)
	if distancia <= rango_ataque:
		_atacar(objetivo)
	elif velocidad > 0.0:
		if _agente_navegacion != null:
			_moverse_por_navmesh(objetivo.global_position, delta)
		else:
			var direccion := global_position.direction_to(objetivo.global_position)
			global_position += direccion * velocidad * delta


## Enemigos: siguen el navmesh de GrillaCombate, rodeando torres estáticas
## en vez de atravesarlas. Solo reconsulta el destino cuando el rival se
## desplazó lo suficiente, para no saturar NavigationServer2D con cientos
## de agentes recalculando ruta cada frame.
func _moverse_por_navmesh(destino: Vector2, delta: float) -> void:
	if _ultimo_destino == Vector2.INF or destino.distance_to(_ultimo_destino) > UMBRAL_RECALCULO_RUTA:
		_agente_navegacion.target_position = destino
		_ultimo_destino = destino
	if _agente_navegacion.is_navigation_finished():
		return
	var siguiente := _agente_navegacion.get_next_path_position()
	var direccion := global_position.direction_to(siguiente)
	global_position += direccion * velocidad * delta


func _buscar_objetivo() -> Node2D:
	var mas_cercano: Node2D = null
	var mejor_distancia := INF
	for contenedor in _contenedores_rivales:
		for rival in contenedor.get_children():
			if not rival is Unidad or rival.vida <= 0.0:
				continue
			var distancia: float = global_position.distance_squared_to(rival.global_position)
			if distancia < mejor_distancia:
				mejor_distancia = distancia
				mas_cercano = rival
	if mas_cercano == null and _rey_enemigo != null and _rey_enemigo.vida > 0.0:
		return _rey_enemigo
	return mas_cercano


func _atacar(objetivo: Node2D) -> void:
	if _cooldown > 0.0:
		return
	objetivo.recibir_dano(dano)
	_cooldown = cadencia


func _volver_a_puesto(delta: float) -> void:
	if velocidad <= 0.0:
		return
	if position.distance_to(posicion_puesto) <= DISTANCIA_LLEGADA_PUESTO:
		return
	position += position.direction_to(posicion_puesto) * velocidad * delta


func _draw() -> void:
	if es_torre:
		draw_rect(Rect2(-RADIO, -RADIO, RADIO * 2, RADIO * 2), COLOR_TORRE)
	else:
		var color := COLOR_DEFENSOR if equipo == Equipo.DEFENSOR else COLOR_ENEMIGO
		draw_circle(Vector2.ZERO, RADIO, color)
	var y := -RADIO - 8.0
	draw_rect(Rect2(-RADIO, y, RADIO * 2, ALTO_BARRA_VIDA), Color(0.15, 0.15, 0.15))
	var fraccion := clampf(vida / vida_max, 0.0, 1.0)
	draw_rect(Rect2(-RADIO, y, RADIO * 2 * fraccion, ALTO_BARRA_VIDA), Color(0.3, 0.85, 0.35))
