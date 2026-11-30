# PROTOTYPE - NOT FOR PRODUCTION
# Question: se il giocatore disegna canali su una griglia e vede la lava scorrere verso
#   le macchine, costruire da zero e' rilassante e invoglia a migliorare il layout?
# Date: 2026-11-30
extends Node2D

const COLS := 18
const ROWS := 10
const CELL := 64
const ORIGIN := Vector2(64, 60)
const CHANNEL_COST := 1.0
const FLOW_STEP := 0.08
const MACHINE_RATE := 2.0

var source_cell := Vector2i(0, 5)
var machine_cells: Array[Vector2i] = [Vector2i(5, 5), Vector2i(10, 2), Vector2i(15, 7)]
var dirs: Array[Vector2i] = [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]

var channels := {}  # Vector2i -> true
var filled := {}    # Vector2i -> true (celle raggiunte dalla lava)
var coins := 8.0
var placed_total := 0
var elapsed := 0.0
var flow_timer := 0.0
var active_machines := 0


func _cell_at(pos: Vector2) -> Vector2i:
	var p: Vector2 = (pos - ORIGIN) / float(CELL)
	return Vector2i(floori(p.x), floori(p.y))


func _in_grid(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < COLS and c.y < ROWS


func _is_fixed(c: Vector2i) -> bool:
	return c == source_cell or machine_cells.has(c)


func _touches_lava(m: Vector2i) -> bool:
	for d in dirs:
		if filled.has(m + d):
			return true
	return false


func _conducts(c: Vector2i) -> bool:
	return channels.has(c) or machine_cells.has(c)  # le forge lasciano passare la lava


func _flow_step() -> void:
	var to_add: Array[Vector2i] = []
	for d in dirs:
		var n: Vector2i = source_cell + d
		if _conducts(n) and not filled.has(n):
			to_add.append(n)
	for key in filled.keys():
		var cell: Vector2i = key
		for d in dirs:
			var n: Vector2i = cell + d
			if _conducts(n) and not filled.has(n):
				to_add.append(n)
	for n in to_add:
		filled[n] = true


func _process(delta: float) -> void:
	elapsed += delta
	var c: Vector2i = _cell_at(get_local_mouse_position())
	if _in_grid(c) and not _is_fixed(c):
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			if not channels.has(c) and coins >= CHANNEL_COST:
				channels[c] = true
				coins -= CHANNEL_COST
				placed_total += 1
		elif Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
			if channels.has(c):
				channels.erase(c)
				coins += CHANNEL_COST
				filled.clear()  # la lava rifluisce dalla sorgente
	flow_timer += delta
	if flow_timer >= FLOW_STEP:
		flow_timer = 0.0
		_flow_step()
	active_machines = 0
	for m in machine_cells:
		if _touches_lava(m):
			active_machines += 1
	coins += active_machines * MACHINE_RATE * delta
	queue_redraw()


func _draw() -> void:
	var font: Font = ThemeDB.fallback_font
	draw_rect(Rect2(Vector2.ZERO, get_viewport_rect().size), Color(0.08, 0.06, 0.07))
	for x in COLS:
		for y in ROWS:
			var c := Vector2i(x, y)
			var r := Rect2(ORIGIN + Vector2(x, y) * float(CELL), Vector2(CELL, CELL))
			draw_rect(r.grow(-1.0), Color(0.14, 0.11, 0.12))
			if channels.has(c):
				var col := Color(0.35, 0.2, 0.15)
				if filled.has(c):
					var pulse: float = 0.85 + 0.15 * sin(elapsed * 4.0 + x * 0.5)
					col = Color(1.0 * pulse, 0.45 * pulse, 0.1 * pulse)
				draw_rect(r.grow(-6.0), col)
	# sorgente
	var sr := Rect2(ORIGIN + Vector2(source_cell) * float(CELL), Vector2(CELL, CELL))
	draw_rect(sr.grow(-4.0), Color(0.9, 0.15, 0.1))
	draw_string(font, sr.position + Vector2(8, 38), "Lava", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)
	# macchine
	for m in machine_cells:
		var mr := Rect2(ORIGIN + Vector2(m) * float(CELL), Vector2(CELL, CELL))
		var on: bool = _touches_lava(m)
		draw_rect(mr.grow(-4.0), Color(0.2, 0.7, 0.3) if on else Color(0.4, 0.4, 0.45))
		draw_string(font, mr.position + Vector2(8, 38), "Forgia", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)
	# HUD
	var hud := "Monete: %d    Canali piazzati: %d    Forge attive: %d/%d" % [int(coins), placed_total, active_machines, machine_cells.size()]
	draw_string(font, Vector2(64, 36), hud, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(1.0, 0.85, 0.6))
	draw_string(font, Vector2(64, 712), "Clic sinistro: piazza canale (1 moneta)   Clic destro: rimuovi (rimborso)", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.7, 0.7, 0.7))
