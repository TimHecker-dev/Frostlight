extends CharacterBody2D
class_name Player
## Die Spielfigur: laufen, sprinten, zuschlagen, Schaden nehmen.
## Ein Schlag trifft alle Gegner in einem Kegel vor dir und schlägt dabei auch Schneebälle weg.
## Reichweite, Winkel, Dauer und Schaden kommen von der getragenen Waffe (items.gd); die Zahlen unten
## gelten als Ersatzwerte, falls einmal keine Waffe da ist.

signal died
signal health_changed(current: int, maximum: int)
signal stamina_changed(current: float, maximum: float)
signal dash_changed(ready_ratio: float)       # 0..1, 1 = Dash bereit
signal stepped(pos: Vector2, dir: Vector2, side: float)

const SPEED := 90.0
const SPRINT_MULT := 1.65          # Sprint (Shift): so viel schneller
const ACCEL := 820.0
const FRICTION := 1100.0
const KNOCKBACK_DECAY := 700.0

# Ausweich-Dash (Strg / Q / Rechtsklick): kurzer, schneller Schritt in Laufrichtung, dabei unverwundbar.
const DASH_SPEED := 400.0          # Tempo des Schritts ...
const DASH_TIME := 0.17            # ... und Dauer (zusammen ca. 68 Pixel)
const DASH_IFRAMES := 0.26         # so lange ist man unverwundbar (etwas länger als der Schritt selbst)
const DASH_COOLDOWN := 0.65        # Pause bis zum nächsten Dash

# Ausdauer: Sprinten kostet Ausdauer, sie erholt sich kurz danach von selbst wieder.
const STAMINA_MAX := 100.0
const STAMINA_DRAIN := 32.0        # pro Sekunde beim Sprinten (ca. 3 s am Stück)
const STAMINA_REGEN := 24.0        # pro Sekunde beim Erholen
const STAMINA_DELAY := 0.6         # so lange nach dem Sprinten fängt die Erholung noch nicht an
const STAMINA_RECOVER_AT := 30.0   # nach völliger Erschöpfung erst ab hier wieder sprinten

const ATTACK_TIME := 0.36          # Dauer eines Schlags in Sekunden
const ATTACK_HIT_AT := 0.10        # so lange nach Beginn zählt der Treffer
const ATTACK_REACH := 26.0         # Reichweite in Pixeln (plus Größe des Gegners)
const ATTACK_ARC_DEG := 140.0      # Öffnungswinkel des Schlags
const ATTACK_MOVE_FACTOR := 0.35   # Lauftempo während des Schlags
const INVULN_TIME := 0.8           # Schonzeit nach einem Treffer

# Animation: Bilder in art/player_walk.png (4) und art/player_run.png (6); Zeilen = vorn / hinten / seitlich
const WALK_FRAMES := 4
const RUN_FRAMES := 6
const WALK_CYCLE := 44.0           # Weg in Pixeln für einen ganzen Zyklus (zwei Schritte): so rutschen die Füße nicht
const RUN_CYCLE := 66.0            # beim Sprint größere Schritte
const MOVE_ANIM_MIN := 14.0        # unter diesem tatsächlichen Tempo (px/s) steht die Figur (z. B. an einer Wand)
const IDLE_SHEET := "res://art/player.png"
const WALK_SHEET := "res://art/player_walk.png"
const RUN_SHEET := "res://art/player_run.png"
const SKIN_PATH := "res://art/skins/%s_%s.png"     # Look der Rüstung: <Item-ID>_idle / _walk / _run (ohne Rüstung: Standard)

var health: int = 50
var stamina := STAMINA_MAX
var sprinting := false
var exhausted := false
var aim := Vector2.DOWN            # Blick- und Schlagrichtung
var dead := false

var _move_vel := Vector2.ZERO
var _knockback := Vector2.ZERO
var _attack_t := 0.0
var _attack_total := ATTACK_TIME   # Dauer des laufenden Schlags (hängt von der Waffe ab)
var _attack_hit_done := true
var _buffered := 0.0
var _invuln := 0.0
var _anim_phase := 0.0             # 0..1 durch den Lauf-Zyklus
var _sheet := ""
var _tex_idle: Texture2D
var _tex_walk: Texture2D
var _tex_run: Texture2D
var _skin := "?"                  # welcher Look gerade geladen ist ("" = Standard)
var _step_side := 1.0
var _step_count := 0
var _shake := 0.0
var _time := 0.0
var _last_max := 50
var _stamina_delay := 0.0
var _stamina_sent := STAMINA_MAX
var _exhausted_sent := false
var _dash_t := 0.0
var _dash_dir := Vector2.ZERO
var _dash_cd := 0.0
var _dash_buffer := 0.0           # Tastendruck kurz vor Ende der Pause wird vorgemerkt
var _iframes := 0.0
var _dodge_shown := false
var _ghost_t := 0.0
var _ratio_sent := 1.0
var _base_mask := 5
var _base_layer := 2
var _death_tween: Tween
var _puff: CPUParticles2D

