extends Node
## Test: Dash gegen die Boss-Angriffe – Aufruf: godot --headless --fixed-fps 60 --path . res://tests/dash_boss_test.tscn
var arena: Node
var player: Player
var boss: Boss
var fails := 0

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

func reset_boss() -> void:
	boss.bs = Boss.BS.WALK
	boss._cd = 999.0
	boss.global_position = Vector2(380, 230)
	boss._face = Vector2.DOWN
	player._invuln = 0.0
	player._dash_cd = 0.0
	player.health = Game.max_health()

func _ready() -> void:
	arena = load("res://scenes/arena.tscn").instantiate()
	add_child(arena)
	await frames(5)
	player = arena.player
	boss = arena.boss
	boss.wake()
	await secs(2.2)
	await run()
	print("== ERGEBNIS: ", "ALLES OK" if fails == 0 else "%d FEHLER" % fails)
	get_tree().quit(1 if fails > 0 else 0)

func run() -> void:
	print("-- Pranken-Hieb")
	await secs(0.5)
	reset_boss()
	var spot := boss.global_position + Vector2(0, 38)
	player.global_position = spot
	boss._start_swipe()
	var hp0 := player.health
	for i in 150:
		player.global_position = spot
		await get_tree().physics_frame
		if boss.bs == Boss.BS.RECOVER:
			break
	check(player.health < hp0, "Kontrolle: ohne Ausweichen trifft der Hieb (%d -> %d)" % [hp0, player.health])
	await secs(1.2)
	reset_boss()
	player.global_position = spot
	boss._start_swipe()
	hp0 = player.health
	var dashed := false
	for i in 150:
		if not dashed:
			player.global_position = spot
		await get_tree().physics_frame
		if not dashed and boss._t < 0.2:                      # kurz vor dem Zuschlagen seitwärts weg
			dashed = true
			Input.action_press("move_right")
			press_dash()
		if boss.bs == Boss.BS.RECOVER:
			break
	Input.action_release("move_right")
	check(dashed and player.health == hp0, "mit Dash seitwärts: kein Schaden (%d)" % player.health)
	check(player.global_position.distance_to(spot) > 50.0, "dabei %.0f px weggekommen" % player.global_position.distance_to(spot))
	await secs(1.5)

	print("-- Sprung")
	reset_boss()
	var P := Vector2(380, 390)
	player.global_position = P
	boss._start_slam()
	hp0 = player.health
	dashed = false
	for i in 220:
		if not dashed:
			player.global_position = P
		await get_tree().physics_frame
		if not dashed and boss.bs == Boss.BS.SLAM_AIR:       # Boss springt: jetzt raus aus dem Kreis
			dashed = true
			Input.action_press("move_left")
			press_dash()
		if boss.bs == Boss.BS.RECOVER:
			break
	Input.action_release("move_left")
	check(dashed and boss.global_position.distance_to(P) < 25.0, "Boss landet im Kreis")
	check(player.health == hp0 and player.global_position.distance_to(boss.global_position) > Boss.SLAM_RADIUS + 6.0, "Spieler ist rechtzeitig draußen, kein Schaden (%.0f px entfernt)" % player.global_position.distance_to(boss.global_position))
	await secs(1.2)

	print("-- Eissplitter")
	reset_boss()
	player.global_position = boss.global_position + Vector2(0, 60)
	boss._start_shards()
	await secs(0.9)
	var shard: Projectile = null
	for n in get_tree().get_nodes_in_group("projectiles"):
		var pr := n as Projectile
		if shard == null or pr.global_position.distance_to(player.global_position) < shard.global_position.distance_to(player.global_position):
			shard = pr
	hp0 = player.health
	shard.global_position = player.global_position + Vector2(10, 0)
	press_dash()
	await secs(0.25)
	check(player.health == hp0, "Dash durch einen Eissplitter: kein Schaden")
