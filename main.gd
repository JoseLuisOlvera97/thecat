extends Node2D

# --- Ajustes (cambia estos valores para modificar la dificultad) ---
const RADIO := 28.0
const VELOCIDAD := 220.0
const GRAVEDAD := 1200.0
const TINTA_MAX := 900.0
const RECARGA := 350.0
const VIDA_LINEA := 4.0

const DISTANCIA_MAX := 30000.0  # mas grande = la dificultad sube mas lento
const CAMARA_LENTA := 80.0  # avance de la camara si te atoras
const DURACION_DIA := 180.0  # segundos de un dia completo
const CLIMAS := ["Soleado", "Nublado", "Lluvia", "Tormenta de arena", "Nieve"]

var clima := ""
const CAPA := preload("res://capa.gd")
const CAPAS := ["cielo", "astros", "nubes", "lejos", "medio", "cerca", "arboles", "mundo", "enemigos", "personaje", "clima", "luz", "primer_plano", "ui"]
const CLAVE := {"Soleado": "sol", "Nublado": "nub", "Lluvia": "llu", "Tormenta de arena": "are", "Nieve": "nie"}
var c: CanvasItem   # la capa que esta dibujando en este momento
var tex := {}
var deco := []       # {t, x, y, esc}: decoración estática del escenario
var arboles: Array = []  # árboles grandes anclados a plataformas del mundo
var luciernagas: Array = []
var espera_luciernagas := 5.0
var tiempo_relampago := 0.0
var relampago := 0.0
var rayo_puntos := PackedVector2Array()
var rayo_ramales: Array = []
var limpieza := 0.0
const DECO := ["arbusto", "flores", "valla", "caja", "hongo", "barril", "telarana", "tronco", "piedras", "cartel", "liana"]
var intensidad := 0.0     # 0 = sin efecto, 1 = clima completo
var tiempo_clima := 0.0
var espera_volador := 0.0
var rocas := []      # Rect2
var bolas := []      # {p, base, fase}
var hora := 0.0       # 0 = medianoche, 0.5 = mediodia
var reloj := 0.0
var pos: Vector2
var vel: Vector2
var cam_x := 0.0
var tinta := TINTA_MAX
var lineas := []      # {a, b, t}
var suelos := []      # Rect2
var pinchos := []     # Rect2
var enemigos := []    # {p, base, fase}
var estrellas := []   # Vector2
var fin_mundo := 0.0
var altura := 560.0
var vidas := 3
var invencible := 0.0
var distancia := 0   # metros
var monedas_totales := 0   # acumuladas, se guardan (para una futura tienda)
var monedas_nivel := 0     # solo las de la partida actual
var municion := {"piedra": 0, "flecha": 0}
var arma := "piedra"
var items := []      # {p, base, fase, tipo}
var disparos := []   # {p, v, tipo}
var espera_item := 0.0
var en_suelo := 0.0
var tiro := 0.0
var inicio := Vector2.ZERO
var arrastro := false
var menu := ""       # "", "pausa" o "confirmar"
var accion := ""
var aviso := ""
const OPCIONES := ["Reanudar", "Reiniciar", "Menu principal"]
var record := 0
var tiempo := 0.0
var fin := false
var espera := 0.0
var dedo := -1
var ultimo := Vector2.ZERO


func _ready() -> void:
	for f in DirAccess.get_files_at("res://assets"):
		var n := f.trim_suffix(".remap").trim_suffix(".import")
		if n.ends_with(".png"):
			T(n.get_basename())
	for n in CAPAS:  # una capa (nodo) por cada elemento, de atras hacia adelante
		var l := Node2D.new()
		l.name = n
		l.set_script(CAPA)
		l.set("m", self)
		if n == "luz" or n == "astros":
			# Suaviza los gradientes radiales del pase de iluminación.
			l.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		add_child(l)
	randomize()
	var f := FileAccess.open("user://datos.save", FileAccess.READ)
	if f:
		record = f.get_32()
		monedas_totales = f.get_32()
	reiniciar()


func reiniciar() -> void:
	pos = Vector2(300, 400)
	vel = Vector2.ZERO
	cam_x = 0.0
	tinta = TINTA_MAX
	for lista in [lineas, suelos, pinchos, enemigos, estrellas, rocas, bolas, items, disparos, deco, arboles, luciernagas]:
		lista.clear()
	relampago = 0.0
	reiniciar_temporizador_relampago()
	rayo_puntos.clear()
	rayo_ramales.clear()
	espera_luciernagas = randf_range(4.0, 8.0)
	suelos.append(Rect2(0, 560, 1100, 600))
	# Árbol inicial: la base coincide exactamente con la plataforma de inicio.
	arboles.append({"x": 190.0, "y": 560.0, "tipo": "arbol_gigante_0", "esc": 0.68, "fase": randf() * TAU, "flip": false})
	deco.append({"t": "flores", "x": 405.0, "y": 560.0, "esc": 1.0})
	deco.append({"t": "arbusto", "x": 485.0, "y": 560.0, "esc": 1.15})
	deco.append({"t": "barril", "x": 585.0, "y": 560.0, "esc": 0.95})
	deco.append({"t": "farol", "x": 760.0, "y": 560.0, "esc": 1.0})
	deco.append({"t": "valla", "x": 880.0, "y": 560.0, "esc": 1.0})
	deco.append({"t": "telarana", "x": 955.0, "y": 505.0, "esc": 0.9})
	deco.append({"t": "cartel", "x": 1045.0, "y": 560.0, "esc": 0.95})
	fin_mundo = 1100.0
	altura = 560.0
	vidas = 3
	distancia = 0
	monedas_nivel = 0
	municion = {"piedra": 0, "flecha": 0}
	espera_item = 3.0
	invencible = 0.0
	tiempo = 0.0
	fin = false
	dedo = -1
	if clima == "":
		clima = "Soleado"
		hora = 0.4
	tiempo_clima = maxf(tiempo_clima, 60.0)
	espera_volador = 6.0


func reiniciar_temporizador_relampago() -> void:
	tiempo_relampago = randf_range(5.0, 10.0)


func cambiar_clima() -> void:
	var anterior := clima
	while clima == anterior:
		clima = CLIMAS.pick_random()
	intensidad = 0.0
	tiempo_clima = randf_range(40, 70)  # segundos que dura cada clima


func dificultad() -> float:  # de 0 (inicio) a 1 (maximo)
	return clampf((pos.x - 300) / DISTANCIA_MAX, 0, 1)


func terrestre(x: float, p: Vector2) -> Dictionary:
	var e := {"min": x + 30, "p": p, "base": p.y, "fase": randf() * TAU}
	if dificultad() > 0.25 and randf() < 0.5:
		e["rata"] = true  # rata radiactiva: mas rapida
	return e


