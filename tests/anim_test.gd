extends Node
## Test: Steh-, Geh- und Sprintbilder der Spielfigur (Auswahl, Zyklus, Schritte, Sonderfälle)
## Aufruf: godot --headless --fixed-fps 60 --path . res://tests/anim_test.tscn
var main: Node
var player: Player
var fails := 0
var steps := 0

func check(cond: bool, msg: String) -> void:
	print("  ", "PASS" if cond else "FAIL", "  ", msg)
	if not cond:
		fails += 1

func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func secs(s: float) -> void:
	await frames(int(s * 60.0))

func press_dash() -> void:
	var ev := InputEventAction.new()
	ev.action = "dash"
	ev.pressed = true
	Input.parse_input_event(ev)

## Sucht eine Stelle, von der aus man `length` Pixel in `dir` frei laufen kann.
func find_free(dir: Vector2, length: float) -> Vector2:
	var y: float = main.FIRE_POS.y - 160.0
	while y < main.FIRE_POS.y + 300.0:
		var x: float = main.FIRE_POS.x - 300.0
		while x < main.FIRE_POS.x + 700.0:
			var p := Vector2(x, y)
			if not player.test_move(Transform2D(0.0, p), dir * length):
				return p
			x += 40.0
		y += 40.0
	return Vector2(-1, -1)

func start_at(p: Vector2) -> void:
	player.global_position = p
	player._move_vel = Vector2.ZERO
	player._knockback = Vector2.ZERO
	player._invuln = 0.0
	player._dash_cd = 0.0
	player.stamina = Player.STAMINA_MAX
	player.exhausted = false
	await frames(4)

func bottom_row(img: Image) -> int:
	for y in range(img.get_height() - 1, -1, -1):
		for x in img.get_width():
			if img.get_pixel(x, y).a > 0.5:
				return y
	return -1

func _ready() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	player = main.player
	await frames(5)
	main._spawn_t = 99999.0
	for n in get_tree().get_nodes_in_group("enemies"):
		n.queue_free()
	await frames(2)
	player.stepped.connect(func(_p, _d, _s): steps += 1)
	await run()
	print("== ERGEBNIS: ", "ALLES OK" if fails == 0 else "%d FEHLER" % fails)
	get_tree().quit(1 if fails > 0 else 0)

