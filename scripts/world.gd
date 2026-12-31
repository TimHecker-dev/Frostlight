extends Node2D
## Baut die große Spielwelt auf: Boden, Wege, Dorf mit Feldern, Jägerlager, Ruinen, Eissee, Wald und Natur –
## und sorgt dafür, dass immer ein paar Gegner unterwegs sind.
## Orte, Wege und Dorf-Inhalte stehen als Tabellen in world_layout.gd. Die Welt ist bei jedem Start gleich
## (layout_seed), die Gegner sind zufällig.

const MAP_SIZE := WorldLayout.MAP_SIZE
const FIRE_POS := WorldLayout.FIRE_POS
const CAVE_POS := WorldLayout.CAVE_POS
const CHESTS := WorldLayout.CHESTS
const FIRE_SAFE_RADIUS := 64.0     # in diesem Umkreis sind Spieler und Lagerplatz sicher
const WALL_INSET := 22.0           # unsichtbare Wand zum Kartenrand
const MAX_ENEMIES := 7
const SPAWN_INTERVAL := 5.0
const TREE_TARGET := 1500
const ROCK_TARGET := 170
const BUSH_TARGET := 230
const LOG_TARGET := 30
const STUMP_TARGET := 60
const CRYSTAL_TARGET := 46
const DECOR_TARGET := 380
const MOUND_TARGET := 430
const PATCH_TARGET := 260
const CELL := 24.0                 # Raster für den Mindestabstand zwischen Bäumen und Felsen
const MASK_CELL := 16.0            # Raster für gesperrte Flächen (Wege, Dorf, Seen ...)
const CHEST_CLEAR := 64.0          # um jede Truhe bleibt dieser Platz frei

# Welche Gegnerarten ab welcher Stufe auftauchen und wie oft (Gewicht = Häufigkeit).
const KIND_TABLE := [
	{"kind": "blob", "min_level": 1, "weight": 4.0},
	{"kind": "wisp", "min_level": 1, "weight": 2.0},
	{"kind": "fox", "min_level": 2, "weight": 2.5},
	{"kind": "hedgehog", "min_level": 3, "weight": 2.0},
	{"kind": "snowman", "min_level": 3, "weight": 2.0},
]

# Die Dämmerung "atmet" ganz langsam zwischen diesen zwei Farben.
const DUSK_A := Color(0.50, 0.58, 0.86)
const DUSK_B := Color(0.57, 0.65, 0.92)
const WARM := Color(1.0, 0.78, 0.45)

@export var layout_seed := 7

var _rng := RandomNumberGenerator.new()
var _grid := {}                    # Zelle -> Array[Vector2] bereits belegter Stellen (Mindestabstand)
var _blocked := {}                 # Zelle -> true: hier wachsen keine Bäume und Felsen
var _tex_cache := {}
var _noise_density := FastNoiseLite.new()
var _noise_type := FastNoiseLite.new()
var _sway_mat: ShaderMaterial
var _spawn_t := 3.0
var _time := 0.0
var _footprint: Texture2D
var _shadow: Texture2D
var _light: Texture2D
var _enemy_scene: PackedScene
var _fire_scene: PackedScene

@onready var tint: CanvasModulate = $CanvasModulate
@onready var ground: Sprite2D = $Ground
@onready var decals: Node2D = $Decals
@onready var entities: Node2D = $Entities
@onready var player: Player = $Entities/Player
@onready var campfire: Campfire = $Entities/Campfire
@onready var ui: GameUI = $UI


func _ready() -> void:
	_rng.seed = layout_seed
	_footprint = load("res://art/footprint.png")
	_shadow = load("res://art/shadow.png")
	_light = load("res://art/light.png")
	_enemy_scene = load("res://scenes/enemy.tscn")
	_fire_scene = load("res://scenes/campfire.tscn")
	_sway_mat = ShaderMaterial.new()
	_sway_mat.shader = load("res://shaders/sway.gdshader")
	_noise_density.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise_density.seed = layout_seed
	_noise_density.frequency = 0.0014
	_noise_density.fractal_octaves = 3
	_noise_type.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise_type.seed = layout_seed + 1
	_noise_type.frequency = 0.004

	ground.centered = false
	ground.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	ground.region_enabled = true
	ground.region_rect = Rect2(Vector2.ZERO, MAP_SIZE)

	campfire.position = FIRE_POS
	player.position = FIRE_POS + Vector2(0, 62)
	if Game.next_entry == "from_arena":                  # aus der Frosthöhle zurück: vor dem Eingang
		player.position = CAVE_POS + Vector2(0, 56)
		player.aim = Vector2.DOWN
	Game.next_entry = ""
	Sound.set_mode("world")
	player.set_world_bounds(Rect2(Vector2.ZERO, MAP_SIZE))
	player.stepped.connect(_on_player_stepped)
	player.died.connect(ui.show_death)
	campfire.rest_changed.connect(ui.set_resting)
	ui.respawn_requested.connect(_on_respawn_requested)
	ui.bind_player(player)

	_build_walls()
	_build_world()
	for i in MAX_ENEMIES - 2:
		_spawn_enemy(140.0)


