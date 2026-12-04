## PROTOTYPE - NOT FOR PRODUCTION
## Domanda: il ciclo corda + secchio + carro e' piacevole, e il viaggio di risalita (circa 1 giorno) pesa il giusto?
extends Node3D
## Prototipo 3D del pozzo (usa e getta). Tutto il mondo e' costruito qui in codice,
## i numeri stanno in data/prototype.json (presi dai GDD).
## Comandi: WASD muovi, mouse guarda, click sinistro TENUTO riempie il secchio,
## E interagisce (corda / carro), nella corda W su e S giu', Shift scatto e Spazio salto
## (dopo U), 1/2/3 acceleratore, U sblocca salto+scatto, Esc libera il mouse.

const DATA_PATH := "res://data/prototype.json"
const MID_R_OFFSET := 4.0  # la linea mediana della cornice sta a (raggio - larghezza/2)

var cfg: Dictionary
var pcfg: Dictionary
var wcfg: Dictionary
var layers: Array = []
var shaft_r := 25.0
var ledge_w := 8.0
var mid_r := 21.0
var off_ang := 0.0
var min_height := -155.0

var player: CharacterBody3D
var cam: Camera3D
var bucket_node: Node3D
var bucket_lava: MeshInstance3D
var pools: Array = []   # {mesh, light, layer, units, max, pos}
var ropes: Array = []   # {k, top, bottom, top_exit, bottom_exit}
var cart_pos := Vector3.ZERO

var pitch := 0.0
var speedup := 1.0
var stamina := 100.0
var sprint_locked := false
var jump_unlocked := false
var sprint_unlocked := false
var jump_requested := false
var interact_requested := false

var carried_units := 0.0
var carried_value := 0.0
var coins := 0.0
var delivered_units := 0.0
var deliveries := 0
var filling := false

var climbing := false
var climb_rope: Dictionary = {}
var climb_y := 0.0
var climb_free := false

var run_time := 0.0
var fill_end_t := -1.0
var cycle_start_t := -1.0
var last_trip := "Nessun viaggio ancora"
var stable_pos := Vector3.ZERO
var stable_prev := Vector3.ZERO
var stable_timer := 0.0

var hud: Label
var prompt: Label


func _ready() -> void:
	cfg = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
	pcfg = cfg["player"]
	wcfg = cfg["world"]
	layers = wcfg["layers"]
	shaft_r = float(wcfg["shaft_radius_m"])
	ledge_w = float(wcfg["ledge_width_m"])
	mid_r = shaft_r - ledge_w / 2.0
	off_ang = float(wcfg["rope_offset_m"]) / mid_r
	min_height = -(float(layers[layers.size() - 1]["depth_m"]) + float(wcfg["abyss_margin_m"]))
	stamina = float(pcfg["stamina_max"])
	jump_unlocked = bool(cfg["test"]["jump_unlocked"])
	sprint_unlocked = bool(cfg["test"]["sprint_unlocked"])
	_build_world()
	_build_player()
	_build_hud()
	player.global_position = Vector3(float(wcfg["rim_to_shaft_m"]) + shaft_r + 2.0, 0.05, 6.0)
	player.rotation.y = deg_to_rad(90.0)  # sguardo verso il pozzo (asse -X)
	stable_pos = player.global_position
	stable_prev = stable_pos


# ---------------------------------------------------------------- costruzione

func _pol(r: float, ang: float, y: float) -> Vector3:
	return Vector3(r * cos(ang), y, r * sin(ang))


