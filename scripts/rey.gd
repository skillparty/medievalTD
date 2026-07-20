class_name Rey
extends Node2D
## Base del equipo ("Rey"). Si su vida llega a 0, la partida se pierde.
## Placeholder: cuadrado dorado con barra de vida.

signal rey_muerto

const TAMANO: float = 20.0
const ALTO_BARRA_VIDA: float = 5.0
const COLOR_REY := Color(0.95, 0.78, 0.2)

var vida_max: float = 200.0
var vida: float = vida_max


func recibir_dano(cantidad: float) -> void:
	if vida <= 0.0:
		return
	vida = maxf(0.0, vida - cantidad)
	queue_redraw()
	if vida <= 0.0:
		print("[Rey] ¡El Rey ha caído!")
		rey_muerto.emit()


func _draw() -> void:
	draw_rect(Rect2(-TAMANO, -TAMANO, TAMANO * 2, TAMANO * 2), COLOR_REY)
	var ancho := TAMANO * 2
	var y := -TAMANO - 10.0
	draw_rect(Rect2(-TAMANO, y, ancho, ALTO_BARRA_VIDA), Color(0.15, 0.15, 0.15))
	draw_rect(
		Rect2(-TAMANO, y, ancho * (vida / vida_max), ALTO_BARRA_VIDA),
		Color(0.95, 0.8, 0.3)
	)