func _process(delta: float) -> void:
	_time += delta
	tint.color = DUSK_A.lerp(DUSK_B, 0.5 + 0.5 * sin(_time * 0.12))

	_spawn_t -= delta
	if _spawn_t <= 0.0:
		_spawn_t = SPAWN_INTERVAL
		if not player.dead and get_tree().get_nodes_in_group("enemies").size() < MAX_ENEMIES:
			_spawn_enemy(230.0)


# --------------------------------------------------------------------- Aufbau
func _build_walls() -> void:
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)
	var t := 80.0
	var i := WALL_INSET
	var rects: Array[Rect2] = [
		Rect2(-t, -t, MAP_SIZE.x + 2.0 * t, t + i),
		Rect2(-t, MAP_SIZE.y - i, MAP_SIZE.x + 2.0 * t, t + i),
		Rect2(-t, -t, t + i, MAP_SIZE.y + 2.0 * t),
		Rect2(MAP_SIZE.x - i, -t, t + i, MAP_SIZE.y + 2.0 * t),
	]
	for r in rects:
		var shape := RectangleShape2D.new()
		shape.size = r.size
		var cs := CollisionShape2D.new()
		cs.shape = shape
		cs.position = r.position + r.size * 0.5
		body.add_child(cs)


func _build_world() -> void:
	_block_regions()
	_ground_variety()
	_build_trails()
	_build_cave()
	_place_chests()
	_build_start_clearing()
	_build_village()
	_build_camp()
	_build_ruins()
	_build_lake(WorldLayout.LAKE_POS, WorldLayout.LAKE_SIZE, "lake_ice", WorldLayout.LAKE_PROPS, 34, 9)
	_build_lake(WorldLayout.POND_POS, WorldLayout.POND_SIZE, "pond_ice", WorldLayout.POND_PROPS, 14, 2)
	_build_signs()
	_scatter_forest()
	_scatter_nature()


## Flächen, auf denen kein Wald wächst: Lichtungen, Wege, Dorf, Lager, Ruinen, Seen, Truhen.
func _block_regions() -> void:
	_block_circle(FIRE_POS, 118.0)
	_block_circle(CAVE_POS, 110.0)
	for t in WorldLayout.TRAILS:
		_block_polyline(t["pts"], float(t["w"]) + 40.0)
	_block_rect(Rect2(WorldLayout.VILLAGE_POS + WorldLayout.VILLAGE_BOX.position, WorldLayout.VILLAGE_BOX.size))
	_block_circle(WorldLayout.CAMP_POS, 175.0)
	_block_circle(WorldLayout.RUINS_POS, 240.0)
	_block_ellipse(WorldLayout.LAKE_POS, WorldLayout.LAKE_SIZE * 0.5 + Vector2(34, 34))
	_block_ellipse(WorldLayout.POND_POS, WorldLayout.POND_SIZE * 0.5 + Vector2(30, 30))
	for c in CHESTS:
		_block_circle(c["pos"], CHEST_CLEAR)


# --------------------------------------------------------------------- Boden und Wege
## Schneeflecken in zwei Tönen und kleine Hügel: der Boden ist nicht mehr überall gleich.
func _ground_variety() -> void:
	var patches := [_tex("world/patch_light"), _tex("world/patch_dark")]
	for i in PATCH_TARGET:
		var s := Sprite2D.new()
		s.texture = patches[i % 2]
		s.position = Vector2(_rng.randf_range(0.0, MAP_SIZE.x), _rng.randf_range(0.0, MAP_SIZE.y))
		s.scale = Vector2.ONE * _rng.randf_range(0.9, 2.6)
		s.flip_h = _rng.randf() < 0.5
		decals.add_child(s)
	var mound: Texture2D = _tex("mound")
	for i in MOUND_TARGET:
		var m := Sprite2D.new()
		m.texture = mound
		m.position = Vector2(_rng.randf_range(30.0, MAP_SIZE.x - 30.0), _rng.randf_range(40.0, MAP_SIZE.y - 20.0))
		m.scale = Vector2.ONE * _rng.randf_range(0.8, 1.6)
		m.flip_h = _rng.randf() < 0.5
		decals.add_child(m)
	var ice_patch := _tex("world/ice_patch")
	for i in 70:                                                      # gefrorene Pfützen
		var s := Sprite2D.new()
		s.texture = ice_patch
		s.position = Vector2(_rng.randf_range(60.0, MAP_SIZE.x - 60.0), _rng.randf_range(60.0, MAP_SIZE.y - 60.0))
		s.scale = Vector2.ONE * _rng.randf_range(0.7, 1.5)
		decals.add_child(s)


