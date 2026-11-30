# PROTOTYPE - NOT FOR PRODUCTION
# Question: partendo da un secchiello e con 90 giorni di scadenza, il giocatore sente la
#   crescita da zero e vuole comprare il mezzo successivo, senza ansia?
# Date: 2026-11-30
extends Control

# --- Valori da bilanciare (tutto hardcoded, e' un prototipo) ---
const TOTAL_LAVA := 800000.0
const DAYS := 90
const DAY_SECONDS := 10.0   # 90 giorni * 10 s = 15 minuti reali
const COST_GROWTH := 1.3

var items := [
	{"name": "Pala", "cost": 20.0, "kind": "click", "value": 2.0},
	{"name": "Pompa", "cost": 150.0, "kind": "auto", "value": 5.0},
	{"name": "Trivella", "cost": 1000.0, "kind": "auto", "value": 30.0},
	{"name": "Macchina", "cost": 8000.0, "kind": "auto", "value": 200.0},
	{"name": "Impianto", "cost": 60000.0, "kind": "auto", "value": 1500.0},
]

var owned: Array[int] = []
var lava_left := TOTAL_LAVA
var coins := 0.0
var click_power := 1.0
var auto_rate := 0.0
var elapsed := 0.0
var finished := false
var clicks := 0
var bought_total := 0

var day_label: Label
var lava_bar: ProgressBar
var info_label: Label
var extract_btn: Button
var item_buttons: Array[Button] = []
var end_label: Label
var restart_btn: Button


func _ready() -> void:
	for _i in items.size():
		owned.append(0)
	var root := VBoxContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 40)
	root.add_theme_constant_override("separation", 12)
	add_child(root)

	day_label = Label.new()
	day_label.add_theme_font_size_override("font_size", 32)
	root.add_child(day_label)

	lava_bar = ProgressBar.new()
	lava_bar.max_value = 100.0
	lava_bar.custom_minimum_size = Vector2(0, 36)
	root.add_child(lava_bar)

	info_label = Label.new()
	info_label.add_theme_font_size_override("font_size", 22)
	root.add_child(info_label)

	extract_btn = Button.new()
	extract_btn.custom_minimum_size = Vector2(0, 110)
	extract_btn.add_theme_font_size_override("font_size", 28)
	extract_btn.pressed.connect(_on_extract)
	root.add_child(extract_btn)

	for i in items.size():
		var b := Button.new()
		b.custom_minimum_size = Vector2(0, 52)
		b.add_theme_font_size_override("font_size", 20)
		b.pressed.connect(_on_buy.bind(i))
		root.add_child(b)
		item_buttons.append(b)

	end_label = Label.new()
	end_label.add_theme_font_size_override("font_size", 30)
	end_label.visible = false
	root.add_child(end_label)

	restart_btn = Button.new()
	restart_btn.text = "Ricomincia"
	restart_btn.add_theme_font_size_override("font_size", 24)
	restart_btn.visible = false
	restart_btn.pressed.connect(_on_restart)
	root.add_child(restart_btn)

	_refresh()


func _cost(i: int) -> float:
	var base: float = items[i]["cost"]
	return base * pow(COST_GROWTH, owned[i])


func _extract(amount: float) -> void:
	var got: float = minf(amount, lava_left)
	lava_left -= got
	coins += got


func _on_extract() -> void:
	if finished:
		return
	clicks += 1
	_extract(click_power)


func _on_buy(i: int) -> void:
	if finished:
		return
	var c: float = _cost(i)
	if coins < c:
		return
	coins -= c
	owned[i] += 1
	bought_total += 1
	var v: float = items[i]["value"]
	if items[i]["kind"] == "click":
		click_power += v
	else:
		auto_rate += v


func _process(delta: float) -> void:
	if finished:
		return
	elapsed += delta
	_extract(auto_rate * delta)
	if lava_left <= 0.0:
		_finish(true)
	elif elapsed >= DAYS * DAY_SECONDS:
		_finish(false)
	_refresh()


func _finish(won: bool) -> void:
	finished = true
	var day: int = mini(int(elapsed / DAY_SECONDS) + 1, DAYS)
	if won:
		end_label.text = "Pianeta salvato! Vulcano svuotato al giorno %d. Acquisti: %d, clic: %d." % [day, bought_total, clicks]
	else:
		end_label.text = "Il vulcano e' eruttato. Lava rimasta: %d (%d%%). Acquisti: %d, clic: %d." % [int(lava_left), int(100.0 * lava_left / TOTAL_LAVA), bought_total, clicks]
	print(end_label.text)
	end_label.visible = true
	restart_btn.visible = true


func _on_restart() -> void:
	get_tree().reload_current_scene()


func _refresh() -> void:
	var day: int = mini(int(elapsed / DAY_SECONDS) + 1, DAYS)
	day_label.text = "Giorno %d / %d" % [day, DAYS]
	lava_bar.value = 100.0 * lava_left / TOTAL_LAVA
	info_label.text = "Lava rimasta: %d     Monete: %d     Per clic: %d     Automatico: %d/s" % [int(lava_left), int(coins), int(click_power), int(auto_rate)]
	extract_btn.text = "Estrai lava col secchiello (+%d)" % int(click_power)
	for i in items.size():
		var b: Button = item_buttons[i]
		var effect: String = "+%d per clic" % int(items[i]["value"]) if items[i]["kind"] == "click" else "+%d/s" % int(items[i]["value"])
		b.text = "%s (x%d)   costo %d   %s" % [items[i]["name"], owned[i], int(_cost(i)), effect]
		b.disabled = finished or coins < _cost(i)