func generar() -> void:
	var d := dificultad()
	var hueco := randf_range(lerpf(140, 220, d), lerpf(210, 360, d))
	for i in 3:  # estrellas sobre el hueco
		estrellas.append(Vector2(fin_mundo + hueco * (i + 1) / 4.0, altura - 110))
	var x := fin_mundo + hueco
	var ancho := randf_range(450, 850)
	altura = clampf(altura + randf_range(-70, 70), 460, 620)
	suelos.append(Rect2(x, altura, ancho, 600))
	# Los árboles grandes pertenecen al mundo y solo nacen sobre plataformas reales.
	# Así nunca aparecen suspendidos sobre un hueco ni quedan fijos a la cámara.
	if ancho >= 560.0 and randf() < 0.48:
		var tipo_arbol: String = ["arbol_gigante_0", "arbol_gigante_1", "arbol_gigante_2"].pick_random()
		var escala_arbol := randf_range(0.56, 0.70)
		var margen_arbol := minf(145.0, ancho * 0.24)
		var x_arbol := x + randf_range(margen_arbol, ancho - margen_arbol)
		arboles.append({"x": x_arbol, "y": altura, "tipo": tipo_arbol, "esc": escala_arbol, "fase": randf() * TAU, "flip": randf() < 0.5})
	# Más elementos decorativos por plataforma, sin convertirlos en obstáculos.
	for i in randi_range(3, 6):
		var tipo: String = DECO.pick_random()
		var y_deco := altura
		if tipo == "telarana" or tipo == "liana":
			y_deco -= randf_range(42.0, 72.0)  # cuelga sobre el camino
		deco.append({"t": tipo, "x": x + randf_range(38, ancho - 38), "y": y_deco, "esc": randf_range(0.82, 1.16)})
	if randf() < 0.28:
		deco.append({"t": "farol", "x": x + randf_range(70, ancho - 70), "y": altura, "esc": randf_range(0.9, 1.08)})
	if randf() < lerpf(0.1, 0.8, d):
		pinchos.append(Rect2(x + ancho * 0.5, altura - 30, randf_range(50, lerpf(70, 140, d)), 30))
	if randf() < lerpf(0.2, 0.85, d):
		var p := Vector2(x + ancho * 0.75, altura - 26)
		enemigos.append(terrestre(x, p))
	if d > 0.15 and randf() < lerpf(0.2, 0.65, d):
		rocas.append(Rect2(x + ancho * 0.25, altura - 55, 55, 55))
	if d > 0.3 and randf() < lerpf(0.2, 0.65, d):
		var b := Vector2(x - hueco * 0.5, altura - 220)
		bolas.append({"p": b, "base": b.y, "fase": randf() * TAU})
	if d > 0.6 and randf() < 0.5:  # segundo enemigo en niveles altos
		var p2 := Vector2(x + ancho * 0.4, altura - 26)
		enemigos.append(terrestre(x, p2))
	fin_mundo = x + ancho


func _unhandled_input(e: InputEvent) -> void:
	if menu != "":
		if e is InputEventScreenTouch and e.pressed:
			tocar_menu(e.position)
		return
	if e is InputEventScreenTouch:
		if e.pressed and not fin and boton_pausa().has_point(e.position):
			abrir_pausa()
			return
		var mundo: Vector2 = e.position + Vector2(cam_x, 0)
		if fin:
			if e.pressed and espera <= 0.0:
				reiniciar()
		elif e.pressed and dedo == -1:
			dedo = e.index
			inicio = e.position
			ultimo = mundo
			arrastro = false
		elif not e.pressed and e.index == dedo:
			dedo = -1
			if not arrastro:
				if mundo.distance_to(pos) < 70:
					saltar()
				else:
					lanzar(mundo)
	elif e is InputEventScreenDrag and e.index == dedo and not fin:
		if e.position.distance_to(inicio) > 20:
			arrastro = true
		if not arrastro:
			return
		var mundo: Vector2 = e.position + Vector2(cam_x, 0)
		var largo := ultimo.distance_to(mundo)
		if largo >= 16 and tinta >= largo:
			lineas.append({"a": ultimo, "b": mundo, "t": VIDA_LINEA})
			tinta -= largo
			ultimo = mundo


func boton_pausa() -> Rect2:
	return Rect2(get_viewport_rect().size.x - 110, 20, 90, 90)


func boton(i: int) -> Rect2:  # botones centrados del menu
	var tam := get_viewport_rect().size
	return Rect2(tam.x / 2 - 230, tam.y / 2 - 120 + i * 120, 460, 90)


func abrir_pausa() -> void:
	menu = "pausa"
	aviso = ""
	dedo = -1


func tocar_menu(donde: Vector2) -> void:
	if menu == "pausa":
		for i in OPCIONES.size():
			if boton(i).has_point(donde):
				accion = OPCIONES[i]
				menu = "" if accion == "Reanudar" else "confirmar"
				aviso = ""
	elif boton(1).has_point(donde):  # No
		menu = "pausa"
	elif boton(0).has_point(donde):  # Si
		if accion == "Reiniciar":
			record = maxi(record, distancia)
			guardar()
			menu = ""
			reiniciar()
		else:  # Menu principal: pendiente
			menu = "pausa"
			aviso = "Menu principal: proximamente"


func saltar() -> void:
	if en_suelo > 0:
		vel.y = -520
		en_suelo = 0


func lanzar(destino: Vector2) -> void:
	if municion[arma] <= 0:
		arma = "flecha" if arma == "piedra" else "piedra"
	if municion[arma] <= 0:
		return
	municion[arma] -= 1
	tiro = 0.25
	var v: Vector2
	if arma == "flecha":  # va recta
		v = pos.direction_to(destino) * 1100
	else:  # la piedra hace un arco hasta donde tocas
		var t := maxf(pos.distance_to(destino) / 700.0, 0.2)
		v = (destino - pos) / t - Vector2(0, 450 * t)
	disparos.append({"p": pos, "v": v, "tipo": arma})


func guardar() -> void:
	var f := FileAccess.open("user://datos.save", FileAccess.WRITE)
	if f:
		f.store_32(record)
		f.store_32(monedas_totales)


func _notification(que: int) -> void:
	if que == NOTIFICATION_APPLICATION_PAUSED or que == NOTIFICATION_WM_CLOSE_REQUEST:
		guardar()
		if que == NOTIFICATION_APPLICATION_PAUSED and not fin and menu == "":
			abrir_pausa()


