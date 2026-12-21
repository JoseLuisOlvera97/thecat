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
	for lista in [lineas, suelos, pinchos, enemigos, estrellas, rocas, bolas, items, disparos]:
		lista.clear()
	suelos.append(Rect2(0, 560, 1100, 600))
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


func cambiar_clima() -> void:
	var anterior := clima
	while clima == anterior:
		clima = CLIMAS.pick_random()
	intensidad = 0.0
	tiempo_clima = randf_range(40, 70)  # segundos que dura cada clima


func dificultad() -> float:  # de 0 (inicio) a 1 (maximo)
	return clampf((pos.x - 300) / DISTANCIA_MAX, 0, 1)


func generar() -> void:
	var d := dificultad()
	var hueco := randf_range(lerpf(140, 220, d), lerpf(210, 360, d))
	for i in 3:  # estrellas sobre el hueco
		estrellas.append(Vector2(fin_mundo + hueco * (i + 1) / 4.0, altura - 110))
	var x := fin_mundo + hueco
	var ancho := randf_range(450, 850)
	altura = clampf(altura + randf_range(-70, 70), 460, 620)
	suelos.append(Rect2(x, altura, ancho, 600))
	if randf() < lerpf(0.1, 0.8, d):
		pinchos.append(Rect2(x + ancho * 0.5, altura - 30, randf_range(50, lerpf(70, 140, d)), 30))
	if randf() < lerpf(0.2, 0.85, d):
		var p := Vector2(x + ancho * 0.75, altura - 26)
		enemigos.append({"min": x + 30, "p": p, "base": p.y, "fase": randf() * TAU})
	if d > 0.15 and randf() < lerpf(0.2, 0.65, d):
		rocas.append(Rect2(x + ancho * 0.25, altura - 55, 55, 55))
	if d > 0.3 and randf() < lerpf(0.2, 0.65, d):
		var b := Vector2(x - hueco * 0.5, altura - 220)
		bolas.append({"p": b, "base": b.y, "fase": randf() * TAU})
	if d > 0.6 and randf() < 0.5:  # segundo enemigo en niveles altos
		var p2 := Vector2(x + ancho * 0.4, altura - 26)
		enemigos.append({"min": x + 30, "p": p2, "base": p2.y, "fase": randf() * TAU})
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
			en.p.x = maxf(en.p.x - 40 * delta, en.get("min", 0.0))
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

	# Borra lo que quedo atras
	items = items.filter(func(it): return it.p.x > cam_x - 100)
	disparos = disparos.filter(func(t): return t.p.x > cam_x - 100 and t.p.x < cam_x + 2000 and t.p.y > -300 and t.p.y < 1200)
	rocas = rocas.filter(func(r): return r.end.x > cam_x - 100)
	bolas = bolas.filter(func(b): return b.p.x > cam_x - 100)
	suelos = suelos.filter(func(s): return s.end.x > cam_x - 100)
	pinchos = pinchos.filter(func(p): return p.end.x > cam_x - 100)
	enemigos = enemigos.filter(func(en): return en.p.x > cam_x - 100)
	estrellas = estrellas.filter(func(s): return s.x > cam_x - 100)


func chocar(a: Vector2, b: Vector2) -> void:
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
	queue_redraw()
	if menu != "":
		return
	reloj += delta
	hora = fposmod(hora + delta / DURACION_DIA, 1.0)
	# El clima aparece y se va poco a poco (10 segundos)
	tiempo_clima -= delta
	intensidad = move_toward(intensidad, 1.0 if tiempo_clima > 0 else 0.0, delta / 10.0)
	if tiempo_clima <= 0 and intensidad == 0:
		cambiar_clima()