func _mat(c: Color, emissive: bool = false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	if not emissive:  # roccia: ruvida e con grana procedurale
		var nz := FastNoiseLite.new()
		nz.frequency = 0.05
		var tex := NoiseTexture2D.new()
		tex.noise = nz
		tex.seamless = true
		m.albedo_texture = tex
		m.uv1_triplanar = true
		m.uv1_scale = Vector3(0.3, 0.3, 0.3)
		m.roughness = 0.95
		m.normal_enabled = true
		var ntex := NoiseTexture2D.new()
		ntex.noise = nz
		ntex.seamless = true
		ntex.as_normal_map = true
		m.normal_texture = ntex
		m.normal_scale = 0.6
	if emissive:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = 3.0
	return m


func _ring(outer: float, inner: float, height: float, y_center: float, mat: Material, gaps: Array = []) -> CSGCylinder3D:
	var c := CSGCylinder3D.new()
	c.radius = outer
	c.height = height
	c.sides = 64
	c.use_collision = true
	c.material = mat
	c.position = Vector3(0, y_center, 0)
	var hole := CSGCylinder3D.new()
	hole.radius = inner
	hole.height = height + 2.0
	hole.sides = 64
	hole.operation = 2  # 2 = sottrai (CSG)
	c.add_child(hole)
	for g in gaps:  # g = Vector2(raggio, angolo): varco nella ringhiera (attacco corda)
		var b := CSGBox3D.new()
		b.size = Vector3(3.5, height + 2.0, 3.5)
		b.position = _pol(g.x, g.y, 0.0)
		b.operation = 2  # 2 = sottrai (CSG)
		c.add_child(b)
	add_child(c)
	return c


func _ang_of(k: int) -> float:
	return float(k - 1) * off_ang  # angolo della corda k (stesso in alto e in basso)


func _build_world() -> void:
	var env := Environment.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.12, 0.08, 0.2)
	sky_mat.sky_horizon_color = Color(0.9, 0.45, 0.25)
	sky_mat.ground_horizon_color = Color(0.5, 0.25, 0.18)
	sky_mat.ground_bottom_color = Color(0.1, 0.05, 0.05)
	var sky := Sky.new()
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.9
	env.fog_enabled = true
	env.fog_light_color = Color(0.55, 0.3, 0.22)
	env.fog_density = 0.004
	env.glow_enabled = true
	env.glow_intensity = 1.2
	env.glow_bloom = 0.15
	env.glow_hdr_threshold = 0.9
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.ssao_enabled = true
	env.ssao_intensity = 2.0
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	sun.light_energy = 1.2
	sun.light_color = Color(1.0, 0.85, 0.7)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 120.0
	add_child(sun)

	var ledge_colors: Array = [Color(0.45, 0.4, 0.38), Color(0.5, 0.38, 0.25), Color(0.5, 0.28, 0.22), Color(0.33, 0.2, 0.3)]
	var rock := _mat(Color(0.25, 0.2, 0.2))
	var rail_mat := _mat(Color(0.7, 0.7, 0.72))
	var n := layers.size()
	var tall := float(layers[n - 1]["depth_m"]) + 30.0

	# bordo del cratere + parete del pozzo
	var rim_gaps: Array = [Vector2(shaft_r, _ang_of(1))]
	_ring(70.0, shaft_r, 1.0, -0.5, _mat(Color(0.35, 0.33, 0.3)))
	_ring(shaft_r + 0.3, shaft_r, float(wcfg["rail_height_m"]), float(wcfg["rail_height_m"]) / 2.0, rail_mat, rim_gaps)
	_ring(shaft_r + 15.0, shaft_r + 0.5, tall, -0.5 - tall / 2.0, rock)

	# cornici
	for i in n:
		var k := i + 1
		var depth := float(layers[i]["depth_m"])
		_ring(shaft_r + 0.5, shaft_r - ledge_w, 1.0, -depth - 0.5, _mat(ledge_colors[i % ledge_colors.size()]))
		var gaps: Array = [Vector2(shaft_r - ledge_w, _ang_of(k + 1))]
		if k >= 2:
			gaps.append(Vector2(shaft_r - ledge_w, _ang_of(k)))
		_ring(shaft_r - ledge_w + 0.3, shaft_r - ledge_w, float(wcfg["rail_height_m"]), -depth + float(wcfg["rail_height_m"]) / 2.0, rail_mat, gaps)
		_build_pools(i, k, depth)

	# corde: la 1 dal bordo alla cornice 1, la k dalla cornice k-1 alla k
	for i in n:
		var k := i + 1
		var a := _ang_of(k)
		var top_y := 0.0 if k == 1 else -float(layers[i - 1]["depth_m"])
		var bot_y := -float(layers[i]["depth_m"])
		var r_rope := shaft_r - 1.0 if k == 1 else shaft_r - ledge_w - 0.7
		var top_exit_r := shaft_r + 1.2 if k == 1 else shaft_r - ledge_w + 1.0
		var bot_exit_r := shaft_r - 3.0 if k == 1 else shaft_r - ledge_w + 1.0
		var r := {
			"k": k,
			"top": _pol(r_rope, a, top_y),
			"bottom": _pol(r_rope, a, bot_y),
			"top_exit": _pol(top_exit_r, a, top_y + 0.05),
			"bottom_exit": _pol(bot_exit_r, a, bot_y + 0.05),
		}
		ropes.append(r)
		var cyl := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.05
		cm.bottom_radius = 0.05
		cm.height = top_y - bot_y
		cyl.mesh = cm
		cyl.material_override = _mat(Color(0.9, 0.8, 0.5))
		cyl.position = Vector3(r["top"].x, (top_y + bot_y) / 2.0, r["top"].z)
		add_child(cyl)
		for p in [r["top"], r["bottom"]]:  # ganci gialli ai due capi
			var s := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 0.15
			sm.height = 0.3
			s.mesh = sm
			s.material_override = _mat(Color(1, 0.9, 0.2), true)
			s.position = p
			add_child(s)

	# carro sul bordo, a rim_to_shaft_m dalla corda 1
	cart_pos = Vector3(shaft_r + float(wcfg["rim_to_shaft_m"]), 0.0, 0.0)
	_build_rim_pools()
	var cart := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(2.4, 1.0, 1.6)
	cart.mesh = bm
	cart.material_override = _mat(Color(0.5, 0.3, 0.12))
	cart.position = cart_pos + Vector3(0, 0.5, 0)
	add_child(cart)
	var cart_body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = bm.size
	cs.shape = bs
	cart_body.add_child(cs)
	cart_body.position = cart.position
	add_child(cart_body)