func _physics_process(delta: float) -> void:
	espera -= delta
	if fin or menu != "":
		return
	tiempo += delta
	invencible -= delta
	en_suelo -= delta
	tiro -= delta
	distancia = maxi(distancia, int((pos.x - 300) / 50))
	espera_item -= delta
	if espera_item <= 0:
		espera_item = randf_range(8, 12)
		var q := Vector2(cam_x + get_viewport_rect().size.x + 40, randf_range(180, 380))
		items.append({"p": q, "base": q.y, "fase": randf() * TAU, "tipo": ["piedra", "flecha"].pick_random()})
	for it in items.duplicate():
		it.p.x -= 60 * delta
		it.p.y = it.base + sin(tiempo * 2 + it.fase) * 35
		if it.p.distance_to(pos) < RADIO + 28:
			municion[it.tipo] += 5
			arma = it.tipo
			items.erase(it)
	for t in disparos.duplicate():
		if t.tipo == "piedra":
			t.v.y += 900 * delta
		t.p += t.v * delta
		for en in enemigos:
			if en.p.distance_to(t.p) < 36:
				enemigos.erase(en)
				disparos.erase(t)
				break
	if dedo == -1:
		tinta = minf(TINTA_MAX, tinta + RECARGA * delta)
	for l in lineas:
		l.t -= delta
	lineas = lineas.filter(func(l): return l.t > 0)

	espera_volador -= delta
	if espera_volador <= 0 and dificultad() > 0.2:
		espera_volador = lerpf(8.0, 2.5, dificultad()) * randf_range(0.8, 1.2)
		var v := Vector2(cam_x + get_viewport_rect().size.x + 50, randf_range(120, 400))
		enemigos.append({"p": v, "base": v.y, "fase": randf() * TAU, "vuela": true})

	while fin_mundo < cam_x + get_viewport_rect().size.x + 600:
		generar()

	# Aumenta la velocidad poco a poco
	var rapidez := minf(VELOCIDAD + tiempo * 2.0, 360.0)
	var paso := delta / 4.0  # subpasos para no atravesar las lineas
	for i in 4:
		vel.x = move_toward(vel.x, rapidez, 900 * paso)
		vel.y = minf(vel.y + GRAVEDAD * paso, 900)
		pos += vel * paso
		for l in lineas:
			chocar(l.a, l.b)
		for s in suelos:
			var esquina: Vector2 = s.position
			chocar(esquina, Vector2(s.end.x, esquina.y))
			chocar(esquina, Vector2(esquina.x, s.end.y))
		for r in rocas:
			chocar(r.position, Vector2(r.end.x, r.position.y))
			chocar(r.position, Vector2(r.position.x, r.end.y))
			chocar(Vector2(r.end.x, r.position.y), r.end)
	# La camara nunca se detiene; al destrabarte recuperas tu posicion normal
	cam_x = maxf(cam_x + CAMARA_LENTA * delta, pos.x - 300)

	for en in enemigos:
		if en.has("vuela"):  # el murcielago busca tu altura
			en.p.x -= 110 * delta
			en.base = move_toward(en.base, pos.y, 60 * delta)
		else:
			en.p.x = maxf(en.p.x - (80 if en.has("rata") else 40) * delta, en.get("min", 0.0))
		en.p.y = en.base + (sin(tiempo * 3 + en.fase) * 40 if en.has("vuela") else 0.0)
		if en.p.distance_to(pos) < RADIO + 26:
			herir()
	for b in bolas:
		b.p.y = b.base + sin(tiempo * 2 + b.fase) * 90
		if b.p.distance_to(pos) < RADIO + 20:
			herir()
	for p in pinchos:
		if pos.distance_to(pos.clamp(p.position, p.end)) < RADIO - 4:
			herir()
	for s in estrellas.duplicate():
		if s.distance_to(pos) < RADIO + 20:
			estrellas.erase(s)
			monedas_totales += 1
			monedas_nivel += 1
	if pos.y > get_viewport_rect().size.y + 80 or pos.x + RADIO < cam_x:
		herir(true)

	limpieza -= delta  # borra lo que quedo atras (cada 0.5 s)
	if limpieza <= 0:
		limpieza = 0.5
		var izq := cam_x - 150
		suelos = suelos.filter(func(r): return r.end.x > izq)
		arboles = arboles.filter(func(a): return a.x > izq)
		pinchos = pinchos.filter(func(r): return r.end.x > izq)
		rocas = rocas.filter(func(r): return r.end.x > izq)
		bolas = bolas.filter(func(b): return b.p.x > izq)
		enemigos = enemigos.filter(func(en): return en.p.x > izq)
		estrellas = estrellas.filter(func(m): return m.x > izq)
		deco = deco.filter(func(d): return d.x > izq)
		items = items.filter(func(it): return it.p.x > izq)
		disparos = disparos.filter(func(t): return t.p.x > izq and t.p.x < cam_x + 2000 and t.p.y > -300 and t.p.y < 1200)


func chocar(a: Vector2, b: Vector2) -> void:
	if maxf(a.x, b.x) < pos.x - RADIO or minf(a.x, b.x) > pos.x + RADIO or maxf(a.y, b.y) < pos.y - RADIO or minf(a.y, b.y) > pos.y + RADIO:
		return
	var cerca := Geometry2D.get_closest_point_to_segment(pos, a, b)
	var d := pos.distance_to(cerca)
	if d >= RADIO or d < 0.01:
		return
	var n := (pos - cerca) / d
	pos = cerca + n * RADIO
	if n.y < -0.5:
		en_suelo = 0.12
	if vel.dot(n) < 0:
		vel -= n * vel.dot(n)


func herir(caida := false) -> void:
	if invencible > 0 and not caida:
		return
	vidas -= 1
	invencible = 1.5
	if vidas <= 0:
		fin = true
		espera = 0.8
		record = maxi(record, distancia)
		guardar()
	elif caida:  # rescate: reaparece sobre una linea temporal
		pos = Vector2(cam_x + 300, 150)
		vel = Vector2.ZERO
		lineas.append({"a": pos + Vector2(-80, 120), "b": pos + Vector2(420, 120), "t": 3.0})


func _process(delta: float) -> void:
	for l in get_children():
		l.queue_redraw()
	if menu != "":
		return
	reloj += delta
	hora = fposmod(hora + delta / DURACION_DIA, 1.0)
	actualizar_efectos_ambiente(delta)
	# El clima aparece y se va poco a poco (10 segundos)
	tiempo_clima -= delta
	intensidad = move_toward(intensidad, 1.0 if tiempo_clima > 0 else 0.0, delta / 10.0)
	if tiempo_clima <= 0 and intensidad == 0:
		cambiar_clima()


func actualizar_efectos_ambiente(delta: float) -> void:
	var noche := luz_actual() < 0.30
	if noche:
		espera_luciernagas -= delta
		if espera_luciernagas <= 0.0 and luciernagas.size() < 55:
			crear_luciernagas()
			espera_luciernagas = randf_range(17.0, 27.0)
	else:
		luciernagas.clear()
		espera_luciernagas = randf_range(5.0, 9.0)

	for f in luciernagas.duplicate():
		f.vida -= delta
		f.p.x += f.vel * delta
		f.p.y += sin(reloj * 1.8 + f.fase) * 13.0 * delta
		var ancho_pantalla := get_viewport_rect().size.x
		if f.p.x < -20.0:
			f.p.x = ancho_pantalla + 20.0
		elif f.p.x > ancho_pantalla + 20.0:
			f.p.x = -20.0
		if f.vida <= 0.0:
			luciernagas.erase(f)

	# Relámpagos aleatorios durante la lluvia: cada destello ilumina toda la escena.
	if clima == "Lluvia" and intensidad > 0.30:
		tiempo_relampago -= delta
		if tiempo_relampago <= 0.0:
			tiempo_relampago = randf_range(7.0, 15.0)
			relampago = 1.0
			crear_rayo()
	else:
		tiempo_relampago = maxf(tiempo_relampago, 3.0)
		relampago = move_toward(relampago, 0.0, delta * 7.0)
	if clima == "Lluvia" and intensidad > 0.30:
		relampago = move_toward(relampago, 0.0, delta * 5.0)


func crear_luciernagas() -> void:
	var tam := get_viewport_rect().size
	for i in randi_range(14, 22):
		var q := Vector2(randf_range(20.0, tam.x - 20.0), randf_range(70.0, tam.y * 0.76))
		luciernagas.append({"p": q, "fase": randf() * TAU, "vida": randf_range(13.0, 22.0), "vel": randf_range(-9.0, 12.0)})