func _draw() -> void:
	var tam := get_viewport_rect().size
	var luz := clampf(0.5 - cos(hora * TAU) * 0.9, 0, 1)
	dibujar_cielo(tam, luz)
	capa(tam, 0.08, 430, 180, 420, Color("7d8fc0").lerp(Color("2a3060"), 1 - luz))
	capa(tam, 0.2, 520, 120, 300, Color("5f8a8b").lerp(Color("1d3448"), 1 - luz))
	capa(tam, 0.45, 640, 190, 90, Color("2f5d50").lerp(Color("10242c"), 1 - luz))
	draw_set_transform(Vector2(-cam_x, 0))
	for r in suelos:
		var o: Vector2 = r.position
		draw_colored_polygon(PackedVector2Array([o, o + Vector2(18, -16), Vector2(r.end.x + 18, o.y - 16), Vector2(r.end.x, o.y)]), Color("8cc456"))
		draw_rect(r, Color("6e4a35"))
		draw_rect(Rect2(o, Vector2(r.size.x, 16)), Color("4f8f3a"))
		for i in int(r.size.x / 46):
			for j in 4:
				ovalo(o + Vector2(24 + i * 46 + (j % 2) * 20, 46 + j * 42), 15, 9, Color("8a6248").darkened(j * 0.15))
	for f in pinchos:
		var n := maxi(int(f.size.x / 24), 2)
		for i in n:
			var base := Vector2(f.position.x + (i + 0.5) * f.size.x / n, f.end.y)
			var h := 42 + sin(reloj * 11 + i * 2.3) * 10
			for k in [[1.0, Color("e8431f")], [0.7, Color("ff9a1f")], [0.4, Color("fff08a")]]:
				var e: float = k[0]
				draw_colored_polygon(PackedVector2Array([base + Vector2(-15 * e, 0), base + Vector2(sin(reloj * 9 + i) * 7, -h * e), base + Vector2(15 * e, 0), base + Vector2(0, 5)]), k[1])
	for r in rocas:
		draw_rect(Rect2(r.position + Vector2(8, -8), r.size), Color("55555f"))
		draw_rect(r, Color("85858f"))
		draw_rect(r, Color("45454d"), false, 4)
	for q in bolas:
		for i in 8:
			draw_line(q.p, q.p + Vector2.from_angle(i * TAU / 8 + reloj) * 30, Color("303040"), 6)
		draw_circle(q.p, 20, Color("c0392b"))
		draw_circle(q.p + Vector2(-6, -6), 6, Color("ff8a7a"))
	for l in lineas:  # puente de madera
		var al := minf(l.t, 1.0)
		var lado: Vector2 = l.a.direction_to(l.b).orthogonal() * 9
		draw_line(l.a, l.b, Color(0.3, 0.17, 0.08, al), 18)
		draw_line(l.a - lado * 0.3, l.b - lado * 0.3, Color(0.69, 0.46, 0.24, al), 10)
		draw_line(l.b - lado, l.b + lado, Color(0.22, 0.12, 0.05, al), 3)
		draw_circle(l.a.lerp(l.b, 0.5), 2, Color(0.95, 0.8, 0.5, al))
	for m in estrellas:
		var ancho := 3 + absf(sin(reloj * 4 + m.x)) * 11
		ovalo(m, ancho, 14, Color("ffd23f"))
		ovalo(m, ancho * 0.5, 8, Color("c8901a"))
	for it in items:
		draw_circle(it.p, 28, Color(1, 0.95, 0.75, 0.85))
		icono(it.p, it.tipo, Vector2.RIGHT)
	for t in disparos:
		icono(t.p, t.tipo, t.v.normalized())
	for en in enemigos:
		if en.has("vuela"):
			lechuza(en.p)
		else:
			perro(en.p, en.fase)
	if invencible <= 0 or int(invencible * 10) % 2 == 0:
		gato()
	draw_set_transform(Vector2.ZERO)
	dibujar_clima(tam)
	draw_rect(Rect2(Vector2.ZERO, tam), Color(0.02, 0.02, 0.15, (1 - luz) * 0.4))
	draw_set_transform(Vector2(-cam_x, 0))
	for f in pinchos:
		for k in 3:
			draw_circle(Vector2(f.get_center().x, f.position.y), f.size.x * 0.4 + k * 25, Color(1, 0.55, 0.15, 0.07 + (1 - luz) * 0.04))
	draw_set_transform(Vector2.ZERO)
	for i in 25:  # luciernagas / motas de luz
		var m := Vector2(fposmod(i * 211.0 - cam_x * 0.6, tam.x), fposmod(i * 97.0 + sin(reloj + i) * 25, tam.y))
		draw_circle(m, 7, Color(1, 0.9, 0.5, 0.12))
		draw_circle(m, 2, Color(1, 0.95, 0.7, 0.6))
	for i in 12:  # hojas desenfocadas en primer plano
		var h := Vector2(fposmod(i * 260.0 - cam_x * 1.4, tam.x + 200) - 100, tam.y + 15)
		for k in 3:
			ovalo(h + Vector2(k * 26 - 26, 0), 16 + k * 3, 50 + (i + k) % 3 * 18, Color(0.04, 0.16, 0.12, 0.45))
	# Interfaz (fija en pantalla)
	draw_rect(Rect2(20, 12, 820, 120), Color(1, 1, 1, 0.65))
	texto("%d m   Record: %d m   Vidas: %d" % [distancia, maxi(record, distancia), vidas], Vector2(30, 50), 34)
	var extra := "Monedas: %d" % monedas_nivel
	if municion.piedra > 0:
		extra += "   Piedras: %d" % municion.piedra
	if municion.flecha > 0:
		extra += "   Flechas: %d" % municion.flecha
	texto(extra, Vector2(350, 88), 24)
	texto("%s - %s" % [clima, "Dia" if luz > 0.5 else "Noche"], Vector2(30, 122), 26)
	draw_rect(Rect2(30, 70, 300, 18), Color(0, 0, 0, 0.3))
	draw_rect(Rect2(30, 70, 300 * tinta / TINTA_MAX, 18), Color("ff4fa3"))
	if fin:
		draw_rect(Rect2(tam.x / 2 - 390, tam.y / 2 - 55, 860, 80), Color(1, 1, 1, 0.8))
		texto("Fin del juego - toca para reiniciar", Vector2(tam.x / 2 - 370, tam.y / 2), 46)
	if not fin:
		var bp := boton_pausa()
		draw_rect(bp, Color(1, 1, 1, 0.75))
		for x in [24, 52]:
			draw_rect(Rect2(bp.position + Vector2(x, 20), Vector2(14, 50)), Color("202040"))
	if menu != "":
		draw_rect(Rect2(Vector2.ZERO, tam), Color(0, 0, 0, 0.6))
		var opciones: Array = OPCIONES if menu == "pausa" else ["Si", "No"]
		var titulo := "PAUSA" if menu == "pausa" else "Confirmar: %s?" % accion
		centrado(titulo, Rect2(0, tam.y / 2 - 230, tam.x, 80), 52, Color.WHITE)
		for i in opciones.size():
			draw_rect(boton(i), Color.WHITE)
			centrado(opciones[i], boton(i), 40, Color("202040"))
		if aviso != "":
			centrado(aviso, Rect2(0, tam.y / 2 + 240, tam.x, 60), 30, Color.WHITE)


