extends Node2D
# Cada capa (cielo, nubes, fondo, personaje...) es un nodo que dibuja su parte.
var m


func _draw() -> void:
	m.c = self
	m.call("pintar_" + name)
