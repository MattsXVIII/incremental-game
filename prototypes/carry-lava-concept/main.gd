# PROTOTYPE - NOT FOR PRODUCTION
# Question: se il giocatore fa tutto con le mani (porta il secchiello, scende nel vulcano per
#   lava piu' ricca, consegna, compra strumenti) con 90 giorni di scadenza, sente la crescita
#   da zero ed e' attivo e coinvolto senza ansia?
# Date: 2026-11-30
extends Node2D

# --- Valori da bilanciare (tutto hardcoded, e' un prototipo) ---
const TOTAL_LAVA := 6000.0
const DAYS := 90
const DAY_SECONDS := 10.0      # 90 giorni * 10 s = 15 minuti reali
const RIM_Y := 200.0           # bordo del cratere
const SHAFT_L := 760.0         # pozzo: dove si scende
const SHAFT_R := 1180.0
const DROP_X := 140.0          # carro di consegna e negozio
const WALK_SPEED := 170.0
const CLIMB_SPEED := 90.0
const BASE_CAPACITY := 10.0
const CAP_STEP := 10.0
const ROPE_BASE := 70.0
const ROPE_STEP := 120.0
const COST_GROWTH := 1.6
const LAYER_DEPTHS := [60.0, 180.0, 300.0, 420.0]
const LAYER_VALUE := [1.0, 2.0, 4.0, 8.0]

var upgrades := [
	{"name": "Secchio grande", "cost": 25.0, "max": 8},
	{"name": "Corda lunga", "cost": 60.0, "max": 3},
	{"name": "Guanti isolanti", "cost": 40.0, "max": 5},
	{"name": "Stivali", "cost": 50.0, "max": 5},
	{"name": "Carrucola (macchina)", "cost": 300.0, "max": 3},
]
var lvl: Array[int] = [0, 0, 0, 0, 0]

var px := 400.0
var depth := 0.0
var bucket := 0.0
var bucket_value := 0.0
var coins := 0.0
var lava_left := TOTAL_LAVA
var elapsed := 0.0
var finished := false
var won := false
var trips := 0
var message := ""
var message_t := 0.0


func capacity() -> float:
	return BASE_CAPACITY + CAP_STEP * lvl[0]


func max_depth() -> float:
	return ROPE_BASE + ROPE_STEP * lvl[1]


func fill_mult() -> float:
	return 1.0 + 0.3 * lvl[2]


func walk_speed() -> float:
	return WALK_SPEED * (1.0 + 0.25 * lvl[3])


func climb_speed() -> float:
	return CLIMB_SPEED * (1.0 + 0.25 * lvl[3]) * (1.0 + 0.6 * lvl[4])


func _cost(i: int) -> float:
	var base: float = upgrades[i]["cost"]
	return base * pow(COST_GROWTH, lvl[i])


func _say(text: String) -> void:
	message = text
	message_t = 3.0


func _at_cart() -> bool:
	return depth <= 0.0 and px <= DROP_X + 50.0


func _buy(i: int) -> void:
	if finished:
		return
	if not _at_cart():
		_say("Torna al carro per comprare")
		return
	var mx: int = upgrades[i]["max"]
	if lvl[i] >= mx:
		_say("%s: gia' al massimo" % upgrades[i]["name"])
		return
	var c: float = _cost(i)
	if coins < c:
		_say("Servono %d monete" % int(c))
		return
	coins -= c
	lvl[i] += 1
	_say("Comprato: %s" % upgrades[i]["name"])


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var k: Key = event.keycode
		if k == KEY_R and finished:
			get_tree().reload_current_scene()
		elif k >= KEY_1 and k <= KEY_5:
			_buy(k - KEY_1)


func _finish(w: bool) -> void:
	finished = true
	won = w
	print("Fine run: vittoria=%s giorno=%d lava_rimasta=%d consegne=%d" % [str(w), int(elapsed / DAY_SECONDS) + 1, int(lava_left), trips])


func _process(delta: float) -> void:
	if finished:
		return
	elapsed += delta
	message_t = maxf(0.0, message_t - delta)
	var load_f: float = 1.0 - 0.5 * bucket / capacity()
	var go_left: bool = Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A)
	var go_right: bool = Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D)
	var go_up: bool = Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_W)
	var go_down: bool = Input.is_key_pressed(KEY_DOWN) or Input.is_key_pressed(KEY_S)
	if depth <= 0.0:
		if go_left:
			px -= walk_speed() * load_f * delta
		if go_right:
			px += walk_speed() * load_f * delta
		px = clampf(px, 60.0, SHAFT_R - 20.0)
	var in_shaft: bool = px >= SHAFT_L + 10.0 and px <= SHAFT_R - 20.0
	if go_down and in_shaft:
		depth = minf(depth + climb_speed() * load_f * delta, max_depth())
	if go_up and depth > 0.0:
		depth = maxf(depth - climb_speed() * load_f * delta, 0.0)
	# immergere il secchiello (tieni premuto SPAZIO a un livello di lava)
	if Input.is_key_pressed(KEY_SPACE) and bucket < capacity():
		for k in LAYER_DEPTHS.size():
			var d: float = LAYER_DEPTHS[k]
			if absf(depth - d) <= 14.0:
				var rate: float = 4.0 * (k + 1) * fill_mult()
				var got: float = minf(rate * delta, capacity() - bucket)
				bucket += got
				bucket_value += got * float(LAYER_VALUE[k])
	# consegna automatica al carro
	if _at_cart() and bucket > 0.0:
		var lava_got: float = minf(bucket, lava_left)
		lava_left -= lava_got
		coins += bucket_value
		trips += 1
		_say("Consegnato: %d lava (+%d monete)" % [int(bucket), int(bucket_value)])
		bucket = 0.0
		bucket_value = 0.0
	if lava_left <= 0.0:
		_finish(true)
	elif elapsed >= DAYS * DAY_SECONDS:
		_finish(false)
	queue_redraw()