## Festgetretener Schnee entlang der Wege, dazu Laternen an den Hauptwegen.
func _build_trails() -> void:
	var stamps := [_tex("world/trail_a"), _tex("world/trail_b")]
	for t in WorldLayout.TRAILS:
		var w := float(t["w"])
		for pt in _sample_polyline(t["pts"], 9.0):
			var s := Sprite2D.new()
			s.texture = stamps[_rng.randi() % 2]
			var n: Vector2 = (pt["dir"] as Vector2).orthogonal()
			s.position = (pt["pos"] as Vector2) + n * _rng.randf_range(-w * 0.26, w * 0.26)
			s.rotation = _rng.randf_range(-0.25, 0.25)
			s.scale = Vector2(_rng.randf_range(1.0, 1.5), _rng.randf_range(1.0, 1.4))
			s.flip_h = _rng.randf() < 0.5
			decals.add_child(s)
	for idx in [0, 1, 2]:                                              # Höhlen-, Dorf- und Lagerweg bekommen Laternen
		var t: Dictionary = WorldLayout.TRAILS[idx]
		var k := 0
		for pt in _sample_polyline(t["pts"], 330.0):
			if k > 0:
				var side := 1.0 if k % 2 == 0 else -1.0
				var pos: Vector2 = (pt["pos"] as Vector2) + (pt["dir"] as Vector2).orthogonal() * side * (float(t["w"]) * 0.5 + 16.0)
				_place_prop_named("lantern_post", pos)
			k += 1


## Punkte entlang eines Linienzugs im Abstand step: [{"pos", "dir"}]
func _sample_polyline(pts: Array, step: float) -> Array:
	var out: Array = []
	var carry := 0.0
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var seg := b - a
		var len := seg.length()
		var dir := seg / maxf(len, 0.001)
		var d := carry
		while d < len:
			out.append({"pos": a + dir * d, "dir": dir})
			d += step
		carry = d - len
	return out


# --------------------------------------------------------------------- Orte
## Höhleneingang im Norden mit leuchtenden Kristallen.
func _build_cave() -> void:
	_claim(CAVE_POS)
	var scene: PackedScene = load("res://scenes/portal.tscn")
	var cave: Portal = scene.instantiate()
	cave.position = CAVE_POS
	cave.target_scene = Scenes.ARENA
	cave.prompt = "E: Frosthöhle betreten  (hier wartet ein starker Gegner)"
	entities.add_child(cave)
	var crystal: Texture2D = _tex("crystal_b")
	for off in [Vector2(-46, 8), Vector2(48, 10), Vector2(-34, -4), Vector2(36, -2)]:
		var body := _add_prop(crystal, CAVE_POS + off, 8.0, off.x > 0.0)
		_add_light(body, Vector2(0, -14), Color(0.5, 0.88, 1.0), 0.35, 0.3)


func _build_start_clearing() -> void:
	_claim(FIRE_POS)
	_place_lit_tree(FIRE_POS + Vector2(-128, -78))        # zwei geschmückte Bäume am Rand der Lichtung
	_place_lit_tree(FIRE_POS + Vector2(142, -58))
	for off in [Vector2(-70, 46), Vector2(74, 50)]:
		_place_prop_named("log_seat", FIRE_POS + off)


func _place_chests() -> void:
	for c in CHESTS:
		_claim(c["pos"])
		var chest := Chest.new()
		chest.chest_id = String(c["id"])
		chest.item_id = String(c["item"])
		chest.position = c["pos"]
		entities.add_child(chest)


func _build_signs() -> void:
	for s in WorldLayout.SIGNS:
		_add_signpost(s["pos"], s["lines"])


## Das Dorf: gepflasterter Platz mit Dorffeuer, Holzhäuser (darunter der Händler), Marktstand, Brunnen, Laternen
## und Felder mit Zaun. Das ganze Dorf ist eine Schutzzone, in der Gegner nichts zu suchen haben.
func _build_village() -> void:
	var v := WorldLayout.VILLAGE_POS
	var rect := WorldLayout.COBBLE_TILES
	var cobble := _tex("world/cobble")
	for tx in range(rect.position.x, rect.end.x):
		for ty in range(rect.position.y, rect.end.y):
			var on_edge := tx == rect.position.x or tx == rect.end.x - 1 or ty == rect.position.y or ty == rect.end.y - 1
			if on_edge and ((tx == rect.position.x or tx == rect.end.x - 1) and (ty == rect.position.y or ty == rect.end.y - 1) or _rng.randf() < 0.3):
				continue                                               # runde Ecken, ausgefranster Rand
			var s := Sprite2D.new()
			s.texture = cobble
			s.centered = false
			s.position = v + Vector2(tx, ty) * 64.0
			decals.add_child(s)
	_add_fire(v, 0.0)
	_add_safe_zone(WorldLayout.VILLAGE_SAFE_CENTER, WorldLayout.VILLAGE_SAFE_RADIUS)
	for h in WorldLayout.VILLAGE_HOUSES:
		_place_house(String(h["kind"]), v + (h["off"] as Vector2), h.get("tint", Color.WHITE))
	_place_table(v, WorldLayout.VILLAGE_PROPS)
	for f in WorldLayout.VILLAGE_FIELDS:
		_build_field(v + (f["o"] as Vector2), String(f["crop"]), bool(f.get("scarecrow", false)))