@onready var sprite: Sprite2D = $Sprite
@onready var camera: Camera2D = $Camera2D
@onready var light: PointLight2D = $Light


func _ready() -> void:
	_base_mask = collision_mask
	_base_layer = collision_layer
	_apply_skin()
	_set_sheet("idle")
	camera.zoom = Vector2.ONE * Game.WORLD_ZOOM
	_last_max = Game.max_health()
	health = _last_max
	if Game.carry_health > 0:                      # aus einem anderen Gebiet mitgebrachtes Leben
		health = mini(Game.carry_health, _last_max)
	Game.carry_health = -1
	Game.stats_changed.connect(_on_stats_changed)
	Game.level_up.connect(_on_level_up)
	_puff = _make_puff()
	add_child(_puff)
	move_child(_puff, sprite.get_index())          # Schneewölkchen hinter die Figur (sonst liegen sie beim Rennen auf dem Mantel)


func set_world_bounds(r: Rect2) -> void:
	camera.limit_left = int(r.position.x)
	camera.limit_top = int(r.position.y)
	camera.limit_right = int(r.end.x)
	camera.limit_bottom = int(r.end.y)


func add_shake(amount: float) -> void:
	_shake = maxf(_shake, amount)


## Kamera sanft näher/weiter stellen (beim Bosskampf wird herausgezoomt, damit alles ins Bild passt).
func set_camera_zoom(zoom_level: float, seconds := 1.5) -> void:
	var tw := create_tween()
	tw.tween_property(camera, "zoom", Vector2.ONE * zoom_level, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func heal_full() -> void:
	health = Game.max_health()
	health_changed.emit(health, health)


# --------------------------------------------------------------------- Eingabe
func _unhandled_input(event: InputEvent) -> void:
	if dead:
		return
	if event.is_action_pressed("dash"):
		_try_dash()
		return
	if not event.is_action_pressed("attack"):
		return
	if event is InputEventMouseButton and _attack_t <= 0.0:
		var to_mouse := get_global_mouse_position() - (global_position + Vector2(0, -8))
		if to_mouse.length() > 6.0:
			aim = to_mouse.normalized()
	if _attack_t > 0.0:
		_buffered = 0.2          # Druck kurz vor Schlagende wird vorgemerkt
	else:
		_begin_attack()


# --------------------------------------------------------------------- Physik
func _physics_process(delta: float) -> void:
	_invuln = maxf(0.0, _invuln - delta)
	_buffered = maxf(0.0, _buffered - delta)
	_knockback = _knockback.move_toward(Vector2.ZERO, KNOCKBACK_DECAY * delta)
	_iframes = maxf(0.0, _iframes - delta)
	_dash_cd = maxf(0.0, _dash_cd - delta)
	_dash_buffer = maxf(0.0, _dash_buffer - delta)
	_update_dash_ratio()

	if dead:
		sprinting = false
		_move_vel = Vector2.ZERO
		velocity = _knockback
		move_and_slide()
		return

	if _dash_t > 0.0:                               # mitten im Ausweichschritt: nur der Schritt zählt
		_dash_t -= delta
		velocity = _dash_dir * DASH_SPEED
		move_and_slide()
		_ghost_t -= delta
		if _ghost_t <= 0.0:
			_ghost_t = 0.035
			_spawn_ghost()
		if _dash_t <= 0.0:
			_end_dash()
		_animate(delta, 0.0)
		return
	if _dash_buffer > 0.0 and _dash_cd <= 0.0:
		_try_dash()
		return

	var input := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var attacking := _attack_t > 0.0
	_update_sprint(delta, input, attacking)
	var top_speed := SPEED * (SPRINT_MULT if sprinting else 1.0) * (ATTACK_MOVE_FACTOR if attacking else 1.0)
	if input != Vector2.ZERO:
		_move_vel = _move_vel.move_toward(input * top_speed, ACCEL * delta)
		if not attacking:
			aim = input.normalized()
	else:
		_move_vel = _move_vel.move_toward(Vector2.ZERO, FRICTION * delta)

	velocity = _move_vel + _knockback
	var before := global_position
	move_and_slide()

	_update_attack(delta)
	_animate(delta, global_position.distance_to(before))


func _process(delta: float) -> void:
	_time += delta
	_shake = move_toward(_shake, 0.0, delta * 14.0)
	if _shake > 0.0:
		camera.offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * _shake
	else:
		camera.offset = Vector2.ZERO
	# Laterne flackert ganz leicht
	light.energy = 0.30 + sin(_time * 6.3) * 0.015 + sin(_time * 14.1) * 0.01
	_puff.emitting = sprinting and not dead
	_puff.direction = -aim
	if dead:
		return
	if _invuln > 0.0 and int(_invuln * 22.0) % 2 == 0:
		sprite.modulate.a = 0.35
	else:
		sprite.modulate.a = 1.0


# --------------------------------------------------------------------- Sprint & Ausdauer
func _update_sprint(delta: float, input: Vector2, attacking: bool) -> void:
	var was := sprinting
	var wants := Input.is_action_pressed("sprint") and input != Vector2.ZERO and not attacking and not exhausted
	if wants and stamina > 0.0:
		sprinting = true
		stamina = maxf(0.0, stamina - STAMINA_DRAIN * delta)
		_stamina_delay = STAMINA_DELAY
		if stamina <= 0.0:                       # völlig außer Puste
			sprinting = false
			exhausted = true
			Sound.play("tired")
			Fx.text(self, global_position + Vector2(0, -30), "puh ...", Color(0.7, 0.9, 1.0), 16, 0.9)
	else:
		sprinting = false
		_stamina_delay -= delta
		if _stamina_delay <= 0.0:
			stamina = minf(STAMINA_MAX, stamina + STAMINA_REGEN * delta)
	if exhausted and stamina >= STAMINA_RECOVER_AT:
		exhausted = false
	if sprinting and not was:
		Sound.play("sprint")
	if absf(stamina - _stamina_sent) > 0.4 or exhausted != _exhausted_sent:
		_stamina_sent = stamina
		_exhausted_sent = exhausted
		stamina_changed.emit(stamina, STAMINA_MAX)


func _make_puff() -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.amount = 24
	p.lifetime = 0.55
	p.emitting = false
	p.local_coords = false                       # Schneewölkchen bleiben liegen, wo sie entstehen
	p.position = Vector2(0, -2)
	p.spread = 38.0
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = 14.0
	p.initial_velocity_max = 34.0
	p.scale_amount_min = 2.2
	p.scale_amount_max = 4.6
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 1.0])
	ramp.colors = PackedColorArray([Color(1, 1, 1, 0.95), Color(1, 1, 1, 0.0)])
	p.color_ramp = ramp
	return p