func run() -> void:
	print("-- Bilder")
	var idle_img: Image = (load("res://art/player.png") as Texture2D).get_image()
	var ground := bottom_row(idle_img.get_region(Rect2i(0, 0, 24, 32)))
	for spec in [["res://art/player_walk.png", 4], ["res://art/player_run.png", 6]]:
		var img: Image = (load(spec[0]) as Texture2D).get_image()
		var n: int = spec[1]
		check(img.get_width() == 24 * n and img.get_height() == 96, "%s: %d Bilder in 3 Zeilen" % [String(spec[0]).get_file(), n])
		var changing := true
		var grounded := true
		var visible_all := true
		for row in 3:
			for i in n:
				var fr := img.get_region(Rect2i(24 * i, 32 * row, 24, 32))
				var nxt := img.get_region(Rect2i(24 * ((i + 1) % n), 32 * row, 24, 32))
				if fr.get_data() == nxt.get_data():
					changing = false
				if bottom_row(fr) != ground:
					grounded = false
				if fr.is_invisible():
					visible_all = false
		check(changing, "%s: jedes Bild unterscheidet sich vom nächsten" % String(spec[0]).get_file())
		check(grounded and visible_all, "%s: alle Bilder stehen auf der Grundlinie des Standbilds (Zeile %d)" % [String(spec[0]).get_file(), ground])

	print("-- Stehen")
	await start_at(find_free(Vector2.RIGHT, 200.0))
	player.aim = Vector2.DOWN
	await secs(0.4)
	check(player._sheet == "idle" and player.sprite.hframes == 3 and player.sprite.vframes == 1 and player.sprite.frame == 0, "Standbild vorn")
	check(absf(player.sprite.position.y) < 0.01, "kein Hüpfen im Stand")

	print("-- Gehen in alle Richtungen")
	var dirs := [
		["move_right", Vector2.RIGHT, 2, false],
		["move_left", Vector2.LEFT, 2, true],
		["move_up", Vector2.UP, 1, false],
		["move_down", Vector2.DOWN, 0, false],
	]
	for d in dirs:
		await start_at(find_free(d[1], 120.0))
		Input.action_press(d[0])
		await secs(0.4)
		var row := int(player.sprite.frame / Player.WALK_FRAMES)
		check(player._sheet == "walk" and player.sprite.hframes == 4 and player.sprite.vframes == 3, "%s: Gehbilder" % d[0])
		check(row == d[2] and player.sprite.flip_h == d[3], "%s: Zeile %d, gespiegelt: %s" % [d[0], row, str(player.sprite.flip_h)])
		check(absf(player.sprite.position.y) < 0.01 and absf(player.sprite.rotation) < 0.02 and player.sprite.scale.is_equal_approx(Vector2.ONE), "%s: keine Zusatz-Verformung beim Gehen" % d[0])
		Input.action_release(d[0])
		await secs(0.5)
	check(player._sheet == "idle", "nach dem Loslassen wieder Standbild")

	print("-- Zyklus und Schritte")
	var p0 := find_free(Vector2.RIGHT, 260.0)
	await start_at(p0)
	steps = 0
	var cols := {}
	Input.action_press("move_right")
	await frames(10)
	var start_x := player.global_position.x
	steps = 0
	for i in 70:
		await get_tree().physics_frame
		cols[player.sprite.frame % Player.WALK_FRAMES] = true
	var dist := player.global_position.x - start_x
	Input.action_release("move_right")
	check(cols.size() == Player.WALK_FRAMES, "Gehen zeigt alle %d Bilder des Zyklus" % Player.WALK_FRAMES)
	var expect := dist / (Player.WALK_CYCLE / 2.0)
	check(absf(steps - expect) <= 1.5, "Schritte im Takt der Strecke: %d Schritte auf %.0f px (erwartet %.1f)" % [steps, dist, expect])
	await secs(0.5)

	await start_at(find_free(Vector2.RIGHT, 300.0))
	cols.clear()
	Input.action_press("move_right")
	Input.action_press("sprint")
	await frames(14)
	var sx := player.global_position.x
	steps = 0
	var run_ok := true
	for i in 70:
		await get_tree().physics_frame
		cols[player.sprite.frame % Player.RUN_FRAMES] = true
		if player._sheet != "run" or player.sprite.hframes != 6:
			run_ok = false
	dist = player.global_position.x - sx
	Input.action_release("sprint")
	Input.action_release("move_right")
	check(run_ok, "Sprint nutzt durchgehend die Sprintbilder (6 x 3)")
	check(cols.size() == Player.RUN_FRAMES, "Sprint zeigt alle %d Bilder des Zyklus" % Player.RUN_FRAMES)
	expect = dist / (Player.RUN_CYCLE / 2.0)
	check(absf(steps - expect) <= 1.5, "Schritte im Takt der Strecke: %d Schritte auf %.0f px (erwartet %.1f)" % [steps, dist, expect])
	await secs(0.5)

	print("-- Schritt-Zeitpunkte")
	var n0 := steps
	player._check_steps(0.20, 0.30, false)
	check(steps == n0 + 1, "Gehen: Fuß setzt bei 1/4 auf")
	player._check_steps(0.30, 0.45, false)
	check(steps == n0 + 1, "Gehen: dazwischen kein Schritt")
	player._check_steps(0.70, 0.80, false)
	check(steps == n0 + 2, "Gehen: zweiter Fuß bei 3/4")
	player._check_steps(0.95, 0.05, false)
	check(steps == n0 + 2, "Überlauf am Zyklusende löst nichts aus")
	player._check_steps(0.30, 0.40, true)
	check(steps == n0 + 3, "Sprint: Fuß setzt bei 1/3 auf (Bild 3)")
	player._check_steps(0.80, 0.90, true)
	check(steps == n0 + 4, "Sprint: zweiter Fuß bei 5/6 (Bild 6)")
	player._check_steps(0.40, 0.55, true)
	check(steps == n0 + 4, "Sprint: dazwischen kein Schritt")

	print("-- Wand: nicht auf der Stelle rennen")
	await start_at(Vector2(60, 560))
	Input.action_press("move_left")
	Input.action_press("sprint")
	await secs(1.2)
	var stuck_speed := player._move_vel.length()
	check(stuck_speed > 20.0 and player.global_position.x < 120.0, "läuft gegen die Wand/ein Hindernis (Wunschtempo %.0f)" % stuck_speed)
	check(player._sheet == "idle", "an der Wand: Standbild statt Rennen auf der Stelle")
	Input.action_release("sprint")
	Input.action_release("move_left")
	await secs(0.4)

	print("-- Schlag und Dash")
	await start_at(find_free(Vector2.RIGHT, 220.0))
	Input.action_press("move_right")
	await secs(0.3)
	player._begin_attack()
	await frames(4)
	check(player._sheet == "idle" and player.sprite.frame == 2, "beim Schlagen: Standbild (seitlich)")
	await secs(0.5)
	Input.action_press("sprint")
	await secs(0.3)
	check(player._sheet == "run", "Sprint läuft wieder an")
	press_dash()
	await frames(3)
	check(player._dash_t > 0.0 and player._sheet == "run" and player.sprite.frame == 2 * Player.RUN_FRAMES + 1, "Dash vorwärts: gestreckte Flugphase des Sprints")
	var ghost_ok := false
	for c in player.get_parent().get_children():
		if c is Sprite2D and c != player.sprite and (c as Sprite2D).vframes == 3 and (c as Sprite2D).hframes == Player.RUN_FRAMES:
			ghost_ok = true
	check(ghost_ok, "Nachbild übernimmt Bildtabelle und Zeile")
	Input.action_release("sprint")
	Input.action_release("move_right")
	await secs(1.2)
	check(player._sheet == "idle" and absf(player.sprite.rotation) < 0.02, "nach dem Dash wieder Standbild, gerade")
	player.aim = Vector2.RIGHT
	press_dash()
	await frames(3)
	check(player._dash_t > 0.0 and player._sheet == "idle" and player.sprite.frame == 2, "Schritt nach hinten: bleibt zugewandt (Standbild)")
	await secs(0.8)

	print("-- Respawn")
	player.aim = Vector2.UP
	Input.action_press("move_up")
	await secs(0.3)
	Input.action_release("move_up")
	player.respawn(main.FIRE_POS + Vector2(0, 62))
	check(player._anim_phase == 0.0, "Zyklus beginnt nach dem Aufwachen von vorn")