func texto(t: String, donde: Vector2, talla: int) -> void:
	draw_string(ThemeDB.fallback_font, donde, t, HORIZONTAL_ALIGNMENT_LEFT, -1, talla, Color("202040"))


func centrado(t: String, zona: Rect2, talla: int, color: Color) -> void:
	var y := zona.get_center().y + talla * 0.35
	draw_string(ThemeDB.fallback_font, Vector2(zona.position.x, y), t, HORIZONTAL_ALIGNMENT_CENTER, zona.size.x, talla, color)


func dibujar_cielo(tam: Vector2, luz: float) -> void:
	var cielo := Color("101a40").lerp(Color("8fd3ff"), luz)
	cielo = cielo.lerp(Color("ff9a5c"), (1 - absf(luz - 0.5) * 2) * 0.6)  # amanecer y atardecer
	if clima == "Nublado" or clima == "Lluvia" or clima == "Nieve":
		cielo = cielo.lerp(Color("6b7480"), 0.5 * intensidad)
	elif clima == "Tormenta de arena":
		cielo = cielo.lerp(Color("c8a060"), 0.7 * intensidad)
	draw_rect(Rect2(Vector2.ZERO, tam), cielo)
	if luz < 0.4:
		for i in 60:
			draw_circle(Vector2(fposmod(i * 173.3, tam.x), fposmod(i * 67.7, tam.y * 0.6)), 2, Color(1, 1, 1, 1 - luz * 2.5))
	# El sol sale a las 0.25 y se pone a las 0.75; la luna hace lo contrario
	var de_dia := hora >= 0.25 and hora < 0.75
	var avance := fposmod(hora - 0.25, 0.5) * 2
	var astro := Vector2(tam.x * avance, tam.y * 0.55 - sin(avance * PI) * tam.y * 0.4)
	draw_circle(astro, 45, Color("ffe14d") if de_dia else Color("e8ecff"))
	var nubes: int = {"Soleado": 2, "Nublado": 12, "Lluvia": 10, "Nieve": 8, "Tormenta de arena": 0}[clima]
	var gris := Color(1, 1, 1, 0.85) if clima == "Soleado" else Color(0.72, 0.74, 0.78, 0.9)
	gris.a *= intensidad
	for i in nubes:
		var c := Vector2(fposmod(i * 317.0 + reloj * 20 - cam_x * 0.2, tam.x + 300) - 150, 80 + fposmod(i * 83.0, 180))
		for parte in [Vector3(0, 0, 45), Vector3(45, 10, 35), Vector3(-45, 12, 32)]:
			draw_circle(c + Vector2(parte.x, parte.y), parte.z, gris)


