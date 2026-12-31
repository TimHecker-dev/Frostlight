extends Node
## Test: kompletter Bosskampf – Aufruf: godot --headless --fixed-fps 60 --path . res://tests/boss_test.tscn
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

func load_arena() -> void:
	arena = load("res://scenes/arena.tscn").instantiate()
	add_child(arena)
	await frames(5)
	player = arena.player
	boss = arena.boss

func clear_projectiles() -> void:
	for n in get_tree().get_nodes_in_group("projectiles"):
		n.queue_free()
	await frames(2)

func _ready() -> void:
	await load_arena()
	await run()
	print("== ERGEBNIS: ", "ALLES OK" if fails == 0 else "%d FEHLER" % fails)
	get_tree().quit(1 if fails > 0 else 0)

func run() -> void:
	print("-- Start")
	check(boss.bs == Boss.BS.SLEEP and not boss.is_hostile() and not boss.is_dead(), "Boss schläft")
	check(boss.is_in_group("enemies") and arena.portal.enabled, "Boss ist Gegner, Ausgang offen")
	check(player.global_position.distance_to(arena.START_POS) < 5.0, "Start am Südeingang")
	await secs(1.0)
	check(boss.bs == Boss.BS.SLEEP, "schläft weiter, solange man Abstand hält")

	print("-- Aufwachen")
	player.global_position = boss.global_position + Vector2(0, 100)
	await secs(0.3)
	check(boss.bs == Boss.BS.WAKING and boss.is_hostile(), "wacht auf, wenn man nah kommt")
	check(arena.ui.boss_box.visible and not arena.portal.enabled and Sound._boss_target == 1.0, "Lebensleiste, Ausgang zu, Kampfmusik")
	var hb := boss.health
	boss.take_hit(10, Vector2.ZERO)
	check(boss.health == hb, "beim Aufwachen unverwundbar")
	await secs(1.9)
	check(boss.bs == Boss.BS.WALK, "steht auf und geht los")
	check(player.camera.zoom.x < 2.6, "Kamera zoomt heraus (%.2f)" % player.camera.zoom.x)

	print("-- Pranken-Hieb")
	boss._cd = 999.0
	boss._face = Vector2.DOWN
	player.health = Game.max_health()
	player._invuln = 0.0
	player.global_position = boss.global_position + Vector2(0, 38)
	boss._start_swipe()
	check(boss.bs == Boss.BS.SWIPE_WIND, "holt aus (Warnung)")
	var hp0 := player.health
	for i in 150:
		player.global_position = boss.global_position + Vector2(0, 38)
		await get_tree().physics_frame
		if boss.bs == Boss.BS.RECOVER:
			break
	check(player.health < hp0, "trifft im Kegel (%d -> %d)" % [hp0, player.health])
	await secs(1.0)
	boss._cd = 999.0
	player._invuln = 0.0
	hp0 = player.health
	boss._face = Vector2.DOWN
	boss._start_swipe()
	for i in 150:
		player.global_position = boss.global_position + Vector2(0, -110)
		await get_tree().physics_frame
		if boss.bs == Boss.BS.RECOVER:
			break
	check(player.health == hp0, "kein Schaden, wenn man weit genug weg ist")

	print("-- Sprung")
	await secs(1.0)
	boss._cd = 999.0
	player._invuln = 0.0
	player.health = Game.max_health()
	hp0 = player.health
	var P := Vector2(380, 380)
	player.global_position = P
	boss.global_position = Vector2(380, 230)
	boss._start_slam()
	var air := false
	var immune := false
	for i in 220:
		player.global_position = P
		await get_tree().physics_frame
		if boss.bs == Boss.BS.SLAM_AIR and not air:
			air = true
			var h0 := boss.health
			boss.take_hit(10, Vector2.ZERO)
			immune = boss.health == h0
		if boss.bs == Boss.BS.RECOVER:
			break
	check(air and immune, "springt, in der Luft unverwundbar")
	check(boss.global_position.distance_to(P) < 20.0, "landet im Kreis (%.0f px daneben)" % boss.global_position.distance_to(P))
	check(player.health < hp0, "Landung trifft (%d -> %d)" % [hp0, player.health])
	var h1 := boss.health
	boss.take_hit(10, Vector2.ZERO)
	check(boss.health == h1 - 10, "nach der Landung verwundbar")

	print("-- Eissplitter")
	await secs(1.5)
	boss._cd = 999.0
	boss.global_position = Vector2(380, 220)
	boss._start_shards()
	await secs(1.0)
	var shards := get_tree().get_nodes_in_group("projectiles")
	var okk := true
	for s in shards:
		if (s as Projectile).kind != "shard" or (s as Projectile).swattable:
			okk = false
	check(shards.size() == Boss.SHARDS_PER_WAVE and okk, "Splitterring: %d, nicht wegschlagbar" % shards.size())
	await clear_projectiles()

	print("-- Wut-Phase")
	await secs(1.0)
	boss._cd = 999.0
	var before := get_tree().get_nodes_in_group("enemies").size()
	boss.health = boss.max_health / 2 + 2
	boss.hp = boss.health
	boss.take_hit(5, Vector2.ZERO)
	await frames(2)
	check(boss.phase == 2 and boss.bs == Boss.BS.ROAR, "wird wütend")
	check(Sound._rage_target == 1.0, "Wut-Ebene der Musik")
	check(get_tree().get_nodes_in_group("enemies").size() == before + 2, "zwei Frostblobs kommen dazu")
	await secs(1.8)
	check(boss.bs == Boss.BS.WALK, "danach geht es weiter")
	boss._cd = 999.0
	boss._start_shards()
	await secs(1.0)
	check(get_tree().get_nodes_in_group("projectiles").size() == Boss.SHARDS_PER_WAVE + 4, "größere Splitter-Welle (%d)" % get_tree().get_nodes_in_group("projectiles").size())
	await clear_projectiles()

	print("-- Sieg")
	await secs(1.5)
	boss._cd = 999.0
	var pts := Game.skill_points
	var lvl := Game.level
	player.health = 12
	boss.take_hit(99999, Vector2.ZERO)
	await frames(3)
	check(boss.bs == Boss.BS.DYING and Game.boss_defeated, "besiegt, Sieg gemerkt")
	check(Game.skill_points >= pts + 2 and Game.level > lvl, "Belohnung +2 Punkte, Stufenaufstieg (Stufe %d)" % Game.level)
	check(arena.portal.enabled and Sound._boss_target == 0.0 and not arena.ui.boss_box.visible, "Ausgang offen, Musik zurück, Leiste weg")
	check(get_tree().get_nodes_in_group("enemies").size() == 0 and player.health == Game.max_health(), "Frostblobs weg, Spieler voll geheilt")
	await secs(3.2)
	check(boss.bs == Boss.BS.DEAD, "Boss schläft wieder ein")
	check(absf(player.camera.zoom.x - Game.WORLD_ZOOM) < 0.05, "Kamera zoomt wieder heran (%.2f)" % player.camera.zoom.x)

	print("-- Später wiederkommen")
	arena.queue_free()
	await frames(3)
	await load_arena()
	check(boss.bs == Boss.BS.DEAD and not boss.is_in_group("enemies"), "schläft friedlich, kein Kampf")
	check(arena.portal.enabled and not arena.ui.boss_box.visible, "Ausgang offen, keine Leiste")
	player.global_position = boss.global_position + Vector2(0, 40)
	await secs(0.5)
	check(boss.bs == Boss.BS.DEAD, "wacht nicht mehr auf")

	print("-- Erster Treffer weckt ihn")
	arena.queue_free()
	await frames(3)
	Game.boss_defeated = false
	await load_arena()
	var hh := boss.health
	boss.take_hit(7, Vector2.ZERO)
	check(boss.bs == Boss.BS.WAKING and boss.health == hh - 7, "Angriff weckt ihn (und zählt)")
