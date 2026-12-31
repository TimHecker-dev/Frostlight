extends Node
## Test: Gebietswechsel Wald <-> Frosthöhle – Aufruf: godot --headless --fixed-fps 60 --path . res://tests/area_test.tscn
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

func scene() -> Node:
	return get_tree().current_scene

func _ready() -> void:
	var m: Node = load(Scenes.MAIN).instantiate()
	get_tree().root.add_child.call_deferred(m)
	await frames(3)
	get_tree().current_scene = m
	await frames(5)
	await run()
	print("== ERGEBNIS: ", "ALLES OK" if fails == 0 else "%d FEHLER" % fails)
	get_tree().quit(1 if fails > 0 else 0)

func run() -> void:
	var main: Node = scene()
	print("-- Wald: Höhleneingang und Weg")
	var cave: Portal = null
	for n in main.entities.get_children():
		if n is Portal:
			cave = n
	check(cave != null and cave.target_scene == Scenes.ARENA and cave.position.distance_to(main.CAVE_POS) < 1.0, "Höhleneingang im Norden")
	var seen := TestNav.flood(main.player, main.FIRE_POS + Vector2(0, 62), main.MAP_SIZE)
	var near_cave := TestNav.nearest(seen, main.CAVE_POS + Vector2(0, 28))
	check(near_cave < 30.0, "Höhleneingang ist vom Lagerfeuer aus zu Fuß erreichbar (%.0f px)" % near_cave)
	var lanes := 0
	for dx in [-30.0, 0.0, 30.0]:
		var q := Vector2(main.CAVE_POS.x + dx, main.CAVE_POS.y + 60.0)
		if not main.player.test_move(Transform2D(0.0, q), Vector2(0, 1)):
			lanes += 1
	check(lanes == 3, "Platz vor der Höhle frei (%d/3 Bahnen)" % lanes)

	print("-- Hinweis und Eintreten")
	main.player.health = 33
	main.player.global_position = main.CAVE_POS + Vector2(0, 22)
	await secs(0.4)
	check(main.ui.prompt_label.visible and "Frosthöhle" in main.ui.prompt_label.text, "Hinweis erscheint")
	main.player.global_position = main.CAVE_POS + Vector2(0, 120)
	await secs(0.3)
	check(not main.ui.prompt_label.visible, "Hinweis verschwindet beim Weggehen")
	main.player.global_position = main.CAVE_POS + Vector2(0, 22)
	await secs(0.3)
	Input.action_press("interact")
	await frames(3)
	Input.action_release("interact")
	check(Scenes.busy, "E startet den Wechsel")
	await secs(2.6)
	check(not Scenes.busy and scene().name == "Arena", "in der Frosthöhle (%s)" % scene().name)
	var arena: Node = scene()
	check(arena.player.health == 33, "Leben wird mitgenommen (%d)" % arena.player.health)
	check(arena.player.global_position.distance_to(arena.START_POS) < 5.0 and Sound._boss_target == 0.0, "Start am Südeingang, ruhige Musik")

	print("-- Zurück in den Wald")
	arena.player.global_position = arena.PORTAL_POS + Vector2(0, -18)
	await secs(0.4)
	check(arena.ui.prompt_label.visible, "Hinweis am Ausgang")
	Input.action_press("interact")
	await frames(3)
	Input.action_release("interact")
	await secs(2.6)
	main = scene()
	check(main.name == "Main" and main.player.global_position.distance_to(main.CAVE_POS + Vector2(0, 56)) < 12.0, "wieder im Wald, vor dem Eingang")
	check(main.player.health == 33, "Leben geblieben (%d)" % main.player.health)

	print("-- Tod in der Höhle")
	Scenes.change_area(Scenes.ARENA)
	await secs(2.6)
	arena = scene()
	arena.player.take_hit(9999, arena.player.global_position + Vector2(5, 0))
	await secs(1.6)
	check(arena.ui.death_dim.visible, "Tod-Bildschirm")
	arena.ui.respawn_button.pressed.emit()
	await secs(2.6)
	main = scene()
	check(main.name == "Main" and main.player.global_position.distance_to(main.FIRE_POS + Vector2(0, 62)) < 12.0, "wacht am Lagerfeuer auf")
	check(main.player.health == Game.max_health(), "mit vollem Leben (%d)" % main.player.health)

	print("-- Neustart aus der Höhle")
	Game.add_xp(100)
	Game.boss_defeated = true
	Scenes.change_area(Scenes.ARENA)
	await secs(2.6)
	arena = scene()
	check(arena.boss.bs == Boss.BS.DEAD, "besiegter Boss schläft friedlich")
	arena.ui._restart()
	await secs(2.6)
	main = scene()
	check(main.name == "Main" and Game.level == 1 and not Game.boss_defeated, "Neustart: Wald, Stufe %d, Boss wieder da" % Game.level)
	check(not get_tree().paused and Engine.time_scale == 1.0, "nicht pausiert")