func crear_rayo() -> void:
	var tam := get_viewport_rect().size
	var x := randf_range(tam.x * 0.18, tam.x * 0.82)
	var y := -8.0
	var final_y := randf_range(tam.y * 0.55, tam.y * 0.82)
	rayo_puntos = PackedVector2Array([Vector2(x, y)])
	while y < final_y:
		x += randf_range(-29.0, 29.0)
		y += randf_range(28.0, 55.0)
		rayo_puntos.append(Vector2(x, y))
	rayo_ramales.clear()
	if rayo_puntos.size() > 3:
		var rama := PackedVector2Array()
		var inicio_rama: Vector2 = rayo_puntos[randi_range(2, rayo_puntos.size() - 2)]
		rama.append(inicio_rama)
		var rx := inicio_rama.x
		var ry := inicio_rama.y
		for i in 3:
			rx += randf_range(14.0, 28.0)
			ry += randf_range(13.0, 25.0)
			rama.append(Vector2(rx, ry))
		rayo_ramales.append(rama)


func luz_actual() -> float:
	# Curva suave: evita saltos de exposición en amanecer y atardecer.
	var ciclo := 0.5 - cos(hora * TAU) * 0.5
	return smoothstep(0.025, 0.975, ciclo)


func T(n: String) -> Texture2D:
	if not tex.has(n):
		tex[n] = load("res://assets/%s.png" % n)
	return tex[n]


func pant_t() -> void:
	c.draw_set_transform(Vector2.ZERO)


func mundo_t() -> void:
	c.draw_set_transform(Vector2(-cam_x, 0))


# Dibuja un sprite centrado en p (coordenadas del mundo)
func spr(n: String, p: Vector2, esc := 1.0, rot := 0.0, mod := Color.WHITE) -> void:
	var t := T(n)
	c.draw_set_transform(p - Vector2(cam_x, 0), rot, Vector2(esc, esc))
	c.draw_texture(t, -t.get_size() / 2, mod)


# Igual, pero con los pies del sprite en la altura y_pies
func pies(n: String, x: float, y_pies: float, esc := 1.0) -> void:
	spr(n, Vector2(x, y_pies - T(n).get_size().y * esc / 2), esc)


func n_climas() -> int:  # capas de escenario a dibujar: la soleada y el clima actual encima
	return 1 if clima == "Soleado" else 2


func clima_i(i: int) -> String:
	return "Soleado" if i == 0 else clima


func alfa_i(i: int) -> float:
	return 1.0 if i == 0 else intensidad


func pintar_cielo() -> void:
	var tam := get_viewport_rect().size
	var luz := luz_actual()
	var cielo := Color("101a40").lerp(Color("8fd3ff"), luz)
	cielo = cielo.lerp(Color("ff9a5c"), (1 - absf(luz - 0.5) * 2) * 0.6)
	if clima == "Nublado" or clima == "Lluvia" or clima == "Nieve":
		cielo = cielo.lerp(Color("6b7480"), 0.5 * intensidad)
	elif clima == "Tormenta de arena":
		cielo = cielo.lerp(Color("c8a060"), 0.7 * intensidad)
	pant_t()
	var arriba := cielo.darkened(0.25)
	var abajo := cielo.lightened(0.15)
	c.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(tam.x, 0), tam, Vector2(0, tam.y)]), PackedColorArray([arriba, arriba, abajo, abajo]))
	if luz < 0.4:  # estrellas: una sola llamada de dibujo
		var pts := PackedVector2Array()
		for i in 60:
			var e := Vector2(fposmod(i * 173.3, tam.x), fposmod(i * 67.7, tam.y * 0.6))
			pts.append(e)
			pts.append(e + Vector2(4, 0))
		c.draw_multiline(pts, Color(1, 1, 1, 1 - luz * 2.5), 4)


func pintar_astros() -> void:
	var tam := get_viewport_rect().size
	var de_dia := hora >= 0.25 and hora < 0.75
	var avance := fposmod(hora - 0.25, 0.5) * 2.0
	var astro := Vector2(tam.x * avance, tam.y * 0.55 - sin(avance * PI) * tam.y * 0.4)
	var t := T("sol" if de_dia else "luna")
	var opacidad_astro: float = 1.0 if clima == "Soleado" else 1.0 - 0.85 * intensidad
	pant_t()
	if de_dia:
		var fuerza_dia: float = luz_actual() * opacidad_astro
		# Halo y haces detrás de las montañas: las siluetas del paisaje los ocultan.
		dibujar_resplandor(astro, 190.0, Color(1.0, 0.78, 0.38), 0.19 * fuerza_dia)
		for j in range(7):
			var desplazamiento: float = float(j) - 3.0
			var origen_rayo: Vector2 = astro + Vector2(desplazamiento * 8.0, 34.0)
			var destino_rayo: Vector2 = Vector2(astro.x + desplazamiento * 74.0, tam.y + 80.0)
			dibujar_haz_luz(origen_rayo, destino_rayo, 18.0 + float(j % 3) * 8.0, Color(1.0, 0.83, 0.54), 0.022 * fuerza_dia)
		for i in range(16):
			var angulo: float = TAU * float(i) / 16.0 + reloj * 0.018
			var inicio_rayo: Vector2 = astro + Vector2(cos(angulo), sin(angulo)) * 48.0
			var fin_rayo: Vector2 = astro + Vector2(cos(angulo), sin(angulo)) * (72.0 + 9.0 * sin(reloj + float(i)))
			c.draw_line(inicio_rayo, fin_rayo, Color(1.0, 0.88, 0.55, 0.20 * opacidad_astro), 2.0, true)
	else:
		dibujar_resplandor(astro, 125.0, Color(0.52, 0.68, 1.0), 0.17 * opacidad_astro)
		dibujar_resplandor(astro, 62.0, Color(0.70, 0.80, 1.0), 0.10 * opacidad_astro)
	c.draw_texture(t, astro - t.get_size() / 2, Color(1.0, 1.0, 1.0, opacidad_astro))


func pintar_nubes() -> void:
	var tam := get_viewport_rect().size
	var objetivo: int = {"Soleado": 2, "Nublado": 12, "Lluvia": 10, "Nieve": 8, "Tormenta de arena": 0}[clima]
	var cuantas := int(lerpf(2, objetivo, intensidad)) if clima != "Soleado" else 2
	var gris := Color.WHITE.lerp(Color(0.6, 0.63, 0.7), intensidad if clima != "Soleado" else 0.0)
	var esc := 1.0 + (0.6 * intensidad if clima != "Soleado" else 0.0)
	for i in cuantas:
		var p := Vector2(fposmod(i * 317.0 + reloj * 20 - cam_x * 0.2, tam.x + 300) - 150, 40 + fposmod(i * 83.0, 200))
		c.draw_set_transform(p, 0, Vector2(esc, esc))
		c.draw_texture(T("nube_%d" % (i % 3)), Vector2.ZERO, gris)
	if clima == "Soleado" or clima == "Nublado":
		pant_t()
		for i in 5:
			var bx := fposmod(i * 283.0 + reloj * 13.0 - cam_x * 0.10, tam.x + 80.0) - 40.0
			var by := 90.0 + fposmod(i * 47.0, 115.0)
			var ala := Color(0.16, 0.29, 0.39, 0.68 if clima == "Soleado" else 0.32 * intensidad)
			c.draw_line(Vector2(bx - 6.0, by), Vector2(bx, by + 3.0), ala, 2.0, true)
			c.draw_line(Vector2(bx, by + 3.0), Vector2(bx + 6.0, by), ala, 2.0, true)


func paralaje(capa: String, f: float) -> void:
	var tam := get_viewport_rect().size
	pant_t()
	for i in n_climas():
		var t := T("%s_%s" % [capa, CLAVE[clima_i(i)]])
		var w := t.get_size().x
		var x := -fposmod(cam_x * f, w)
		var mod := Color(1, 1, 1, alfa_i(i))
		while x < tam.x:
			c.draw_texture(t, Vector2(x, tam.y - t.get_size().y), mod)
			x += w