# --------------------------------------------------------------------- Ausweich-Dash
func _try_dash() -> void:
	if dead or _dash_t > 0.0:
		return
	if _dash_cd > 0.0:
		_dash_buffer = 0.12                     # fast bereit: Druck wird vorgemerkt
		return
	var dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if dir == Vector2.ZERO:
		dir = -aim                               # ohne Richtung: kurzer Schritt nach hinten
	_dash_dir = dir.normalized()
	_dash_t = DASH_TIME
	_iframes = DASH_IFRAMES
	_dash_cd = DASH_COOLDOWN
	_dash_buffer = 0.0
	_dodge_shown = false
	_ghost_t = 0.0
	_attack_t = 0.0                                 # bricht einen laufenden Schlag ab
	_buffered = 0.0
	collision_layer = 0                             # Gegner und Geschosse "sehen" uns nicht mehr: ohne Anrempeln hindurch
	collision_mask = _base_mask & ~4                # (Wände halten weiter)
	Sound.play("dash")
	Fx.burst(self, global_position + Vector2(0, -4), Color(0.9, 0.97, 1.0), 8, 0.35, 60.0)


func _end_dash() -> void:
	collision_layer = _base_layer
	collision_mask = _base_mask
	_move_vel = _dash_dir * SPEED * 0.8                # fließend in den Lauf übergehen
	_knockback = Vector2.ZERO


