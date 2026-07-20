class_name GrillaCombate
extends Node2D
## Grilla de combate 2D (Fase 2 - Prototipo).
##
## Dibuja el tablero con zonas diferenciadas (spawn enemigo, construcción,
## Rey) y ofrece conversión celda<->mundo más control de ocupación para
## la colocación de unidades y torres.

const TAMANO_CELDA: int = 48
const COLUMNAS: int = 9
const FILAS: int = 14

const FILA_SPAWN: int = 0
const FILA_CONSTRUCCION_MIN: int = 3
const FILA_CONSTRUCCION_MAX: int = 12
const FILA_REY: int = 13

const COLOR_LINEA := Color(1.0, 1.0, 1.0, 0.12)
const COLOR_ZONA_SPAWN := Color(0.9, 0.25, 0.2, 0.10)
const COLOR_ZONA_CONSTRUCCION := Color(0.3, 0.85, 0.4, 0.06)
const COLOR_ZONA_REY := Color(0.95, 0.8, 0.25, 0.12)

## Celdas ocupadas por unidades/torres colocadas: Vector2i -> true.
var _celdas_ocupadas: Dictionary = {}

## Subconjunto de _celdas_ocupadas que además bloquea la navegación
## (solo torres estáticas; los defensores se mueven y no valen la pena
## rebakear el navmesh por ellos).
var _celdas_obstaculo: Dictionary = {}

var _region_navegacion: NavigationRegion2D


func _ready() -> void:
	_asegurar_region_navegacion()


## Crea el NavigationRegion2D de forma perezosa: si algo llama a
## agregar_obstaculo()/liberar() antes de que _ready() corra (posible en
## tests o si otro script se adelanta durante la misma construcción de
## escena), igual queda un nodo válido y no se pierde el navmesh.
func _asegurar_region_navegacion() -> void:
	if _region_navegacion != null:
		return
	_region_navegacion = NavigationRegion2D.new()
	add_child(_region_navegacion)
	_reconstruir_navegacion()


func celda_a_mundo(celda: Vector2i) -> Vector2:
	return Vector2(celda) * TAMANO_CELDA + Vector2.ONE * (TAMANO_CELDA / 2.0)


func mundo_a_celda(posicion: Vector2) -> Vector2i:
	return Vector2i((posicion / TAMANO_CELDA).floor())


func es_celda_valida(celda: Vector2i) -> bool:
	return celda.x >= 0 and celda.x < COLUMNAS and celda.y >= 0 and celda.y < FILAS


func es_construible(celda: Vector2i) -> bool:
	if not es_celda_valida(celda):
		return false
	if celda.y < FILA_CONSTRUCCION_MIN or celda.y > FILA_CONSTRUCCION_MAX:
		return false
	return not _celdas_ocupadas.has(celda)


func ocupar(celda: Vector2i) -> void:
	_celdas_ocupadas[celda] = true


func liberar(celda: Vector2i) -> void:
	_celdas_ocupadas.erase(celda)
	if _celdas_obstaculo.has(celda):
		_celdas_obstaculo.erase(celda)
		_asegurar_region_navegacion()
		_reconstruir_navegacion()


## Marca la celda como obstáculo físico: los enemigos deben rodearla en
## vez de atravesarla en línea recta. Llamar solo para torres estáticas.
func agregar_obstaculo(celda: Vector2i) -> void:
	_asegurar_region_navegacion()
	_celdas_obstaculo[celda] = true
	_reconstruir_navegacion()


## Reconstruye el navmesh restando cada celda-obstáculo del rectángulo
## navegable con una resta booleana real (Geometry2D.clip_polygons, vía
## Clipper). Evita el enfoque de "outline exterior + outline hueco a
## mano": ese approach requiere que los outlines nunca se toquen ni se
## crucen, y una torre pegada al borde de la grilla (o a otra torre)
## rompe esa condición. clip_polygons resuelve internamente los casos de
## borde compartido sin dejar rendijas artificiales por donde un enemigo
## pueda colarse (a diferencia de encoger el hueco con un margen manual,
## que sí deja una rendija navegable aunque sea de menos de 1px).
func _reconstruir_navegacion() -> void:
	var ancho := COLUMNAS * TAMANO_CELDA
	var alto := FILAS * TAMANO_CELDA
	var areas: Array[PackedVector2Array] = [PackedVector2Array([
		Vector2(0, 0), Vector2(ancho, 0), Vector2(ancho, alto), Vector2(0, alto),
	])]
	for celda in _celdas_obstaculo:
		var origen := Vector2(celda) * TAMANO_CELDA
		var cuadrado := PackedVector2Array([
			origen, origen + Vector2(TAMANO_CELDA, 0),
			origen + Vector2(TAMANO_CELDA, TAMANO_CELDA), origen + Vector2(0, TAMANO_CELDA),
		])
		var siguientes: Array[PackedVector2Array] = []
		for area in areas:
			siguientes.append_array(Geometry2D.clip_polygons(area, cuadrado))
		areas = siguientes

	var poligono := NavigationPolygon.new()
	for area in areas:
		poligono.add_outline(area)
	poligono.make_polygons_from_outlines()
	_region_navegacion.navigation_polygon = poligono


func _draw() -> void:
	_dibujar_zonas()
	_dibujar_lineas()


func _dibujar_zonas() -> void:
	var ancho := COLUMNAS * TAMANO_CELDA
	draw_rect(Rect2(0, FILA_SPAWN * TAMANO_CELDA, ancho, TAMANO_CELDA), COLOR_ZONA_SPAWN)
	var alto_construccion := (FILA_CONSTRUCCION_MAX - FILA_CONSTRUCCION_MIN + 1) * TAMANO_CELDA
	draw_rect(
		Rect2(0, FILA_CONSTRUCCION_MIN * TAMANO_CELDA, ancho, alto_construccion),
		COLOR_ZONA_CONSTRUCCION
	)
	draw_rect(Rect2(0, FILA_REY * TAMANO_CELDA, ancho, TAMANO_CELDA), COLOR_ZONA_REY)


func _dibujar_lineas() -> void:
	var ancho := COLUMNAS * TAMANO_CELDA
	var alto := FILAS * TAMANO_CELDA
	for columna in COLUMNAS + 1:
		var x := columna * TAMANO_CELDA
		draw_line(Vector2(x, 0), Vector2(x, alto), COLOR_LINEA)
	for fila in FILAS + 1:
		var y := fila * TAMANO_CELDA
		draw_line(Vector2(0, y), Vector2(ancho, y), COLOR_LINEA)