func pintar_lejos() -> void:
	paralaje("lejos", 0.08)
	pintar_cascadas()


func pintar_cascadas() -> void:
	# La cascada coincide con la cascada dibujada en paisaje() de gen_assets.py.
	# Se añade agua animada encima, conservando el paralaje del fondo.
	var tam := get_viewport_rect().size
	var fondo := T("lejos_sol")
	var ancho_fondo := float(fondo.get_size().x)
	var x_tile := -fposmod(cam_x * 0.08, ancho_fondo)
	var alto_fondo := float(fondo.get_size().y)
	var y_inicio := tam.y - alto_fondo + 124.0 * 4.0
	var luz_agua: float = luz_actual()
	var color_agua: Color = Color(0.10, 0.30, 0.52).lerp(Color(0.30, 0.70, 0.91), luz_agua)
	var tono_crepusculo: float = clampf(1.0 - absf(luz_agua - 0.5) * 2.0, 0.0, 1.0)
	color_agua = color_agua.lerp(Color(0.65, 0.48, 0.42), tono_crepusculo * 0.20)
	if clima == "Lluvia" or clima == "Nublado":
		color_agua = color_agua.lerp(Color(0.25, 0.38, 0.55), intensidad * 0.42)
	elif clima == "Tormenta de arena":
		color_agua = color_agua.lerp(Color(0.48, 0.42, 0.30), intensidad * 0.30)
	pant_t()
	while x_tile < tam.x:
		var x_agua := x_tile + 190.0 * 4.0
		if x_agua > -120.0 and x_agua < tam.x + 120.0:
			var base_y := tam.y
			var ancho_arriba := 38.0
			var ancho_abajo := 65.0
			var oleaje := sin(reloj * 2.7 + x_tile * 0.01) * 5.0
			var puntos := PackedVector2Array([
				Vector2(x_agua - ancho_arriba, y_inicio),
				Vector2(x_agua + ancho_arriba, y_inicio),
				Vector2(x_agua + ancho_abajo + oleaje, base_y),
				Vector2(x_agua - ancho_abajo + oleaje, base_y)
			])
			c.draw_polygon(puntos, PackedColorArray([
				Color(color_agua.r * 0.88, color_agua.g * 0.96, color_agua.b, 0.56),
				Color(color_agua.r * 1.12, color_agua.g * 1.12, minf(color_agua.b * 1.12, 1.0), 0.68),
				Color(color_agua.r * 0.78, color_agua.g * 0.90, color_agua.b, 0.48),
				Color(color_agua.r, color_agua.g, color_agua.b, 0.52)
			]))
			# Hebras de agua que bajan a velocidades distintas.
			for j in 9:
				var franja_y := y_inicio + fposmod(float(j) * 61.0 + reloj * (115.0 + float(j % 3) * 27.0), maxf(base_y - y_inicio, 1.0))
				var franja_x := x_agua + sin(reloj * 3.2 + j * 1.9) * (12.0 + float(j % 3) * 5.0)
				var largo := 14.0 + float(j % 4) * 9.0
				var brillo_agua: Color = color_agua.lightened(0.55)
				c.draw_line(Vector2(franja_x, franja_y), Vector2(franja_x + 3.0, minf(franja_y + largo, base_y)), Color(brillo_agua.r, brillo_agua.g, brillo_agua.b, 0.58), 2.0, true)
			# Espuma, gotas y reflejos horizontales en la poza inferior.
			for j in 7:
				var fase_gota := reloj * (2.1 + float(j % 3) * 0.35) + float(j) * 1.4
				var gota := Vector2(x_agua + sin(fase_gota) * (23.0 + float(j % 3) * 8.0), base_y - 8.0 - absf(sin(fase_gota * 1.7)) * 18.0)
				var color_gota: Color = color_agua.lightened(0.62)
				c.draw_circle(gota, 2.0 + float(j % 2), Color(color_gota.r, color_gota.g, color_gota.b, 0.66))
			for j in 4:
				var fase_onda := reloj * (1.1 + float(j) * 0.12) + float(j) * 1.7
				var ancho_onda := 13.0 + float(j) * 11.0
				var centro_onda := x_agua + sin(fase_onda) * 13.0
				var y_onda := base_y - 7.0 + float(j) * 2.0
				var reflejo_agua: Color = color_agua.lightened(0.48)
				c.draw_line(Vector2(centro_onda - ancho_onda, y_onda), Vector2(centro_onda + ancho_onda, y_onda), Color(reflejo_agua.r, reflejo_agua.g, reflejo_agua.b, 0.34 - float(j) * 0.045), 2.0, true)
			# Bruma muy tenue donde golpea el agua.
			for j in 5:
				var fase_bruma := reloj * 0.8 + float(j) * 1.3
				var nube_bruma := Vector2(x_agua + sin(fase_bruma) * (24.0 + float(j) * 5.0), base_y - 12.0 - absf(cos(fase_bruma)) * 13.0)
				c.draw_circle(nube_bruma, 3.0 + float(j % 2) * 2.0, Color(0.75, 0.91, 1.0, 0.10))
		x_tile += ancho_fondo


func pintar_medio() -> void:
	paralaje("medio", 0.2)


func pintar_arboles() -> void:
	# Árboles del primer plano medio: se dibujan antes que las plataformas.
	# El punto de apoyo del sprite es su borde inferior central (raíces sobre el suelo).
	var tam := get_viewport_rect().size
	for arbol: Dictionary in arboles:
		var x_pantalla: float = arbol.x - cam_x
		if x_pantalla < -520.0 or x_pantalla > tam.x + 520.0:
			continue
		var textura := T(arbol.tipo)
		var escala: float = arbol.esc
		var inclinacion := sin(reloj * 0.48 + arbol.fase) * 0.0035
		var escala_x := -escala if arbol.flip else escala
		var tinte_arbol := Color.WHITE
		if clima == "Nieve":
			tinte_arbol = Color.WHITE.lerp(Color(0.80, 0.88, 1.0), intensidad * 0.75)
		elif clima == "Tormenta de arena":
			tinte_arbol = Color.WHITE.lerp(Color(0.94, 0.78, 0.56), intensidad * 0.62)
		elif clima == "Lluvia" or clima == "Nublado":
			tinte_arbol = Color.WHITE.lerp(Color(0.78, 0.86, 0.92), intensidad * 0.32)
		c.draw_set_transform(Vector2(x_pantalla, arbol.y + 2.0), inclinacion, Vector2(escala_x, escala))
		c.draw_texture(textura, Vector2(-textura.get_width() * 0.5, -textura.get_height()), tinte_arbol)
	pant_t()


func pintar_cerca() -> void:
	# Vegetación frontal discreta con paralaje; los árboles grandes se dibujan
	# en pintar_arboles() como objetos anclados al suelo del mundo.
	paralaje("cerca", 0.45)
	var tam := get_viewport_rect().size
	pant_t()
	# Hojas sueltas muy discretas; solo aportan viento, no sustituyen árboles.
	for i in 4:
		var lado_x := 42.0 if i % 2 == 0 else tam.x - 42.0
		var x := lado_x + sin(reloj * 0.72 + i * 1.7) * (5.0 + float(i % 2) * 3.0)
		var y := 170.0 + float((i * 53) % 90)
		var hoja := T("hoja_%d" % (i % 3))
		c.draw_set_transform(Vector2(x, y), sin(reloj * 0.9 + i) * 0.12, Vector2(0.25, 0.25))
		c.draw_texture(hoja, -hoja.get_size() / 2, Color(0.58, 0.88, 0.42, 0.68))
	pant_t()