## Blaues Nachbild entlang des Wegs.
func _spawn_ghost() -> void:
	var g := Sprite2D.new()
	g.texture = sprite.texture
	g.hframes = sprite.hframes
	g.vframes = sprite.vframes
	g.frame = sprite.frame
	g.flip_h = sprite.flip_h
	g.offset = sprite.offset
	g.position = global_position + sprite.position
	g.rotation = sprite.rotation
	g.scale = sprite.scale
	g.modulate = Color(0.6, 0.88, 1.2, 0.55)
	get_parent().add_child(g)
	var tw := g.create_tween()
	tw.tween_property(g, "modulate:a", 0.0, 0.28)
	tw.tween_callback(g.queue_free)


func _update_dash_ratio() -> void:
	var ratio := 1.0 - _dash_cd / DASH_COOLDOWN
	if absf(ratio - _ratio_sent) > 0.001:
		_ratio_sent = ratio
		dash_changed.emit(ratio)


# --------------------------------------------------------------------- Angriff
func _begin_attack() -> void:
	var w := Game.weapon_def()
	_attack_total = float(w.get("time", ATTACK_TIME))
	_attack_t = _attack_total
	_attack_hit_done = false
	_move_vel += aim * 60.0                     # kleiner Satz nach vorn
	Sound.play("swing", 0.0, float(w.get("swing_pitch", 1.0)))
	Fx.slash(self, global_position + Vector2(0, -8), aim.angle(), w.get("tint", Color.WHITE))
	_show_weapon(w)