func dibujar_clima(tam: Vector2) -> void:
	if clima == "Lluvia":
		for i in int(150 * intensidad):
			var g := Vector2(fposmod(i * 137.5 - reloj * 150 - cam_x, tam.x), fposmod(i * 91.7 + reloj * 900, tam.y))
			draw_line(g, g + Vector2(-4, 22), Color(0.3, 0.45, 0.85, 0.7), 2)
	elif clima == "Nieve":
		for i in int(120 * intensidad):
			var x := fposmod(i * 137.5 + sin(reloj + i) * 30 - cam_x, tam.x)
			draw_circle(Vector2(x, fposmod(i * 91.7 + reloj * 80, tam.y)), 3 + i % 3, Color.WHITE)
	elif clima == "Tormenta de arena":
		draw_rect(Rect2(Vector2.ZERO, tam), Color(0.8, 0.6, 0.25, 0.25 * intensidad))
		for i in int(220 * intensidad):
			var a := Vector2(fposmod(i * 137.5 - reloj * (600 + i % 5 * 90), tam.x), fposmod(i * 53.3 + sin(reloj * 2 + i) * 20, tam.y))
			draw_line(a, a + Vector2(14 + i % 4 * 6, 0), Color(0.62, 0.45, 0.2, 0.7), 2)


func icono(c: Vector2, tipo: String, dir: Vector2) -> void:
	if tipo == "piedra":
		draw_circle(c, 13, Color("6e6e78"))
		draw_circle(c + Vector2(-4, -4), 4, Color("a0a0aa"))
	else:
		var punta := c + dir * 22
		draw_line(c - dir * 22, punta, Color("8b5a2b"), 5)
		draw_colored_polygon(PackedVector2Array([punta + dir * 10, punta + dir.orthogonal() * 8, punta - dir.orthogonal() * 8]), Color("404048"))


func ovalo(c: Vector2, rx: float, ry: float, color: Color) -> void:
	var pts := PackedVector2Array()
	for i in 16:
		pts.append(c + Vector2(cos(i * TAU / 16) * rx, sin(i * TAU / 16) * ry))
	draw_colored_polygon(pts, color)


func triangulo(a: Vector2, b: Vector2, c: Vector2, color: Color) -> void:
	draw_colored_polygon(PackedVector2Array([a, b, c]), color)


func capa(tam: Vector2, factor: float, base: float, alto: float, paso: float, color: Color) -> void:
	var desfase := fposmod(cam_x * factor, paso)
	var primero := int(cam_x * factor / paso)
	for i in int(tam.x / paso) + 3:
		var x := (i - 1) * paso - desfase
		var h := alto * (0.6 + 0.4 * absf(sin((primero + i) * 2.7)))
		triangulo(Vector2(x - paso * 0.3, base), Vector2(x + paso * 0.5, base - h), Vector2(x + paso * 1.3, base), color)
	draw_rect(Rect2(0, base - 1, tam.x, tam.y - base + 1), color)