func pintar_mundo() -> void:
	var izq := cam_x - 120
	var der := cam_x + get_viewport_rect().size.x + 120
	mundo_t()
	for i in n_climas():
		var k: String = CLAVE[clima_i(i)]
		var mod := Color(1, 1, 1, alfa_i(i))
		var pasto := T("pasto_" + k)
		var tierra := T("tierra_" + k)
		for r in suelos:
			if r.end.x < izq or r.position.x > der:
				continue
			c.draw_texture_rect(tierra, Rect2(r.position + Vector2(0, 14), r.size - Vector2(0, 14)), true, mod)
			c.draw_texture_rect(pasto, Rect2(r.position.x, r.position.y - 4, r.size.x, pasto.get_size().y), true, mod)
	# Sombras proyectadas por las copas: siguen la cámara y se alargan con el sol bajo.
	var avance_solar: float = fposmod(hora - 0.25, 0.5) * 2.0
	var altura_solar: float = sin(avance_solar * PI)
	var largo_sombra: float = lerpf(3.25, 1.15, clampf(altura_solar, 0.0, 1.0))
	var direccion_sombra: float = 1.0 if hora < 0.5 else -1.0
	for arbol: Dictionary in arboles:
		var x_arbol_mundo: float = float(arbol.get("x", 0.0))
		if x_arbol_mundo < izq or x_arbol_mundo > der:
			continue
		var escala_arbol: float = float(arbol.get("esc", 0.68))
		var radio_sombra: float = 42.0 * escala_arbol / 0.68
		var y_base_arbol: float = float(arbol.get("y", 560.0))
		var centro_sombra: Vector2 = Vector2(x_arbol_mundo - cam_x + direccion_sombra * 42.0 * largo_sombra * escala_arbol, y_base_arbol - 1.0)
		c.draw_set_transform(centro_sombra, 0.0, Vector2(1.45 * largo_sombra, 0.27))
		c.draw_circle(Vector2.ZERO, radio_sombra, Color(0.025, 0.055, 0.040, 0.13 + 0.08 * luz_actual()))
		c.draw_set_transform(Vector2(x_arbol_mundo - cam_x, y_base_arbol - 1.0), 0.0, Vector2(1.2, 0.25))
		c.draw_circle(Vector2.ZERO, 27.0 * escala_arbol / 0.68, Color(0.018, 0.035, 0.025, 0.28))
		var fase_arbol: float = float(arbol.get("fase", 0.0))
		var fase_luz: float = reloj * 0.35 + fase_arbol
		var luz_filtrada: float = luz_actual() * (1.0 - intensidad * 0.78)
		for j in range(3):
			var fase_mancha: float = fase_luz + float(j) * 2.1
			var mancha: Vector2 = Vector2(sin(fase_mancha) * radio_sombra * 0.78, -4.0 + cos(fase_mancha * 0.8) * 2.0)
			c.draw_circle(mancha, 5.0 + float(j % 2) * 3.0, Color(1.0, 0.84, 0.48, 0.045 * luz_filtrada))
		mundo_t()
	for d in deco:
		if d.x > izq and d.x < der:
			pies(d.t, d.x, d.y + 4, d.get("esc", 1.0))
	# Brotes pixelados con oscilación suave: dan vida al borde de cada plataforma.
	for r in suelos:
		if r.end.x < izq or r.position.x > der:
			continue
		var cantidad_brotes := int(r.size.x / 105.0)
		var plataforma: Rect2 = r
		for j in cantidad_brotes:
			var gx: float = plataforma.position.x + 32.0 + float(j) * 101.0 + float((j * 17) % 23)
			var gy: float = plataforma.position.y - 5.0
			var fuerza_viento := 1.0 + 0.42 * sin(reloj * 0.42)
			if clima == "Lluvia" or clima == "Tormenta de arena":
				fuerza_viento += intensidad * 0.85
			var balanceo := sin(reloj * 2.0 + gx * 0.035) * 4.0 * fuerza_viento
			var verde := Color(0.36, 0.68, 0.27, 0.95)
			c.draw_line(Vector2(gx, gy), Vector2(gx - 4.0 + balanceo, gy - 12.0), verde, 2.0, true)
			c.draw_line(Vector2(gx + 1.0, gy), Vector2(gx + 5.0 + balanceo, gy - 9.0), Color(0.55, 0.78, 0.32, 0.95), 2.0, true)
	for r in rocas:
		pies("roca", r.get_center().x, r.end.y + 2, r.size.x / 60.0)
	for q in bolas:
		spr("bola", q.p, 0.9, reloj)
	for f in pinchos:
		var n := maxi(int(f.size.x / 40), 2)
		for i in n:
			pies("llama_%d" % ((int(reloj * 10) + i) % 4), f.position.x + (i + 0.5) * f.size.x / n, f.end.y + 4, 0.8)
	for l in lineas:  # puente de tablas
		var largo: float = l.a.distance_to(l.b)
		c.draw_set_transform((l.a + l.b) / 2 - Vector2(cam_x, 0), l.a.angle_to_point(l.b), Vector2(largo / 48.0 + 0.1, 1.0))
		c.draw_texture(T("tabla"), -T("tabla").get_size() / 2, Color(1, 1, 1, minf(l.t, 1.0)))
	for m in estrellas:
		spr("moneda_%d" % (int(reloj * 8 + m.x * 0.01) % 4), m)
	for it in items:
		mundo_t()
		c.draw_circle(it.p, 30, Color(1, 0.95, 0.75, 0.6))
		spr(it.tipo, it.p)


func pintar_enemigos() -> void:
	for en in enemigos:
		if en.has("vuela"):
			spr("lechuza_%d" % (int(reloj * 9) % 4), en.p, 0.7)
		elif en.has("rata"):
			spr("rata_aura", en.p + Vector2(0, 8), 1.0, 0.0, Color(1, 1, 1, 0.55 + 0.35 * sin(reloj * 6)))
			pies("rata_%d" % (int(reloj * 10) % 4), en.p.x, en.p.y + 26, 0.66)
		else:
			pies("perro_%d" % (int(reloj * 8 + en.fase) % 4), en.p.x, en.p.y + 26, 0.62)


func anim_gato() -> String:
	if invencible > 1.0:
		return "gato_hurt"
	if tiro > 0:
		return "gato_throw"
	if en_suelo <= 0:
		return "gato_jump" if vel.y < 0 else "gato_fall"
	if vel.x < 20:
		return "gato_idle"
	return "gato_run_%d" % (int(pos.x / 28) % 4)


func pintar_personaje() -> void:
	for t in disparos:
		spr(t.tipo, t.p, 1.0, t.v.angle())
	if invencible <= 0 or int(invencible * 10) % 2 == 0:
		var n := anim_gato()
		var centro := pos + Vector2(0, RADIO - T(n).get_size().y * 0.325)
		spr(n, centro, 0.65)
		# El vestuario responde al clima, sin cambiar la animación ni la colisión.
		if clima == "Nieve" and intensidad > 0.18:
			spr("ropa_sueter", centro, 0.65)
		if clima == "Tormenta de arena" and intensidad > 0.18:
			spr("trapo_arena", centro, 0.65)
		if luz_actual() < 0.30:
			spr("antorcha_espalda", centro, 0.65)
			spr("llama_%d" % (int(reloj * 11.0) % 4), centro + Vector2(-27.0, -39.0), 0.17)