## Ein Feld: Ackerboden, Reihen von Feldfrüchten, Zaun (oben mit Lücke als Eingang) und optional eine Vogelscheuche.
## Alle Pflanzen sind in der Gruppe "crops" (Meta "crop" = Sorte), damit man sie später ernten kann.
func _build_field(center: Vector2, crop: String, scarecrow: bool) -> void:
	var size := Vector2(192, 120)
	var tl := center - size * 0.5
	var soil := _tex("world/soil")
	for ix in 3:
		for iy in 3:
			var s := Sprite2D.new()
			s.texture = soil
			s.centered = false
			s.position = tl + Vector2(ix * 64, iy * 40)
			decals.add_child(s)
	var crop_tex := _tex("world/crop_" + crop)
	for row in 4:
		for col in 6:
			var c := _add_decor(crop_tex, tl + Vector2(17 + col * 31, 26 + row * 25 + (col % 2) * 2), _rng.randf() < 0.5)
			c.add_to_group("crops")
			c.set_meta("crop", crop)
	var br := tl + size
	for i in 6:
		if i == 2 or i == 3:
			continue                                                   # Eingang
		_place_prop_named("fence_h", Vector2(tl.x + 17 + i * 31.5, tl.y + 2))
	for i in 6:
		_place_prop_named("fence_h", Vector2(tl.x + 17 + i * 31.5, br.y + 12))
	for j in 4:
		_place_prop_named("fence_v", Vector2(tl.x - 7, tl.y + 34 + j * 30))
		_place_prop_named("fence_v", Vector2(br.x + 7, tl.y + 34 + j * 30))
	if scarecrow:
		_place_prop_named("scarecrow", center + Vector2(-6, 8))


func _build_camp() -> void:
	var c := WorldLayout.CAMP_POS
	var ash := Sprite2D.new()
	ash.texture = _tex("world/ash")
	ash.position = c + Vector2(0, 8)
	decals.add_child(ash)
	_add_fire(c, WorldLayout.CAMP_SAFE_RADIUS)
	_place_table(c, WorldLayout.CAMP_PROPS)


## Ein Kreis aus Stehsteinen mit leuchtendem Runenstein, zerfallene Säulen und ein Bogen am Nordeingang.
func _build_ruins() -> void:
	var r := WorldLayout.RUINS_POS
	var plaza := Sprite2D.new()                                       # verwitterter Plattenboden mit Schnee und Moos
	plaza.texture = _tex("world/ruin_plaza")
	plaza.position = r + Vector2(0, 6)
	decals.add_child(plaza)
	_place_table(r, WorldLayout.RUINS_PROPS)
	for t in WorldLayout.RUINS_PROPS:
		if String(t["t"]) == "standing_stone" or String(t["t"]) == "rune_stone":
			var strong := String(t["t"]) == "rune_stone"
			_add_light_at(r + (t["o"] as Vector2) + Vector2(0, -18), Color(0.45, 0.9, 1.0), 0.7 if strong else 0.28, 0.55 if strong else 0.3)
	var arch_pos := r + WorldLayout.RUINS_ARCH_OFF
	_add_prop(_tex("world/arch"), arch_pos, 0.0, false, false)
	_claim(arch_pos)
	for dx in [-25.5, 24.5]:                                          # nur die beiden Pfeiler sind fest
		_add_collider(arch_pos + Vector2(dx, 0), Vector2(12, 10))


## Eissee oder Teich: Eisfläche, Props darauf, Schilf und Felsen am Ufer. Man kann über das Eis laufen.
func _build_lake(center: Vector2, size: Vector2, ice_name: String, props: Array, reed_count: int, rock_count: int) -> void:
	var ice := Sprite2D.new()
	ice.texture = _tex("world/" + ice_name)
	ice.position = center
	decals.add_child(ice)
	_place_table(center, props)
	var radii := size * 0.5
	for i in reed_count:
		var a := TAU * (float(i) + _rng.randf_range(-0.3, 0.3)) / float(reed_count)
		var pos := center + Vector2(cos(a) * radii.x * _rng.randf_range(0.97, 1.05), sin(a) * radii.y * _rng.randf_range(0.97, 1.05))
		if _is_path_near(pos):
			continue
		_add_decor(_tex("world/reeds"), pos, _rng.randf() < 0.5)
	for i in rock_count:
		var a := TAU * (float(i) + _rng.randf_range(-0.35, 0.35)) / float(rock_count)
		var pos := center + Vector2(cos(a) * radii.x * 1.1, sin(a) * radii.y * 1.1)
		if _is_path_near(pos) or not _free_spot(pos, 30.0):
			continue
		_claim(pos)
		_place_prop_named("boulder_a" if i % 2 == 0 else "boulder_b", pos)