## Pozze del primo strato: sul bordo del cratere, accanto al carro (non si scende).
func _build_rim_pools() -> void:
	var rp: Dictionary = wcfg["rim_pools"]
	var n := int(rp["count"])
	for j in n:
		var pos := cart_pos + Vector3(float(rp["from_cart_m"]), 0.0, (float(j) - (n - 1) / 2.0) * float(rp["spacing_m"]))
		_add_pool(pos, float(rp["lava_richness"]), float(rp["units"]))


func _build_pools(i: int, k: int, depth: float) -> void:
	var l: Dictionary = layers[i]
	var pts := int(l["lava_points"])
	var a := _ang_of(k) - float(l["pool_distance_m"]) / mid_r
	for p in pts:
		var r := (shaft_r - ledge_w) + (float(p) + 0.5) * ledge_w / float(pts)
		var pos := _pol(r, a, -depth)
		_add_pool(pos, float(l["lava_richness"]), float(l["pool_units"]))


func _add_pool(pos: Vector3, rich: float, units: float) -> void:
	var m := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.9
	cm.bottom_radius = 0.9
	cm.height = 0.3
	m.mesh = cm
	m.material_override = _mat(Color(1.0, 0.45, 0.05), true)
	m.position = pos + Vector3(0, 0.1, 0)
	add_child(m)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.5, 0.2)
	light.light_energy = 1.2
	light.omni_range = 7.0
	light.position = pos + Vector3(0, 1.0, 0)
	add_child(light)
	pools.append({"mesh": m, "light": light, "rich": rich, "units": units, "max": units, "pos": pos})




