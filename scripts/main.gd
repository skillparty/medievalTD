extends Node2D
## Orquestador de la escena principal: inyecta dependencias entre sistemas,
## cablea señales y arranca la partida. Ningún sistema se conoce entre sí
## directamente; todo pasa por aquí o por señales del RoundManager.

@onready var round_manager: RoundManager = $RoundManager
@onready var grilla: GrillaCombate = $GrillaCombate
@onready var gestor_oleadas: GestorOleadas = $GestorOleadas
@onready var gestor_construccion: GestorConstruccion = $GestorConstruccion
@onready var rey: Rey = $Rey
@onready var contenedor_unidades: Node2D = $ContenedorUnidades
@onready var contenedor_torres: Node2D = $ContenedorTorres
@onready var contenedor_enemigos: Node2D = $ContenedorEnemigos


func _ready() -> void:
	gestor_oleadas.inicializar(
		round_manager,
		grilla,
		contenedor_enemigos,
		[contenedor_unidades, contenedor_torres],
		rey,
	)
	gestor_construccion.inicializar(
		round_manager,
		grilla,
		contenedor_unidades,
		contenedor_torres,
		[contenedor_enemigos],
	)
	rey.rey_muerto.connect(round_manager.notificar_derrota)
	round_manager.ronda_iniciada.connect(_al_iniciar_ronda)
	round_manager.partida_terminada.connect(_al_terminar_partida)
	round_manager.iniciar_partida()


## Entre rondas: defensores y torres se curan y vuelven a su puesto.
func _al_iniciar_ronda(_numero_ronda: int) -> void:
	for contenedor in [contenedor_unidades, contenedor_torres]:
		for unidad in contenedor.get_children():
			if unidad is Unidad:
				unidad.reiniciar_para_ronda()


func _al_terminar_partida(_victoria: bool) -> void:
	# Congela la simulación; el RoundManager ya imprimió el resultado.
	get_tree().paused = true
