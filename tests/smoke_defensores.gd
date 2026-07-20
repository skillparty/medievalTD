extends SceneTree
## Smoke test headless (sin UI ni clicks):
##   godot --headless --path . --script res://tests/smoke_defensores.gd
##
## Instancia main.tscn, coloca 5 defensores por código durante la primera
## preparación y verifica que la oleada de la ronda 1 sea eliminada y el
## juego avance hasta la ronda 3. PASS/FAIL por consola.

const RONDA_OBJETIVO: int = 3
const TIEMPO_LIMITE: float = 90.0
const CELDAS_DEFENSA: Array[Vector2i] = [
	Vector2i(2, 4), Vector2i(3, 4), Vector2i(4, 4), Vector2i(5, 4), Vector2i(6, 4),
]

var _main: Node2D
var _colocado := false
var _tiempo := 0.0


func _initialize() -> void:
	_main = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(_main)
	var round_manager: RoundManager = _main.get_node("RoundManager")
	round_manager.ronda_iniciada.connect(_al_iniciar_ronda)
	round_manager.partida_terminada.connect(_al_terminar_partida)


func _process(delta: float) -> bool:
	_tiempo += delta
	if not _colocado and _tiempo > 1.0:
		_colocar_defensores()
		_colocado = true
	if _tiempo > TIEMPO_LIMITE:
		print("[Smoke] FAIL: tiempo límite alcanzado sin llegar a la ronda %d." % RONDA_OBJETIVO)
		return true
	return false


func _colocar_defensores() -> void:
	var gestor: GestorConstruccion = _main.get_node("GestorConstruccion")
	var grilla: GrillaCombate = _main.get_node("GrillaCombate")
	var contenedor: Node2D = _main.get_node("ContenedorUnidades")
	for celda in CELDAS_DEFENSA:
		gestor._intentar_colocar(
			celda, GestorConstruccion.STATS_DEFENSOR, GestorConstruccion.COSTO_DEFENSOR, contenedor
		)
	assert(grilla.es_construible(CELDAS_DEFENSA[0]) == false, "La celda ocupada debería bloquearse")
	print("[Smoke] 5 defensores colocados.")


func _al_iniciar_ronda(numero_ronda: int) -> void:
	if numero_ronda >= RONDA_OBJETIVO:
		print("[Smoke] PASS: defensores sobrevivieron hasta la ronda %d." % numero_ronda)
		quit()


func _al_terminar_partida(victoria: bool) -> void:
	if not victoria:
		print("[Smoke] FAIL: derrota antes de la ronda %d." % RONDA_OBJETIVO)
		quit(1)