func _build_player() -> void:
	player = CharacterBody3D.new()
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.8
	cs.shape = cap
	cs.position = Vector3(0, 0.9, 0)
	player.add_child(cs)
	cam = Camera3D.new()
	cam.position = Vector3(0, 1.6, 0)
	cam.fov = 80.0
	cam.current = true
	player.add_child(cam)
	# secchio in prima persona
	bucket_node = Node3D.new()
	bucket_node.position = Vector3(0.35, -0.35, -0.6)
	cam.add_child(bucket_node)
	var body := MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 0.13
	bm.bottom_radius = 0.1
	bm.height = 0.2
	body.mesh = bm
	body.material_override = _mat(Color(0.55, 0.55, 0.6))
	bucket_node.add_child(body)
	bucket_lava = MeshInstance3D.new()
	var lm := CylinderMesh.new()
	lm.top_radius = 0.11
	lm.bottom_radius = 0.09
	lm.height = 0.18
	bucket_lava.mesh = lm
	bucket_lava.material_override = _mat(Color(1.0, 0.45, 0.05), true)
	bucket_node.add_child(bucket_lava)
	add_child(player)


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	hud = Label.new()
	hud.position = Vector2(16, 12)
	hud.add_theme_font_size_override("font_size", 18)
	hud.add_theme_color_override("font_shadow_color", Color.BLACK)
	layer.add_child(hud)
	prompt = Label.new()
	prompt.anchor_left = 0.5
	prompt.anchor_right = 0.5
	prompt.anchor_top = 0.62
	prompt.offset_left = -300
	prompt.offset_right = 300
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.add_theme_font_size_override("font_size", 22)
	prompt.add_theme_color_override("font_shadow_color", Color.BLACK)
	layer.add_child(prompt)
	var cross := Label.new()
	cross.text = "+"
	cross.anchor_left = 0.5
	cross.anchor_right = 0.5
	cross.anchor_top = 0.5
	cross.anchor_bottom = 0.5
	cross.offset_left = -10
	cross.offset_right = 10
	cross.offset_top = -12
	cross.offset_bottom = 12
	cross.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layer.add_child(cross)


# ------------------------------------------------------------------- input

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var s := deg_to_rad(float(pcfg["mouse_sensitivity_deg"]))
		player.rotate_y(-event.relative.x * s)
		pitch = clampf(pitch - event.relative.y * s, deg_to_rad(-85.0), deg_to_rad(85.0))
		cam.rotation.x = pitch
	elif event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_ESCAPE:
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			KEY_E:
				interact_requested = true
			KEY_SPACE:
				jump_requested = true
			KEY_U:
				jump_unlocked = not jump_unlocked
				sprint_unlocked = jump_unlocked
			KEY_1, KEY_2, KEY_3:
				var lv: Array = cfg["test"]["speedup_levels"]
				speedup = float(lv[clampi(event.physical_keycode - KEY_1, 0, lv.size() - 1)])


func _key(code: Key) -> bool:
	return Input.is_physical_key_pressed(code)


# ---------------------------------------------------------------- simulazione

func _load_ratio() -> float:
	return carried_units / float(cfg["bucket"]["capacity"])


func _load_mult() -> float:
	return 1.0 - float(pcfg["load_slow_factor"]) * _load_ratio()


func _physics_process(delta: float) -> void:
	run_time += delta
	if climbing:
		_climb(delta)
	else:
		_walk(delta)
	if player.global_position.y < min_height:  # rete di sicurezza: nessuna lava persa
		player.global_position = stable_prev
		player.velocity = Vector3.ZERO
	stable_timer += delta
	if stable_timer > 1.0 and player.is_on_floor() and not climbing:
		stable_timer = 0.0
		stable_prev = stable_pos
		stable_pos = player.global_position
	interact_requested = false
	jump_requested = false
	_update_visuals(delta)