func pintar_clima() -> void:
	var tam := get_viewport_rect().size
	var pts := PackedVector2Array()  # cada efecto se dibuja con una sola llamada
	pant_t()
	if clima == "Lluvia":
		for i in int(150 * intensidad):
			var g := Vector2(fposmod(i * 137.5 - reloj * 150 - cam_x, tam.x), fposmod(i * 91.7 + reloj * 900, tam.y))
			pts.append(g)
			pts.append(g + Vector2(-4, 22))
		if not pts.is_empty():
			c.draw_multiline(pts, Color(0.6, 0.75, 1, 0.65), 3)
	elif clima == "Nieve":
		for i in int(120 * intensidad):
			var g := Vector2(fposmod(i * 137.5 + sin(reloj + i) * 30 - cam_x, tam.x), fposmod(i * 91.7 + reloj * 80, tam.y))
			pts.append(g)
			pts.append(g + Vector2(6, 0))
		if not pts.is_empty():
			c.draw_multiline(pts, Color.WHITE, 6)
	elif clima == "Tormenta de arena":
		c.draw_rect(Rect2(Vector2.ZERO, tam), Color(0.8, 0.6, 0.25, 0.25 * intensidad))
		for i in int(220 * intensidad):
			var g := Vector2(fposmod(i * 137.5 - reloj * (600 + i % 5 * 90), tam.x), fposmod(i * 53.3 + sin(reloj * 2 + i) * 20, tam.y))
			pts.append(g)
			pts.append(g + Vector2(14 + i % 4 * 6, 0))
		if not pts.is_empty():
			c.draw_multiline(pts, Color(0.75, 0.55, 0.25, 0.7), 4)


func dibujar_resplandor(origen: Vector2, radio: float, color: Color, alpha: float) -> void:
	# Gradiente radial suave con filtrado lineal en la capa de iluminación.
	var textura_luz: Texture2D = T("luz_radial")
	var caja: Rect2 = Rect2(origen - Vector2(radio, radio), Vector2(radio * 2.0, radio * 2.0))
	c.draw_texture_rect(textura_luz, caja, false, Color(color.r, color.g, color.b, alpha))


func dibujar_reflejo_suelo(origen: Vector2, radio: float, color: Color, alpha: float) -> void:
	# Rebote cálido sobre el piso: elipse ancha y difusa bajo la fuente.
	var puntos := PackedVector2Array()
	for i in range(20):
		var angulo: float = TAU * float(i) / 20.0
		puntos.append(origen + Vector2(cos(angulo) * radio, sin(angulo) * radio * 0.20))
	c.draw_colored_polygon(puntos, Color(color.r, color.g, color.b, alpha))


func dibujar_haz_luz(origen: Vector2, destino: Vector2, ancho: float, color: Color, alpha: float) -> void:
	var puntos := PackedVector2Array([
		origen + Vector2(-4, 0),
		origen + Vector2(4, 0),
		destino + Vector2(ancho, 0),
		destino + Vector2(-ancho, 0)
	])
	var colores := PackedColorArray([
		Color(color.r, color.g, color.b, alpha),
		Color(color.r, color.g, color.b, alpha),
		Color(color.r, color.g, color.b, 0.0),
		Color(color.r, color.g, color.b, 0.0)
	])
	c.draw_polygon(puntos, colores)


func pintar_luz() -> void:
	var tam := get_viewport_rect().size
	var luz: float = luz_actual()
	var noche: float = 1.0 - luz
	var crepusculo: float = clampf(1.0 - absf(luz - 0.5) * 2.0, 0.0, 1.0)
	var peso_clima: float = intensidad
	pant_t()

	# Luz ambiental global: azul profundo de noche y cálida al amanecer.
	var alfa_noche: float = noche * 0.43
	c.draw_rect(Rect2(Vector2.ZERO, tam), Color(0.018, 0.030, 0.105, alfa_noche))
	if crepusculo > 0.01:
		c.draw_rect(Rect2(Vector2.ZERO, tam), Color(0.98, 0.43, 0.20, 0.075 * crepusculo))
	if clima == "Nublado":
		c.draw_rect(Rect2(Vector2.ZERO, tam), Color(0.20, 0.26, 0.34, 0.12 * peso_clima))
	elif clima == "Lluvia":
		c.draw_rect(Rect2(Vector2.ZERO, tam), Color(0.10, 0.18, 0.32, 0.19 * peso_clima))
	elif clima == "Nieve":
		c.draw_rect(Rect2(Vector2.ZERO, tam), Color(0.48, 0.63, 0.82, 0.10 * peso_clima))
	elif clima == "Tormenta de arena":
		c.draw_rect(Rect2(Vector2.ZERO, tam), Color(0.54, 0.35, 0.16, 0.17 * peso_clima))

	# Fuentes del mundo: halos y haces siguen la cámara en coordenadas de mundo.
	mundo_t()
	for arbol: Dictionary in arboles:
		var fase_arbol: float = float(arbol.get("fase", 0.0))
		var x_arbol: float = float(arbol.get("x", 0.0))
		var y_arbol: float = float(arbol.get("y", 560.0))
		var escala_arbol: float = float(arbol.get("esc", 0.68))
		var luz_hojas: float = luz * (1.0 - intensidad * 0.72)
		for j in range(4):
			var fase_mota: float = reloj * 0.28 + fase_arbol + float(j) * 1.73
			var punto_mota: Vector2 = Vector2(x_arbol + sin(fase_mota) * 48.0 * escala_arbol, y_arbol - 3.0 + float(j % 2) * 4.0)
			dibujar_resplandor(punto_mota, 24.0 * escala_arbol, Color(1.0, 0.83, 0.48), 0.045 * luz_hojas)

	for f in pinchos:
		var fuente_fuego: Vector2 = Vector2(f.get_center().x, f.position.y + 12.0)
		var parpadeo_fuego: float = 0.88 + 0.08 * sin(reloj * 8.0 + fuente_fuego.x * 0.017) + 0.04 * sin(reloj * 13.0 + fuente_fuego.x * 0.031)
		var alpha_fuego: float = (0.07 + noche * 0.34) * parpadeo_fuego
		dibujar_haz_luz(fuente_fuego, fuente_fuego + Vector2(7.0, 150.0), maxf(f.size.x * 0.78, 58.0), Color(1.0, 0.55, 0.16), alpha_fuego * 0.38)
		dibujar_reflejo_suelo(Vector2(fuente_fuego.x, f.end.y + 4.0), maxf(f.size.x * 1.15, 70.0), Color(1.0, 0.42, 0.10), alpha_fuego * 0.24)
		dibujar_resplandor(fuente_fuego, 205.0, Color(1.0, 0.43, 0.10), alpha_fuego)
		dibujar_resplandor(fuente_fuego, 82.0, Color(1.0, 0.74, 0.30), alpha_fuego * 0.9)

	for d in deco:
		if d.get("t", "") == "farol":
			var escala_farol: float = float(d.get("esc", 1.0))
			var fuente_farol: Vector2 = Vector2(float(d.get("x", 0.0)) + 12.0, float(d.get("y", 560.0)) - 104.0 * escala_farol)
			var parpadeo_farol: float = 0.94 + 0.035 * sin(reloj * 5.7 + fuente_farol.x * 0.023) + 0.025 * sin(reloj * 9.1 + fuente_farol.x * 0.011)
			var alpha_farol: float = (0.055 + noche * 0.48) * parpadeo_farol
			dibujar_haz_luz(fuente_farol, fuente_farol + Vector2(8.0, 188.0 * escala_farol), 76.0 * escala_farol, Color(1.0, 0.76, 0.34), alpha_farol * 0.42)
			dibujar_reflejo_suelo(Vector2(fuente_farol.x, float(d.get("y", 560.0)) + 2.0), 78.0 * escala_farol, Color(1.0, 0.67, 0.25), alpha_farol * 0.20)
			dibujar_resplandor(fuente_farol, 190.0 * escala_farol, Color(1.0, 0.62, 0.20), alpha_farol)
			dibujar_resplandor(fuente_farol, 72.0 * escala_farol, Color(1.0, 0.86, 0.49), alpha_farol * 0.92)

	# La antorcha del gato ilumina su entorno durante la noche.
	if luz < 0.30:
		var nombre_gato: String = anim_gato()
		var centro_gato: Vector2 = pos + Vector2(0.0, RADIO - T(nombre_gato).get_size().y * 0.325)
		var antorcha: Vector2 = centro_gato + Vector2(-27.0, -39.0)
		var parpadeo_antorcha: float = 0.92 + 0.08 * sin(reloj * 10.0)
		dibujar_haz_luz(antorcha, antorcha + Vector2(0.0, 116.0), 52.0, Color(1.0, 0.63, 0.23), 0.22 * parpadeo_antorcha)
		dibujar_resplandor(antorcha, 175.0, Color(1.0, 0.48, 0.13), 0.36 * parpadeo_antorcha)
		dibujar_resplandor(antorcha, 64.0, Color(1.0, 0.82, 0.39), 0.48 * parpadeo_antorcha)

	# Luciérnagas: halo verde suave alrededor de cada punto brillante.
	pant_t()
	for f in luciernagas:
		var p: Vector2 = f.p
		if p.x < -25.0 or p.x > tam.x + 25.0:
			continue
		var brillo_luci: float = 0.55 + 0.45 * sin(reloj * 4.0 + float(f.fase))
		var alpha_luci: float = brillo_luci * clampf(float(f.vida) / 2.0, 0.0, 1.0)
		dibujar_resplandor(p, 24.0, Color(0.44, 1.0, 0.42), 0.16 * alpha_luci)
		c.draw_circle(p, 2.2, Color(0.91, 1.0, 0.66, 0.96 * alpha_luci))

	# El relámpago ilumina todo el ambiente durante un instante.
	if relampago > 0.01:
		c.draw_rect(Rect2(Vector2.ZERO, tam), Color(0.69, 0.82, 1.0, 0.46 * relampago))
		if rayo_puntos.size() > 1:
			c.draw_polyline(rayo_puntos, Color(0.55, 0.78, 1.0, 0.92 * relampago), 8.0, true)
			c.draw_polyline(rayo_puntos, Color(0.97, 0.99, 1.0, 0.99 * relampago), 3.0, true)
		for rama in rayo_ramales:
			if rama.size() > 1:
				c.draw_polyline(rama, Color(0.96, 0.99, 1.0, 0.91 * relampago), 2.0, true)