func gato() -> void:
	var naranja := Color("f29b38")
	var oscuro := Color("7a3f16")
	var corre := en_suelo > 0 and vel.x > 20
	var paso := sin(pos.x * 0.09) if corre else 0.0
	draw_set_transform(pos - Vector2(cam_x, 0), 0.0 if en_suelo > 0 else clampf(vel.y / 1800.0, -0.3, 0.3))
	draw_polyline(PackedVector2Array([Vector2(-20, 4), Vector2(-36, -4), Vector2(-38, -22 + sin(reloj * 5) * 7)]), naranja, 8)
	for i in 4:
		var x: float = [-16, -7, 9, 18][i]
		var pie := Vector2(x + paso * (9 if i % 2 == 0 else -9), 27)
		if en_suelo <= 0:  # salto estira las patas, caida las baja
			pie = Vector2(x * 1.6, 18) if vel.y < 0 else Vector2(x, 29)
		if i == 3 and tiro > 0:
			pie = Vector2(40, 0)
		draw_line(Vector2(x, 8), pie, oscuro if i % 2 == 0 else naranja, 8)
	ovalo(Vector2(-2, 6), 25, 15, naranja)
	ovalo(Vector2(0, 11), 17, 8, Color("ffe0b0"))
	var c := Vector2(17, -10 + absf(paso) * 3)
	for lado in [-1, 1]:
		triangulo(c + Vector2(lado * 15, -3), c + Vector2(lado * 12, -24), c + Vector2(lado * 2, -13), naranja)
	draw_circle(c, 16, naranja)
	for x in [-4, 8]:
		if invencible > 1.0:
			draw_line(c + Vector2(x - 3, -6), c + Vector2(x + 3, 0), oscuro, 2)
			draw_line(c + Vector2(x + 3, -6), c + Vector2(x - 3, 0), oscuro, 2)
		else:
			ovalo(c + Vector2(x, -3), 3.5, 0.8 if fmod(reloj, 3.0) < 0.12 else 5.0, Color("20301a"))
	draw_circle(c + Vector2(3, 5), 2.5, Color("d9607a"))
	for y in [4, 9]:
		draw_line(c + Vector2(8, 5), c + Vector2(24, y), Color.WHITE, 1)
	draw_set_transform(Vector2(-cam_x, 0))


func perro(p: Vector2, fase: float) -> void:
	var cafe := Color("a9713f")
	var oscuro := Color("5a3820")
	var paso := sin(reloj * 9 + fase)
	draw_set_transform(p - Vector2(cam_x, 0), 0, Vector2(-1, 1))  # mira a la izquierda
	draw_line(Vector2(-20, 0), Vector2(-34, -16 + paso * 7), cafe, 7)
	for i in 4:
		var x: float = [-15, -6, 8, 16][i]
		draw_line(Vector2(x, 6), Vector2(x + paso * (7 if i % 2 == 0 else -7), 26), oscuro, 8)
	ovalo(Vector2(-2, 4), 24, 14, cafe)
	draw_circle(Vector2(18, -10), 15, cafe)
	ovalo(Vector2(30, -5), 11, 7, Color("d8ab78"))
	draw_circle(Vector2(39, -8), 4, Color.BLACK)
	draw_circle(Vector2(22, -15), 3, Color.BLACK)
	ovalo(Vector2(10, -10), 7, 14, oscuro)
	draw_line(Vector2(9, 0), Vector2(22, 3), Color("c0392b"), 5)
	draw_set_transform(Vector2(-cam_x, 0))


func lechuza(p: Vector2) -> void:
	var pluma := Color("8b6f52")
	var ala := sin(reloj * 10) * 22
	for l in [-1, 1]:
		triangulo(p + Vector2(l * 14, -10), p + Vector2(l * 58, -6 - ala), p + Vector2(l * 14, 16), Color("5e4835"))
		triangulo(p + Vector2(l * 20, -12), p + Vector2(l * 19, -36), p + Vector2(l * 4, -24), pluma)
	ovalo(p, 23, 28, pluma)
	ovalo(p + Vector2(0, 9), 15, 16, Color("e6d3b3"))
	for l in [-1, 1]:
		draw_circle(p + Vector2(l * 10, -10), 10, Color("fff3d0"))
		draw_circle(p + Vector2(l * 10, -10), 7, Color("ffb000"))
		draw_circle(p + Vector2(l * 10, -10), 3.5, Color.BLACK)
	triangulo(p + Vector2(-5, -3), p + Vector2(5, -3), p + Vector2(0, 8), Color("e08a1e"))