func _nearest_pool() -> Dictionary:
	var best: Dictionary = {}
	var best_d := float(cfg["bucket"]["fill_range_m"]) + 0.9
	for p in pools:
		if p["units"] <= 0.0:
			continue
		var d: float = player.global_position.distance_to(p["pos"])
		if d <= best_d:
			best_d = d
			best = p
	return best


func _walk(delta: float) -> void:
	var cap := float(cfg["bucket"]["capacity"])
	var pool := _nearest_pool()
	var captured := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	filling = captured and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and player.is_on_floor() \
		and not pool.is_empty() and carried_units < cap
	var v := player.velocity
	if not player.is_on_floor():
		v.y -= float(pcfg["gravity"]) * delta
	if filling:
		var take := minf(minf(float(cfg["bucket"]["fill_rate"]) * speedup * delta, cap - carried_units), pool["units"])
		pool["units"] -= take
		carried_units += take
		carried_value += take * float(pool["rich"])
		fill_end_t = run_time
		v.x = 0.0
		v.z = 0.0
	else:
		var ix := int(_key(KEY_D)) - int(_key(KEY_A))
		var iz := int(_key(KEY_S)) - int(_key(KEY_W))
		var dir := player.global_transform.basis * Vector3(ix, 0, iz)
		dir.y = 0.0
		dir = dir.normalized()
		var sprinting := sprint_unlocked and _key(KEY_SHIFT) and iz < 0 and not sprint_locked and stamina > 0.0
		var speed := float(pcfg["walk_speed"]) * _load_mult() * speedup
		if sprinting:
			speed *= float(pcfg["sprint_multiplier"])
			stamina -= float(pcfg["sprint_drain"]) * delta
			if stamina <= 0.0:
				stamina = 0.0
				sprint_locked = true
		else:
			stamina = minf(stamina + float(pcfg["stamina_regen"]) * delta, float(pcfg["stamina_max"]))
		if sprint_locked and stamina >= float(pcfg["sprint_resume_threshold"]):
			sprint_locked = false
		v.x = dir.x * speed
		v.z = dir.z * speed
		if jump_requested and jump_unlocked and player.is_on_floor() and stamina >= float(pcfg["jump_cost"]):
			v.y = sqrt(2.0 * float(pcfg["gravity"]) * float(pcfg["jump_height"]))
			stamina -= float(pcfg["jump_cost"])
	player.velocity = v
	player.move_and_slide()
	if interact_requested:
		_interact()


func _find_interact() -> Dictionary:
	var rng := float(pcfg["interact_range"])
	var pp := player.global_position
	var best: Dictionary = {}
	var best_d := 1e9
	if carried_units >= 1.0:
		var dc := Vector2(pp.x - cart_pos.x, pp.z - cart_pos.z).length()
		if dc <= rng + 1.0 and absf(pp.y - cart_pos.y) < 2.0:
			best = {"kind": "cart"}
			best_d = dc
	for r in ropes:
		for end in ["top", "bottom"]:
			var e: Vector3 = r[end]
			var d := Vector2(pp.x - e.x, pp.z - e.z).length()
			if d <= rng and absf(pp.y - e.y) < 1.5 and d < best_d:
				best_d = d
				best = {"kind": "rope", "rope": r, "end": end}
	return best


func _interact() -> void:
	var t := _find_interact()
	if t.is_empty():
		return
	if t["kind"] == "cart":
		_deliver()
	else:
		climbing = true
		climb_rope = t["rope"]
		climb_free = false
		var e: Vector3 = climb_rope[t["end"]]
		climb_y = e.y
		if t["end"] == "top" and int(climb_rope["k"]) == 1 and cycle_start_t < 0.0:
			cycle_start_t = run_time