func pintar_primer_plano() -> void:  # helechos y hojas cercanas con movimiento de viento
	var tam := get_viewport_rect().size
	pant_t()
	var fuerza_viento := 1.0 + 0.35 * sin(reloj * 0.38)
	if clima == "Lluvia" or clima == "Tormenta de arena":
		fuerza_viento += intensidad * 0.75
	for i in 12:
		var t := T("hoja_%d" % (i % 3))
		var x := fposmod(i * 275.0 - cam_x * 1.42, tam.x + 420) - 210
		var y := tam.y - t.get_size().y * 0.72 + sin(reloj * 1.25 + i * 0.9) * (4.0 + fuerza_viento)
		var rotacion := sin(reloj * 1.05 + i * 1.35) * 0.065 * fuerza_viento
		var tinte := Color(0.16, 0.36, 0.24, 0.96) if i % 2 == 0 else Color(0.20, 0.44, 0.27, 0.92)
		c.draw_set_transform(Vector2(x, y), rotacion, Vector2.ONE)
		c.draw_texture(t, Vector2.ZERO, tinte)
	pant_t()


func texto(t: String, p: Vector2, talla: int) -> void:
	c.draw_string_outline(ThemeDB.fallback_font, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, talla, 6, Color("1a1a2e"))
	c.draw_string(ThemeDB.fallback_font, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, talla, Color.WHITE)


func centrado(t: String, zona: Rect2, talla: int, color := Color.WHITE, borde := true) -> void:
	var y := zona.get_center().y + talla * 0.35
	if borde:
		c.draw_string_outline(ThemeDB.fallback_font, Vector2(zona.position.x, y), t, HORIZONTAL_ALIGNMENT_CENTER, zona.size.x, talla, 6, Color("1a1a2e"))
	c.draw_string(ThemeDB.fallback_font, Vector2(zona.position.x, y), t, HORIZONTAL_ALIGNMENT_CENTER, zona.size.x, talla, color)


func pintar_ui() -> void:
	var tam := get_viewport_rect().size
	pant_t()
	for i in 3:  # 3 corazones: cada golpe quita uno
		c.draw_texture(T("corazon_1" if i < vidas else "corazon_0"), Vector2(30 + i * 52, 18))
	texto("%d m   Record: %d m" % [distancia, maxi(record, distancia)], Vector2(30, 92), 28)
	c.draw_rect(Rect2(30, 104, 300, 14), Color(0, 0, 0, 0.4))
	c.draw_rect(Rect2(30, 104, 300 * tinta / TINTA_MAX, 14), Color("ff4fa3"))
	c.draw_texture(T("moneda_0"), Vector2(tam.x - 300, 32))
	texto("x %03d" % monedas_nivel, Vector2(tam.x - 258, 66), 36)
	var y := 120.0
	for tipo in ["piedra", "flecha"]:
		if municion[tipo] > 0:
			c.draw_texture(T(tipo), Vector2(tam.x - 300, y))
			texto("x %d" % municion[tipo], Vector2(tam.x - 240, y + 30), 30)
			y += 50
	if not fin:
		var bp := boton_pausa()
		c.draw_rect(bp, Color("243049"))
		c.draw_rect(bp, Color("8fa6d8"), false, 4)
		for x in [26, 54]:
			c.draw_rect(Rect2(bp.position + Vector2(x, 22), Vector2(12, 46)), Color.WHITE)
	if fin:
		centrado("Fin del juego - toca para reiniciar", Rect2(0, tam.y / 2 - 50, tam.x, 100), 46)
	if menu != "":
		c.draw_rect(Rect2(Vector2.ZERO, tam), Color(0, 0, 0, 0.6))
		var opciones: Array = OPCIONES if menu == "pausa" else ["Si", "No"]
		centrado("PAUSA" if menu == "pausa" else "Confirmar: %s?" % accion, Rect2(0, tam.y / 2 - 230, tam.x, 80), 52)
		for i in opciones.size():
			c.draw_rect(boton(i), Color.WHITE)
			centrado(opciones[i], boton(i), 40, Color("202040"), false)
		if aviso != "":
			centrado(aviso, Rect2(0, tam.y / 2 + 240, tam.x, 60), 30)