## Die Waffe schwingt sichtbar um die Figur herum (verschwindet nach dem Schlag wieder).
func _show_weapon(w: Dictionary) -> void:
	var tex: Texture2D = load(String(w["sprite"])) if w.has("sprite") else null
	if tex == null:
		return
	var pivot := Node2D.new()
	pivot.name = "WeaponSwing"
	pivot.position = Vector2(0, -8)
	var sp := Sprite2D.new()
	sp.texture = tex
	sp.offset = Vector2(0, -9)                    # der Griff sitzt in der Hand (Drehpunkt), die Klinge zeigt nach außen
	pivot.add_child(sp)
	add_child(pivot)
	if aim.y < -0.5:                            # nach oben geschlagen: Waffe hinter der Figur
		move_child(pivot, sprite.get_index())
	var sweep := deg_to_rad(float(w.get("arc", ATTACK_ARC_DEG))) * 0.42
	var base := aim.angle() + PI * 0.5          # das Bild zeigt nach oben, Winkel 0 = rechts
	pivot.rotation = base - sweep
	var tw := pivot.create_tween()
	tw.tween_property(pivot, "rotation", base + sweep, float(w.get("hit_at", 0.10)) + 0.06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(pivot, "modulate:a", 0.0, 0.1).set_delay(0.05)
	tw.tween_callback(pivot.queue_free)
	if int(w.get("tier", 1)) >= 3:                # Frostwaffen stäuben Eisfunken
		Fx.burst(self, global_position + aim * 20.0 + Vector2(0, -8), Color(0.75, 0.96, 1.0), 6, 0.4, 40.0)


func _update_attack(delta: float) -> void:
	if _attack_t <= 0.0:
		return
	_attack_t -= delta
	if not _attack_hit_done and _attack_total - _attack_t >= float(Game.weapon_def().get("hit_at", ATTACK_HIT_AT)):
		_attack_hit_done = true
		_deal_damage()
	if _attack_t <= 0.0:
		_attack_t = 0.0
		if _buffered > 0.0:
			_buffered = 0.0
			_begin_attack()


func _deal_damage() -> void:
	var w := Game.weapon_def()
	var reach := float(w.get("reach", ATTACK_REACH))
	var origin := global_position + Vector2(0, -6)
	var cos_half := cos(deg_to_rad(float(w.get("arc", ATTACK_ARC_DEG)) * 0.5))
	var hits := 0
	for node in get_tree().get_nodes_in_group("enemies"):
		var e := node as Enemy
		if e == null or e.is_dead():
			continue
		var to_e := (e.global_position + Vector2(0, -6)) - origin
		var dist := to_e.length()
		if dist > reach + e.hit_radius:
			continue
		if dist > 3.0 and aim.dot(to_e / dist) < cos_half:
			continue
		var dmg := maxi(1, Game.attack_damage() + randi_range(-1, 1))
		e.take_hit(dmg, aim)
		hits += 1
	# Schneebälle wegschlagen
	for node in get_tree().get_nodes_in_group("projectiles"):
		var pr := node as Projectile
		if pr == null or not pr.swattable:
			continue
		var to_p := pr.global_position - global_position
		var d := to_p.length()
		if d > reach + 8.0 + pr.hit_radius:
			continue
		if d > 3.0 and aim.dot(to_p / d) < cos_half:
			continue
		pr.swat()
		hits += 1
	var impact := float(w.get("impact", 1.0))                  # schwere Waffen haben mehr Wucht
	if hits > 0:
		_shake = maxf(_shake, 1.2 * impact)
		Game.hit_stop(0.045 * impact)
	if String(w.get("type", "")) == "hammer":                 # der Hammer schlägt auch ins Leere auf den Boden
		_shake = maxf(_shake, 1.0)
		Fx.burst(self, global_position + aim * reach + Vector2(0, -2), Color(0.92, 0.96, 1.0), 9, 0.4, 55.0)


# --------------------------------------------------------------------- Leben
func take_hit(amount: int, from_pos: Vector2) -> void:
	if dead:
		return
	if _iframes > 0.0:                                  # Ausweichschritt: der Treffer geht ins Leere
		if not _dodge_shown:
			_dodge_shown = true
			Fx.text(self, global_position + Vector2(0, -30), "Ausgewichen!", Color(0.62, 0.95, 1.0), 18, 0.8)
		return
	if _invuln > 0.0:
		return
	var dmg := maxi(1, amount - Game.defence())     # Verteidigung zieht flach ab
	health = maxi(0, health - dmg)
	_invuln = INVULN_TIME
	var away := global_position - from_pos
	_knockback = (away.normalized() if away.length() > 0.1 else -aim) * 140.0
	_shake = maxf(_shake, 3.0)
	Fx.text(self, global_position + Vector2(0, -30), str(dmg), Color(1.0, 0.46, 0.42), 22)
	health_changed.emit(health, Game.max_health())
	if health <= 0:
		_die()
	else:
		Sound.play("hurt")
		Game.hit_stop(0.06)


func heal(amount: int) -> void:
	var maximum := Game.max_health()
	if dead or health >= maximum:
		return
	var before := health
	health = mini(maximum, health + amount)
	Fx.text(self, global_position + Vector2(0, -30), "+%d" % (health - before),
			Color(0.6, 1.0, 0.7), 18, 0.7)
	Sound.play("heal")
	health_changed.emit(health, maximum)


func _die() -> void:
	dead = true
	sprinting = false
	_attack_t = 0.0
	_buffered = 0.0
	Sound.play("death")
	died.emit()
	_death_tween = create_tween()
	_death_tween.tween_property(sprite, "rotation", PI * 0.5, 0.35) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func respawn(at: Vector2) -> void:
	if _death_tween != null:
		_death_tween.kill()
	dead = false
	global_position = at
	sprite.rotation = 0.0
	sprite.modulate.a = 1.0
	_anim_phase = 0.0
	_move_vel = Vector2.ZERO
	_knockback = Vector2.ZERO
	_last_max = Game.max_health()
	health = _last_max
	stamina = STAMINA_MAX
	exhausted = false
	_invuln = 2.0
	_dash_t = 0.0
	_dash_cd = 0.0
	_iframes = 0.0
	collision_layer = _base_layer
	collision_mask = _base_mask
	Sound.play("respawn")
	health_changed.emit(health, _last_max)


## Der Avatar trägt den Look der angelegten Rüstung (ohne Rüstung: Standard).
func _apply_skin() -> void:
	var armor := String(Game.equipped["armor"])
	if armor == _skin:
		return
	var first := _skin == "?"
	_skin = armor
	_tex_idle = _skin_texture(armor, "idle", IDLE_SHEET)
	_tex_walk = _skin_texture(armor, "walk", WALK_SHEET)
	_tex_run = _skin_texture(armor, "run", RUN_SHEET)
	_sheet = ""                                     # Bildtabelle beim nächsten Bild neu setzen
	if not first:
		_set_sheet("idle")
		Fx.burst(self, global_position + Vector2(0, -14), Items.tier_color(armor) if armor != "" else Color(1, 1, 1), 12, 0.5, 60.0)


func _skin_texture(armor: String, kind: String, fallback: String) -> Texture2D:
	var path := fallback
	if armor != "":
		var p := SKIN_PATH % [armor, kind]
		if ResourceLoader.exists(p):
			path = p
	return load(path)


func _on_stats_changed() -> void:
	_apply_skin()
	var new_max := Game.max_health()
	if new_max > _last_max:
		health += new_max - _last_max       # neues Max-Leben gibt es sofort dazu
	health = mini(health, new_max)
	_last_max = new_max
	health_changed.emit(health, new_max)


func _on_level_up(new_level: int) -> void:
	health = Game.max_health()
	health_changed.emit(health, health)
	Fx.text(self, global_position + Vector2(0, -38), "Stufe %d!" % new_level, Color(1.0, 0.86, 0.42), 28, 1.1)
	Fx.burst(self, global_position + Vector2(0, -10), Color(1.0, 0.9, 0.55), 24, 0.8, 80.0)


# --------------------------------------------------------------------- Optik
## Schritt (Fußspur und Geräusch): immer genau dann, wenn im Zyklus ein Fuß aufsetzt.
func _check_steps(prev: float, now: float, run: bool) -> void:
	var first := (1.0 / 3.0) if run else 0.25          # Phase des ersten Aufsetzens (Bild mit weit gespreizten Beinen)
	if fposmod(now - first, 0.5) < fposmod(prev - first, 0.5):
		_do_step(run)


func _do_step(run: bool) -> void:
	_step_side = -_step_side
	stepped.emit(global_position, _move_vel.normalized(), _step_side)
	_step_count += 1
	if run or _step_count % 2 == 0:                    # Gehen: jeder zweite Schritt klingt, Sprint: jeder
		Sound.play("step", 0.0, 1.12 if run else 1.0)


func _facing_row(dir: Vector2) -> int:
	if absf(dir.x) > absf(dir.y):
		return 2                                       # seitlich
	return 1 if dir.y < 0.0 else 0                     # hinten / vorn


func _set_sheet(sheet_name: String) -> void:
	if sheet_name == _sheet:
		return
	_sheet = sheet_name
	match sheet_name:
		"walk":
			sprite.texture = _tex_walk
			sprite.hframes = WALK_FRAMES
			sprite.vframes = 3
		"run":
			sprite.texture = _tex_run
			sprite.hframes = RUN_FRAMES
			sprite.vframes = 3
		_:
			sprite.texture = _tex_idle
			sprite.hframes = 3
			sprite.vframes = 1


func _animate(delta: float, moved: float) -> void:
	var attacking := _attack_t > 0.0
	var dashing := _dash_t > 0.0
	var moving := not attacking and not dashing and _move_vel.length() > MOVE_ANIM_MIN \
			and moved / maxf(delta, 0.0001) > MOVE_ANIM_MIN
	var row := _facing_row(aim)
	sprite.flip_h = row == 2 and aim.x < 0.0

	if dashing:
		if _dash_dir.dot(aim) < -0.5:                  # Schritt nach hinten: man bleibt dem Gegner zugewandt
			_set_sheet("idle")
			sprite.frame = row
		else:
			_set_sheet("run")
			sprite.frame = row * RUN_FRAMES + 1        # gestreckte Flugphase des Sprints
	elif moving:
		var run := sprinting
		_set_sheet("run" if run else "walk")
		var frames := RUN_FRAMES if run else WALK_FRAMES
		var prev := _anim_phase
		_anim_phase = fposmod(_anim_phase + moved / (RUN_CYCLE if run else WALK_CYCLE), 1.0)
		sprite.frame = row * frames + mini(int(_anim_phase * frames), frames - 1)
		_check_steps(prev, _anim_phase, run)
	else:
		_set_sheet("idle")
		sprite.frame = row
		_anim_phase = 0.0

	# Beim Laufen steckt alles in den Bildern (Federn, Neigung, Schal); nur Stehen atmet, Schlag und Dash verformen
	if moving:
		var k := minf(1.0, delta * 25.0)
		sprite.position.y = 0.0
		sprite.rotation = lerpf(sprite.rotation, 0.0, k)
		sprite.scale = sprite.scale.lerp(Vector2.ONE, k)
	else:
		sprite.position.y = lerpf(sprite.position.y, 0.0, minf(1.0, delta * 12.0))
		sprite.rotation = lerpf(sprite.rotation, 0.0, minf(1.0, delta * 12.0))
		var breathe := sin(_time * 2.2) * 0.02          # ruhiges Atmen
		sprite.scale = Vector2(1.0 - breathe, 1.0 + breathe)
	if attacking and _attack_t > _attack_total * 0.5:
		sprite.scale = Vector2(1.1, 0.92)               # kurz zusammenducken beim Schlag
	if dashing:                                         # gestreckt und geneigt im Ausweichschritt
		sprite.scale = Vector2(1.15, 0.88)
		sprite.rotation = _dash_dir.x * 0.25