func _climb(delta: float) -> void:
	var up := int(_key(KEY_W)) - int(_key(KEY_S))
	var top: Vector3 = climb_rope["top"]
	var bot: Vector3 = climb_rope["bottom"]
	var speed := float(pcfg["climb_speed"]) * _load_mult() * speedup
	climb_y = clampf(climb_y + float(up) * speed * delta, bot.y, top.y)
	player.velocity = Vector3.ZERO
	player.global_position = Vector3(top.x, climb_y, top.z)
	if climb_y > bot.y + 0.05 and climb_y < top.y - 0.05:
		climb_free = true
	if climb_free and up > 0 and climb_y >= top.y - 0.01:
		_leave_rope(climb_rope["top_exit"])
	elif climb_free and up < 0 and climb_y <= bot.y + 0.01:
		_leave_rope(climb_rope["bottom_exit"])


func _leave_rope(exit_pos: Vector3) -> void:
	climbing = false
	player.global_position = exit_pos
	player.velocity = Vector3.ZERO


func _deliver() -> void:
	var units := floorf(carried_units)
	coins += carried_value * float(cfg["economy"]["coin_per_value"])
	delivered_units += carried_units
	deliveries += 1
	var day_s := float(cfg["time"]["day_seconds"])
	var parts: Array[String] = []
	if cycle_start_t >= 0.0:
		var c := run_time - cycle_start_t
		parts.append("ciclo %.0f s (circa %.2f giorni)" % [c, c * speedup / day_s])
	if fill_end_t >= 0.0:
		var a := run_time - fill_end_t
		parts.append("risalita+consegna %.0f s (circa %.2f giorni)" % [a, a * speedup / day_s])
	last_trip = "Consegna %d: %d unita. %s" % [deliveries, int(units), ", ".join(parts)]
	carried_units = 0.0
	carried_value = 0.0
	cycle_start_t = -1.0


# --------------------------------------------------------------- aspetto + HUD

func _update_visuals(delta: float) -> void:
	for p in pools:
		var f: float = maxf(p["units"] / p["max"], 0.03)
		p["mesh"].scale = Vector3(1.0, f, 1.0)
		p["light"].light_energy = 1.2 * f if p["units"] > 0.0 else 0.0
	var ratio := _load_ratio()
	bucket_lava.scale = Vector3(1.0, maxf(ratio, 0.01), 1.0)
	bucket_lava.position.y = -0.09 + 0.09 * ratio
	bucket_lava.visible = carried_units > 0.0
	var target := Vector3(0.0, -0.6, -0.95) if filling else Vector3(0.35, -0.35, -0.6)
	bucket_node.position = bucket_node.position.lerp(target, clampf(delta * 10.0, 0.0, 1.0))

	var day_s := float(cfg["time"]["day_seconds"])
	var depth := maxf(-player.global_position.y, 0.0)
	var remaining := carried_units
	for p in pools:
		remaining += p["units"]
	var t := "Giorno %d / %d   (acceleratore x%d: tasti 1,2,3)\n" % [int(run_time / day_s) + 1, int(cfg["time"]["game_days"]), int(speedup)]
	t += "Profondita: %.0f m   Monete: %.1f   Lava rimasta: %d\n" % [depth, coins, int(remaining)]
	t += "Secchio: %d / %d  [%s]\n" % [int(carried_units), int(cfg["bucket"]["capacity"]), "#".repeat(int(ratio * 10.0)) + "-".repeat(10 - int(ratio * 10.0))]
	if sprint_unlocked or jump_unlocked:
		t += "Stamina: %d  (salto e scatto SBLOCCATI)\n" % int(stamina)
	else:
		t += "Salto e scatto bloccati (U per sbloccarli)\n"
	t += last_trip
	hud.text = t

	if climbing:
		prompt.text = "Corda: W sali, S scendi"
	elif filling:
		prompt.text = "Riempio il secchio..."
	else:
		var it := _find_interact()
		if not it.is_empty():
			prompt.text = "E: consegna al carro" if it["kind"] == "cart" else "E: afferra la corda"
		elif not _nearest_pool().is_empty() and carried_units < float(cfg["bucket"]["capacity"]):
			prompt.text = "Tieni premuto il click sinistro per riempire"
		elif Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			prompt.text = "Clicca per giocare"
		else:
			prompt.text = ""
