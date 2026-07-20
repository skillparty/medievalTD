extends SceneTree
## Smoke test headless: confirma que los enemigos con NavigationAgent2D no
## se traban al toparse con un muro de torres — deben rodearlo y seguir
## llegando al Rey. Deliberadamente sin defensores (para no mezclar esta
## prueba de navegación con el balanceo de economía, que es tarea de
## Fase 6): si el Rey pierde vida, es porque un enemigo completó la ruta
## alrededor del muro. Si nunca la pierde, el pathfinding se trabó.
##
##   godot --headless --path . --script res://tests/smoke_torres_ronda6.gd

const TIEMPO_LIMITE: float = 40.0
## Muro de 6 torres (columnas 0-5); deja las columnas 6-8 como desvío,
## igual que la validación geométrica de tests/smoke_navmesh.gd.
const CELDAS_TORRES: Array[Vector2i] = [
	Vector2i(0, 6), Vector2i(1, 6), Vector2i(2, 6),
	Vector2i(3, 6), Vector2i(4, 6), Vector2i(5, 6),
]

var _main: Node2D
var _rey: Rey
var _tiempo := 0.0


func _initialize() -> void:
	_main = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(_main)
	_rey = _main.get_node("Rey")
	var grilla: GrillaCombate = _main.get_node("GrillaCombate")
	for celda in CELDAS_TORRES:
		grilla.agregar_obstaculo(celda)
	print("[Smoke] Muro de %d torres inyectado en fila 6 (sin defensores)." % CELDAS_TORRES.size())


func _process(delta: float) -> bool:
	_tiempo += delta
	if _rey.vida < _rey.vida_max:
		print("[Smoke] PASS: Rey recibió daño a los %.1fs -> un enemigo rodeó el muro y llegó." % _tiempo)
		return true
	if _tiempo > TIEMPO_LIMITE:
		print("[Smoke] FAIL: Rey nunca recibió daño en %.0fs. Enemigos posiblemente trabados en el muro." % TIEMPO_LIMITE)
		return true
	return false