func _txt(text: String, pos: Vector2, size: int, col: Color) -> void:
	draw_string(ThemeDB.fallback_font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)


func _draw() -> void:
	var size := get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.12, 0.1, 0.14))
	# roccia del vulcano e pozzo
	draw_rect(Rect2(0, RIM_Y, SHAFT_L, size.y - RIM_Y), Color(0.25, 0.18, 0.14))
	draw_rect(Rect2(SHAFT_R, RIM_Y, size.x - SHAFT_R, size.y - RIM_Y), Color(0.25, 0.18, 0.14))
	draw_rect(Rect2(SHAFT_L, RIM_Y, SHAFT_R - SHAFT_L, size.y - RIM_Y), Color(0.08, 0.06, 0.07))
	draw_rect(Rect2(0, RIM_Y - 4, SHAFT_L, 4), Color(0.5, 0.4, 0.3))
	draw_rect(Rect2(SHAFT_L, RIM_Y - 4, SHAFT_R - SHAFT_L, 4), Color(0.4, 0.3, 0.2))
	# strati di lava
	for k in LAYER_DEPTHS.size():
		var d: float = LAYER_DEPTHS[k]
		var reach: bool = d <= max_depth()
		var col := Color(1.0, 0.3 + 0.12 * k, 0.1)
		if not reach:
			col = col * 0.45
			col.a = 1.0
		draw_rect(Rect2(SHAFT_L, RIM_Y + d - 10.0, SHAFT_R - SHAFT_L, 20.0), col)
		_txt("Strato %d (valore x%d)" % [k + 1, int(LAYER_VALUE[k])], Vector2(SHAFT_L + 8, RIM_Y + d + 5), 14, Color.WHITE)
	# carro di consegna
	draw_rect(Rect2(DROP_X - 40, RIM_Y - 40, 80, 36), Color(0.45, 0.3, 0.15))
	_txt("Carro", Vector2(DROP_X - 22, RIM_Y - 16), 16, Color.WHITE)
	# corda e giocatore
	var feet := Vector2(px, RIM_Y + depth)
	draw_line(Vector2(px, RIM_Y), feet - Vector2(0, 36), Color(0.7, 0.55, 0.3), 2.0)
	draw_rect(Rect2(feet.x - 10, feet.y - 36, 20, 36), Color(0.3, 0.6, 0.9))
	var frac: float = bucket / capacity()
	draw_rect(Rect2(feet.x - 20, feet.y - 52, 40, 8), Color(0.2, 0.2, 0.2))
	draw_rect(Rect2(feet.x - 20, feet.y - 52, 40.0 * frac, 8), Color(1.0, 0.5, 0.1))
	# HUD
	var day: int = mini(int(elapsed / DAY_SECONDS) + 1, DAYS)
	_txt("Giorno %d / %d" % [day, DAYS], Vector2(40, 40), 28, Color(1.0, 0.85, 0.6))
	var bar_w := 600.0
	draw_rect(Rect2(40, 56, bar_w, 18), Color(0.2, 0.2, 0.2))
	draw_rect(Rect2(40, 56, bar_w * lava_left / TOTAL_LAVA, 18), Color(0.9, 0.3, 0.1))
	_txt("Lava rimasta: %d" % int(lava_left), Vector2(660, 71), 18, Color.WHITE)
	_txt("Monete: %d     Secchio: %d / %d     Profondita': %d / %d" % [int(coins), int(bucket), int(capacity()), int(depth), int(max_depth())], Vector2(40, 100), 20, Color.WHITE)
	_txt("Frecce/WASD: muovi e scendi nel pozzo   SPAZIO (tenuto, a uno strato): riempi   Consegna: torna al carro", Vector2(40, 130), 15, Color(0.7, 0.7, 0.7))
	_txt("Negozio (solo al carro): premi il numero", Vector2(40, 290), 18, Color(1.0, 0.85, 0.6))
	for i in upgrades.size():
		var mx: int = upgrades[i]["max"]
		var line := "%d  %s  (liv %d/%d)  costo %d" % [i + 1, upgrades[i]["name"], lvl[i], mx, int(_cost(i))]
		var ccol := Color.WHITE if coins >= _cost(i) and lvl[i] < mx else Color(0.55, 0.55, 0.55)
		_txt(line, Vector2(40, 325 + 34 * i), 20, ccol)
	if message_t > 0.0:
		_txt(message, Vector2(40, 560), 22, Color(1.0, 0.9, 0.5))
	if finished:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.7))
		var t := "Pianeta salvato! Vulcano svuotato al giorno %d." % day if won else "Il vulcano e' eruttato. Lava rimasta: %d." % int(lava_left)
		_txt(t, Vector2(260, 330), 34, Color.WHITE)
		_txt("Consegne: %d     Premi R per ricominciare" % trips, Vector2(260, 380), 24, Color(0.8, 0.8, 0.8))