# --------------------------------------------------------------------- Wald und Natur
func _scatter_forest() -> void:
	var pines := [_tex("tree_a"), _tex("tree_b"), _tex("tree_c")]
	var birches := [_tex("world/tree_birch_a"), _tex("world/tree_birch_b")]
	var dead := _tex("world/tree_dead")
	var placed := 0
	var attempts := 0
	while placed < TREE_TARGET and attempts < TREE_TARGET * 45:
		attempts += 1
		var p := Vector2(_rng.randf_range(18.0, MAP_SIZE.x - 18.0), _rng.randf_range(30.0, MAP_SIZE.y - 10.0))
		if _is_blocked(p):
			continue
		var edge := minf(minf(p.x, MAP_SIZE.x - p.x), minf(p.y, MAP_SIZE.y - p.y))
		var dens := smoothstep(-0.28, 0.42, _noise_density.get_noise_2dv(p))    # 0..1: offene Flächen, lichter Wald, dichtes Dickicht
		var accept := 0.03 + 0.97 * dens
		accept *= 1.0 - 0.85 * _near(p, WorldLayout.SNOWFIELD_POS, 560.0)        # das Schneefeld bleibt offen
		accept *= 1.0 - 0.5 * _near(p, WorldLayout.FIRE_POS, 420.0)              # rund ums Startfeuer lichter
		if edge < 150.0:
			accept = maxf(accept, 0.92)                                          # am Rand dichter Wald
		if _rng.randf() > accept or not _free_spot(p, 24.0):
			continue
		_claim(p)
		var birch_w := clampf(_near(p, WorldLayout.BIRCH_POS, 560.0) * 1.5 + _noise_type.get_noise_2dv(p) * 0.3 + 0.14 + (0.1 if p.x > 2500.0 else 0.0), 0.0, 0.9)
		var dead_w := clampf(_frost_weight(p) * 0.55 + _near(p, WorldLayout.RUINS_POS, 520.0) * 0.4 + 0.035, 0.0, 0.6)
		var r := _rng.randf()
		if r < dead_w:
			_add_prop(dead, p, 4.0, _rng.randf() < 0.5, true, true)
		elif r < dead_w + (1.0 - dead_w) * birch_w:
			var bt: Texture2D = birches[_rng.randi() % birches.size()]
			_add_prop(bt, p, 4.0, _rng.randf() < 0.5, true, true)
		else:
			_add_prop(pines[_rng.randi() % pines.size()], p, 4.0, _rng.randf() < 0.5, true, true)
		placed += 1


func _scatter_nature() -> void:
	var rocks := [_tex("rock"), _tex("world/boulder_a"), _tex("world/boulder_b"), _tex("rock")]
	var rock_r := [7.0, 14.0, 11.0, 7.0]
	var bushes := [_tex("world/bush"), _tex("world/bush_berry")]
	var crystals := [_tex("crystal_a"), _tex("crystal_b"), _tex("ice_rock")]
	var placed := 0
	var attempts := 0
	while placed < ROCK_TARGET and attempts < 4000:                               # Felsen, gern am Eis und in der Frostzone
		attempts += 1
		var p := Vector2(_rng.randf_range(40.0, MAP_SIZE.x - 40.0), _rng.randf_range(50.0, MAP_SIZE.y - 30.0))
		var bias := 0.25 + _frost_weight(p) * 0.6 + _near(p, WorldLayout.LAKE_POS, 700.0) * 0.5
		if _is_blocked(p) or _rng.randf() > bias or not _free_spot(p, 26.0):
			continue
		_claim(p)
		var k := _rng.randi() % rocks.size()
		_add_prop(rocks[k], p, rock_r[k], _rng.randf() < 0.5)
		placed += 1
	_scatter(BUSH_TARGET, 24.0, func(p: Vector2) -> void: _add_prop(bushes[_rng.randi() % 2], p, 5.0, _rng.randf() < 0.5), 0.55)
	_scatter(LOG_TARGET, 34.0, func(p: Vector2) -> void: _place_prop_named("log", p, _rng.randf() < 0.5), 0.5)
	_scatter(STUMP_TARGET, 22.0, func(p: Vector2) -> void: _place_prop_named("stump", p), 0.5)
	placed = 0                                                                   # Eiskristalle entlang des Höhlenwegs
	attempts = 0
	while placed < CRYSTAL_TARGET and attempts < 4000:
		attempts += 1
		var p := Vector2(_rng.randf_range(WorldLayout.CAVE_POS.x - 520.0, WorldLayout.CAVE_POS.x + 520.0), _rng.randf_range(160.0, 820.0))
		if _is_blocked(p) or _rng.randf() > _frost_weight(p) or not _free_spot(p, 30.0):
			continue
		_claim(p)
		var body := _add_prop(crystals[_rng.randi() % crystals.size()], p, 8.0, _rng.randf() < 0.5)
		if _rng.randf() < 0.45:
			_add_light(body, Vector2(0, -12), Color(0.5, 0.88, 1.0), 0.28, 0.26)
		placed += 1
	var decor := [_tex("world/mushroom"), _tex("world/frost_flower"), _tex("world/sapling"), _tex("world/frost_flower")]
	for i in DECOR_TARGET:                                                       # kleine Dinge ohne Kollision
		var p := Vector2(_rng.randf_range(40.0, MAP_SIZE.x - 40.0), _rng.randf_range(50.0, MAP_SIZE.y - 30.0))
		if _is_blocked(p) and _rng.randf() > 0.15:
			continue
		_add_decor(decor[_rng.randi() % decor.size()], p, _rng.randf() < 0.5)
	for off in [Vector2(-90, -30), Vector2(60, 40), Vector2(84, -150)]:          # Schneemänner im Schneefeld
		_place_prop_named("snowman", WorldLayout.SNOWFIELD_POS + off)


