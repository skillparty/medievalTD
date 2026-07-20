extends SceneTree
## Smoke test headless: verifica que las torres realmente actúan como
## obstáculo de navegación (los enemigos deben rodearlas, no atravesarlas).
##
##   godot --headless --path . --script res://tests/smoke_navmesh.gd
##
## Levanta un muro de torres cubriendo casi todo el ancho de la grilla
## (deja libre solo la última columna) y compara la ruta calculada por
## NavigationServer2D antes y después del muro: sin obstáculo debería ser
## casi una línea recta; con el muro debe rodear y ser mucho más larga.

const FILA_MURO: int = 6
const COLUMNA_LIBRE: int = 8
const FRAMES_ESPERA_SYNC: int = 6

var _main: Node2D
var _grilla: GrillaCombate
var _frame: int = 0
var _distancia_libre: float = 0.0


func _initialize() -> void:
	_main = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(_main)
	_grilla = _main.get_node("GrillaCombate")


func _process(_delta: float) -> bool:
	_frame += 1
	if _frame == FRAMES_ESPERA_SYNC:
		_distancia_libre = _medir_ruta()
		print("[Smoke] Ruta sin obstáculos: %.1f px" % _distancia_libre)
		_levantar_muro()
	elif _frame == FRAMES_ESPERA_SYNC * 2:
		var distancia_con_muro := _medir_ruta()
		print("[Smoke] Ruta con muro de torres: %.1f px" % distancia_con_muro)
		_evaluar(distancia_con_muro)
		return true
	return false


func _levantar_muro() -> void:
	for columna in COLUMNA_LIBRE:
		_grilla.agregar_obstaculo(Vector2i(columna, FILA_MURO))
	print("[Smoke] Muro de %d torres levantado en fila %d." % [COLUMNA_LIBRE, FILA_MURO])


func _medir_ruta() -> float:
	var origen := _grilla.celda_a_mundo(Vector2i(2, FILA_MURO - 2))
	var destino := _grilla.celda_a_mundo(Vector2i(2, FILA_MURO + 6))
	var mapa := _grilla.get_world_2d().navigation_map
	var camino := NavigationServer2D.map_get_path(mapa, origen, destino, true)
	var longitud := 0.0
	for i in range(1, camino.size()):
		longitud += camino[i - 1].distance_to(camino[i])
	return longitud


func _evaluar(distancia_con_muro: float) -> void:
	var linea_recta := _distancia_libre
	if distancia_con_muro > linea_recta * 1.5:
		print("[Smoke] PASS: la ruta rodeó el muro (%.1f px vs %.1f px directos)." % [distancia_con_muro, linea_recta])
		quit()
	else:
		print("[Smoke] FAIL: la ruta no detectó el muro como obstáculo.")
		quit(1)