## Streut count Dinge über die Karte (nicht auf gesperrten Flächen); chance = Annahmewahrscheinlichkeit.
func _scatter(count: int, min_dist: float, place: Callable, chance: float) -> void:
	var placed := 0
	var attempts := 0
	while placed < count and attempts < count * 30:
		attempts += 1
		var p := Vector2(_rng.randf_range(40.0, MAP_SIZE.x - 40.0), _rng.randf_range(50.0, MAP_SIZE.y - 30.0))
		if _is_blocked(p) or _rng.randf() > chance or not _free_spot(p, min_dist):
			continue
		_claim(p)
		place.call(p)
		placed += 1


# --------------------------------------------------------------------- Bausteine
func _tex(tex_name: String) -> Texture2D:
	if not _tex_cache.has(tex_name):
		_tex_cache[tex_name] = load("res://art/%s.png" % tex_name)
	return _tex_cache[tex_name]


func _add_prop(tex: Texture2D, pos: Vector2, coll: Variant, flip := false, shadow := true, sway := false) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.position = pos
	body.collision_layer = 1
	body.collision_mask = 0
	if shadow:
		var sh := Sprite2D.new()
		sh.name = "Shadow"
		sh.texture = _shadow
		sh.scale = Vector2.ONE * (float(tex.get_width()) / 28.0 * 0.62)
		body.add_child(sh)
	var sp := Sprite2D.new()
	sp.name = "Sprite"
	sp.texture = tex
	sp.offset = Vector2(0, -float(tex.get_height()) * 0.5 + 2.0)
	sp.flip_h = flip
	if sway:
		sp.material = _sway_mat
	body.add_child(sp)
	var cs: CollisionShape2D = null
	if typeof(coll) == TYPE_VECTOR2:
		cs = CollisionShape2D.new()
		var rs := RectangleShape2D.new()
		rs.size = coll
		cs.shape = rs
		cs.position = Vector2(0, -(coll as Vector2).y * 0.5)
	elif float(coll) > 0.0:
		cs = CollisionShape2D.new()
		var shape := CircleShape2D.new()
		shape.radius = float(coll)
		cs.shape = shape
		cs.position = Vector2(0, -float(coll) * 0.5)
	if cs != null:
		body.add_child(cs)
	entities.add_child(body)
	return body


## Prop aus dem Bilderordner der Welt mit der Kollision aus WorldLayout.COLL.
func _place_prop_named(prop: String, pos: Vector2, flip := false) -> StaticBody2D:
	var body := _add_prop(_tex("world/" + prop), pos, WorldLayout.COLL.get(prop, 0.0), flip, _wants_shadow(prop), false)
	if prop == "lantern_post":
		_add_light(body, Vector2(10, -26), WARM, 0.62, 0.42)
	elif prop == "rune_stone":
		pass
	return body


func _wants_shadow(prop: String) -> bool:
	return not (prop.begins_with("fence") or prop == "bench" or prop == "stall" or prop == "log_seat" or prop == "fishing_hut")


## Etwas ohne Kollision (Pilze, Blumen, Feldfrüchte, Schilf): wird mit nach Tiefe sortiert, ist aber begehbar.
func _add_decor(tex: Texture2D, pos: Vector2, flip := false) -> Sprite2D:
	var sp := Sprite2D.new()
	sp.texture = tex
	sp.position = pos
	sp.offset = Vector2(0, -float(tex.get_height()) * 0.5 + 2.0)
	sp.flip_h = flip
	entities.add_child(sp)
	return sp


func _add_collider(pos: Vector2, size: Vector2) -> void:
	var body := StaticBody2D.new()
	body.position = pos
	body.collision_layer = 1
	body.collision_mask = 0
	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = size
	cs.shape = shape
	cs.position = Vector2(0, -size.y * 0.5)
	body.add_child(cs)
	entities.add_child(body)


func _add_light(parent: Node, off: Vector2, color: Color, energy: float, tex_scale: float) -> PointLight2D:
	var l := PointLight2D.new()
	l.texture = _light
	l.color = color
	l.energy = energy
	l.texture_scale = tex_scale
	l.position = off
	parent.add_child(l)
	return l


func _add_light_at(pos: Vector2, color: Color, energy: float, tex_scale: float) -> void:
	var holder := Node2D.new()
	holder.position = pos
	entities.add_child(holder)
	_add_light(holder, Vector2.ZERO, color, energy, tex_scale)


func _add_smoke(parent: Node, off: Vector2) -> void:
	var p := CPUParticles2D.new()
	p.position = off
	p.amount = 9
	p.lifetime = 3.6
	p.preprocess = 3.6
	p.direction = Vector2.UP
	p.spread = 10.0
	p.gravity = Vector2(6, -2)
	p.initial_velocity_min = 7.0
	p.initial_velocity_max = 13.0
	p.scale_amount_min = 1.5
	p.scale_amount_max = 3.6
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.25, 1.0])
	ramp.colors = PackedColorArray([Color(0.9, 0.92, 0.98, 0.0), Color(0.9, 0.92, 0.98, 0.5), Color(0.9, 0.92, 0.98, 0.0)])
	p.color_ramp = ramp
	parent.add_child(p)


func _place_house(kind: String, pos: Vector2, tint_color: Color) -> void:
	var spec: Dictionary = WorldLayout.HOUSES[kind]
	_claim(pos)
	var body := _add_prop(_tex("world/" + String(spec["tex"])), pos, spec["coll"], false, false)
	(body.get_node("Sprite") as Sprite2D).modulate = tint_color
	for off in spec["lights"]:
		_add_light(body, off, WARM, 0.6, 0.34)
	if (spec["chimney"] as Vector2) != Vector2.ZERO:
		_add_smoke(body, spec["chimney"])


func _place_table(origin: Vector2, table: Array) -> void:
	for t in table:
		var pos: Vector2 = origin + (t["o"] as Vector2)
		_claim(pos)
		_place_prop_named(String(t["t"]), pos)


func _add_fire(pos: Vector2, safe_radius: float) -> void:
	var fire: Campfire = _fire_scene.instantiate()
	fire.position = pos
	entities.add_child(fire)
	fire.rest_changed.connect(ui.set_resting)
	if safe_radius > 0.0:
		_add_safe_zone(pos, safe_radius)


## Schutzzone: Gegner betreten sie nicht und greifen darin nicht an (siehe Enemy._safe_zone_at).
func _add_safe_zone(pos: Vector2, radius: float) -> void:
	var z := Node2D.new()
	z.position = pos
	z.add_to_group("safe_zones")
	z.set_meta("radius", radius)
	add_child(z)


func _place_lit_tree(pos: Vector2) -> void:
	_claim(pos)
	var body := _add_prop(_tex("tree_lit"), pos, 4.0, false)
	_add_light(body, Vector2(0, -30), WARM, 0.5, 0.4)


## Wegweiser mit Beschriftung (kleine Schrift, hoch aufgelöst und verkleinert, damit sie scharf bleibt).
func _add_signpost(pos: Vector2, lines: Array) -> void:
	_claim(pos)
	var body := _add_prop(_tex("sign"), pos, 4.0, false)
	var n := lines.size()
	for i in n:
		var l := Label.new()
		l.text = String(lines[i])
		l.add_theme_font_override("font", Game.ui_font)
		l.add_theme_font_size_override("font_size", 26)
		l.add_theme_color_override("font_color", Color(1, 1, 1))
		l.add_theme_color_override("font_outline_color", Color(0.1, 0.12, 0.26))
		l.add_theme_constant_override("outline_size", 7)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.size = Vector2(340, 36)
		l.scale = Vector2.ONE * 0.34
		l.position = Vector2(-l.size.x * l.scale.x * 0.5, -40.0 - float(n - 1 - i) * 11.0 - 6.0)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		body.add_child(l)


# --------------------------------------------------------------------- Flächen und Abstände
func _mk(p: Vector2) -> Vector2i:
	return Vector2i(floori(p.x / MASK_CELL), floori(p.y / MASK_CELL))


func _is_blocked(p: Vector2) -> bool:
	return _blocked.has(_mk(p))


func _is_path_near(p: Vector2) -> bool:
	return _is_blocked(p) and _blocked.get(_mk(p), "") == "trail"


func _block_circle(c: Vector2, r: float, tag := "area") -> void:
	var cc := _mk(c)
	var rr := ceili(r / MASK_CELL) + 1
	for dx in range(-rr, rr + 1):
		for dy in range(-rr, rr + 1):
			var cell := Vector2i(cc.x + dx, cc.y + dy)
			if ((Vector2(cell) + Vector2(0.5, 0.5)) * MASK_CELL).distance_to(c) <= r:
				if tag == "trail" or not _blocked.has(cell):
					_blocked[cell] = tag


func _block_ellipse(c: Vector2, radii: Vector2) -> void:
	var lo := _mk(c - radii)
	var hi := _mk(c + radii)
	for x in range(lo.x, hi.x + 1):
		for y in range(lo.y, hi.y + 1):
			var q := (Vector2(x + 0.5, y + 0.5) * MASK_CELL - c) / radii
			if q.length_squared() <= 1.0 and _blocked.get(Vector2i(x, y), "") != "trail":
				_blocked[Vector2i(x, y)] = "area"


func _block_rect(r: Rect2) -> void:
	var lo := _mk(r.position)
	var hi := _mk(r.end)
	for x in range(lo.x, hi.x + 1):
		for y in range(lo.y, hi.y + 1):
			if _blocked.get(Vector2i(x, y), "") != "trail":
				_blocked[Vector2i(x, y)] = "area"


func _block_polyline(pts: Array, width: float) -> void:
	for pt in _sample_polyline(pts, 6.0):
		_block_circle(pt["pos"], width * 0.5, "trail")


## 1 genau am Punkt c, 0 ab Abstand r.
func _near(p: Vector2, c: Vector2, r: float) -> float:
	return clampf(1.0 - p.distance_to(c) / r, 0.0, 1.0)


## Frostzone: der Norden rund um den Höhlenweg (je weiter nördlich, desto frostiger).
func _frost_weight(p: Vector2) -> float:
	if p.y > 820.0 or absf(p.x - WorldLayout.CAVE_POS.x) > 560.0:
		return 0.0
	return clampf((820.0 - p.y) / 560.0, 0.0, 1.0) * clampf(1.0 - (absf(p.x - WorldLayout.CAVE_POS.x) - 120.0) / 440.0, 0.0, 1.0)


# Einfaches Raster, damit Bäume und Felsen Abstand halten, ohne dass alles gegen alles geprüft wird
func _cell(p: Vector2) -> Vector2i:
	return Vector2i(floori(p.x / CELL), floori(p.y / CELL))


func _claim(p: Vector2) -> void:
	var key := _cell(p)
	if not _grid.has(key):
		_grid[key] = []
	_grid[key].append(p)


func _free_spot(p: Vector2, min_dist: float) -> bool:
	var c := _cell(p)
	var reach := ceili(min_dist / CELL)
	for dx in range(-reach, reach + 1):
		for dy in range(-reach, reach + 1):
			var key := Vector2i(c.x + dx, c.y + dy)
			if _grid.has(key):
				for q in _grid[key]:
					if (q as Vector2).distance_to(p) < min_dist:
						return false
	return true


# --------------------------------------------------------------------- Laufendes Spiel
func _in_safe_zone(p: Vector2) -> bool:
	if p.distance_to(FIRE_POS) < FIRE_SAFE_RADIUS + 50.0:
		return true
	for z in get_tree().get_nodes_in_group("safe_zones"):
		if p.distance_to((z as Node2D).global_position) < float(z.get_meta("radius", 0.0)) + 40.0:
			return true
	return false


## Lässt einen Gegner in einem Ring um den Spieler auftauchen: nicht im Bild, aber nah genug,
## dass man ihn bald trifft. min_dist = Mindestabstand zum Spieler. Nie in Schutzzonen.
func _spawn_enemy(min_dist: float) -> void:
	for attempt in 50:
		var p := player.global_position + Vector2.from_angle(randf() * TAU) * randf_range(min_dist, min_dist + 200.0)
		if p.x < 70.0 or p.x > MAP_SIZE.x - 70.0 or p.y < 80.0 or p.y > MAP_SIZE.y - 50.0:
			continue
		if _in_safe_zone(p):
			continue
		if not _free_spot(p, 16.0):
			continue
		var enemy: Enemy = _enemy_scene.instantiate()
		enemy.position = p
		entities.add_child(enemy)
		enemy.setup(_pick_kind(), Game.level, player, FIRE_POS, FIRE_SAFE_RADIUS)
		return


## Wählt eine Gegnerart passend zur Stufe (siehe KIND_TABLE).
func _pick_kind() -> String:
	var total := 0.0
	for e in KIND_TABLE:
		if Game.level >= int(e["min_level"]):
			total += float(e["weight"])
	var r := randf() * total
	for e in KIND_TABLE:
		if Game.level >= int(e["min_level"]):
			r -= float(e["weight"])
			if r <= 0.0:
				return String(e["kind"])
	return "blob"


func _on_player_stepped(pos: Vector2, dir: Vector2, side: float) -> void:
	var s := Sprite2D.new()
	s.texture = _footprint
	s.position = pos + dir.orthogonal() * side * 2.5 + Vector2(0, -0.5)
	s.rotation = dir.angle()
	s.modulate = Color(1, 1, 1, 0.85)
	decals.add_child(s)
	var tw := s.create_tween()
	tw.tween_property(s, "modulate:a", 0.0, 8.0).set_delay(2.0)
	tw.tween_callback(s.queue_free)


func _on_respawn_requested() -> void:
	player.respawn(FIRE_POS + Vector2(0, 62))
