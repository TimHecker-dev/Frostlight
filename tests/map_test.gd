extends Node
## Test: die große Karte (Größe, Dorf, Vielfalt, Erreichbarkeit, Schutzzonen, Wiederholbarkeit)
## Aufruf: godot --headless --fixed-fps 60 --path . res://tests/map_test.tscn
var main: Node
var player: Player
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

func tex_name(n: Node) -> String:
	var sp: Sprite2D = null
	if n is Sprite2D:
		sp = n
	elif n.has_node("Sprite"):
		sp = n.get_node("Sprite") as Sprite2D
	if sp == null or sp.texture == null:
		return ""
	return sp.texture.resource_path.get_file().get_basename()

func count_by_name(root: Node) -> Dictionary:
	var counts := {}
	for n in root.get_children():
		if n is CharacterBody2D or n is Chest or n is Portal:
			continue
		var k := tex_name(n)
		if k != "":
			counts[k] = int(counts.get(k, 0)) + 1
	return counts

func _ready() -> void:
	Game.new_game()
	var t0 := Time.get_ticks_msec()
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	var build_ms := Time.get_ticks_msec() - t0
	player = main.player
	await frames(5)
	main._spawn_t = 99999.0
	for n in get_tree().get_nodes_in_group("enemies"):
		n.queue_free()
	await frames(2)
	await run_size(build_ms)
	await run_village()
	await run_variety()
	await run_nav()
	await run_safe()
	await run_repeat()
	Game.new_game()
	print("== ERGEBNIS: ", "ALLES OK" if fails == 0 else "%d FEHLER" % fails)
	get_tree().quit(1 if fails > 0 else 0)

func run_size(build_ms: int) -> void:
	print("-- Größe und Aufbau")
	var area: float = main.MAP_SIZE.x * main.MAP_SIZE.y
	var old_area := 1600.0 * 1120.0
	check(area >= 4.0 * old_area, "Karte %dx%d ist %.1f-mal so groß wie die erste (mindestens 4)" % [main.MAP_SIZE.x, main.MAP_SIZE.y, area / old_area])
	check(main.ground.region_rect.size == main.MAP_SIZE, "Boden deckt die ganze Karte")
	check(player.camera.limit_right >= int(main.MAP_SIZE.x) - 1 and player.camera.limit_bottom >= int(main.MAP_SIZE.y) - 1, "Kamera kennt die neue Kartengröße")
	var total := 0
	var stack: Array = [main]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		total += 1
		stack.append_array(n.get_children())
	check(build_ms < 4000, "Aufbau dauert %d ms" % build_ms)
	check(total < 20000, "%d Knoten insgesamt" % total)
	var outside := 0
	for n in main.entities.get_children():
		if n is Node2D and not (n is CharacterBody2D):
			var p := (n as Node2D).position
			if p.x < 0.0 or p.y < 0.0 or p.x > main.MAP_SIZE.x or p.y > main.MAP_SIZE.y:
				outside += 1
	check(outside == 0, "kein Objekt liegt außerhalb der Karte")

func run_village() -> void:
	print("-- Dorf")
	var counts := count_by_name(main.entities)
	var houses := 0
	for k in ["house_cabin", "house_small", "house_shop", "house_barn"]:
		houses += int(counts.get(k, 0))
	check(houses >= 5 and houses <= 6, "%d Holzhäuser (5 bis 6 gewünscht)" % houses)
	check(int(counts.get("house_shop", 0)) == 1 and int(counts.get("house_barn", 0)) == 1, "ein Händler-Haus und eine Scheune")
	check(int(counts.get("well", 0)) == 1 and int(counts.get("stall", 0)) >= 1 and int(counts.get("snowman", 0)) >= 2, "Brunnen, Marktstand und Schneemänner")
	check(int(counts.get("lantern_post", 0)) >= 14, "Laternen (%d)" % int(counts.get("lantern_post", 0)))
	var crops := get_tree().get_nodes_in_group("crops")
	var kinds := {}
	for c in crops:
		kinds[String(c.get_meta("crop", ""))] = true
	check(crops.size() == 72 and kinds.size() == 3 and kinds.has("cabbage") and kinds.has("pumpkin") and kinds.has("carrot"), "drei Felder mit Kohl, Kürbis und Möhren (%d Pflanzen)" % crops.size())
	check(int(counts.get("fence_h", 0)) + int(counts.get("fence_v", 0)) >= 50, "Zäune um die Felder (%d Stück)" % (int(counts.get("fence_h", 0)) + int(counts.get("fence_v", 0))))
	check(int(counts.get("scarecrow", 0)) == 1, "eine Vogelscheuche")
	var fires := get_tree().get_nodes_in_group("campfire")
	var village_fire := false
	for f in fires:
		if (f as Node2D).global_position.distance_to(WorldLayout.VILLAGE_POS) < 2.0:
			village_fire = true
	check(village_fire and fires.size() == 3, "Dorffeuer, Lagerfeuer und Jägerfeuer (%d Feuer)" % fires.size())
	var solid := true
	for h in WorldLayout.VILLAGE_HOUSES:
		var base: Vector2 = WorldLayout.VILLAGE_POS + (h["off"] as Vector2)
		if not player.test_move(Transform2D(0.0, base + Vector2(0, 34)), Vector2(0, -26)):
			solid = false
	check(solid, "man läuft nicht durch die Häuser")
	player.health = 10
	player.global_position = WorldLayout.VILLAGE_POS + Vector2(0, 44)
	await secs(1.8)
	check(player.health > 10, "am Dorffeuer heilt man sich (%d)" % player.health)
	player.health = Game.max_health()

func run_variety() -> void:
	print("-- Vielfalt")
	var counts := count_by_name(main.entities)
	check(counts.size() >= 30, "%d verschiedene Arten von Dingen" % counts.size())
	var pines := int(counts.get("tree_a", 0)) + int(counts.get("tree_b", 0)) + int(counts.get("tree_c", 0))
	var birches := int(counts.get("tree_birch_a", 0)) + int(counts.get("tree_birch_b", 0))
	var dead := int(counts.get("tree_dead", 0))
	check(pines >= 600 and birches >= 200 and dead >= 60, "Kiefern %d, Birken %d, tote Bäume %d" % [pines, birches, dead])
	var rocks := int(counts.get("rock", 0)) + int(counts.get("boulder_a", 0)) + int(counts.get("boulder_b", 0))
	check(rocks >= 100, "Felsen und Findlinge: %d" % rocks)
	check(int(counts.get("bush", 0)) + int(counts.get("bush_berry", 0)) >= 100, "Büsche, auch mit Beeren")
	check(int(counts.get("log", 0)) >= 12 and int(counts.get("stump", 0)) >= 25, "Baumstämme und Stümpfe")
	var crystals := int(counts.get("crystal_a", 0)) + int(counts.get("crystal_b", 0)) + int(counts.get("ice_rock", 0))
	check(crystals >= 20, "Eiskristalle (%d)" % crystals)
	check(int(counts.get("reeds", 0)) >= 30 and int(counts.get("mushroom", 0)) >= 20, "Schilf und Pilze")
	check(int(counts.get("tent_a", 0)) + int(counts.get("tent_b", 0)) == 2 and int(counts.get("standing_stone", 0)) == 6 and int(counts.get("arch", 0)) == 1, "Lager mit Zelten, Ruinen mit Stehsteinen und Bogen")
	check(int(counts.get("fishing_hut", 0)) == 1 and int(counts.get("ice_hole", 0)) >= 4, "Fischerhütte und Eislöcher")
	# Gebiete haben ihren eigenen Charakter
	var near_grove := {"birch": 0, "trees": 0}
	var near_frost := 0
	var near_lake_reeds := 0
	for n in main.entities.get_children():
		if n is CharacterBody2D or not (n is Node2D):
			continue
		var k := tex_name(n)
		var p := (n as Node2D).position
		if p.distance_to(WorldLayout.BIRCH_POS) < 560.0:
			if k.begins_with("tree_birch"):
				near_grove["birch"] += 1
			if k.begins_with("tree_"):
				near_grove["trees"] += 1
		if p.y < 760.0 and absf(p.x - WorldLayout.CAVE_POS.x) < 520.0 and (k == "tree_dead" or k.begins_with("crystal") or k == "ice_rock"):
			near_frost += 1
		if k == "reeds" and (p - WorldLayout.LAKE_POS).length() < 460.0:
			near_lake_reeds += 1
	var share: float = float(near_grove["birch"]) / maxf(1.0, float(near_grove["trees"]))
	check(near_grove["birch"] >= 40 and share >= 0.35, "Birkenhain: %d Birken (%.0f %% der Bäume dort)" % [near_grove["birch"], share * 100.0])
	check(near_frost >= 25, "Frostzone im Norden: %d tote Bäume und Kristalle" % near_frost)
	check(near_lake_reeds >= 15, "Schilf am Eissee (%d)" % near_lake_reeds)
	# Der Wald ist nicht überall gleich dicht: Dickicht und offene Flächen
	var chunks := {}
	for n in main.entities.get_children():
		var k := tex_name(n)
		if k.begins_with("tree_"):
			var p := (n as Node2D).position
			var key := Vector2i(int(p.x / 600.0), int(p.y / 630.0))
			chunks[key] = int(chunks.get(key, 0)) + 1
	var vals := []
	for cx in 6:
		for cy in 4:
			vals.append(int(chunks.get(Vector2i(cx, cy), 0)))
	var mean := 0.0
	for v in vals:
		mean += float(v)
	mean /= vals.size()
	var variance := 0.0
	for v in vals:
		variance += (float(v) - mean) * (float(v) - mean)
	var cv := sqrt(variance / vals.size()) / mean
	check(cv > 0.3, "Baumdichte schwankt von Gebiet zu Gebiet (Streuung %.2f)" % cv)

func run_nav() -> void:
	print("-- Wege und Erreichbarkeit")
	var t0 := Time.get_ticks_msec()
	var seen := TestNav.flood(player, main.FIRE_POS + Vector2(0, 62), main.MAP_SIZE)
	var total_cells := int(main.MAP_SIZE.x / 20.0) * int(main.MAP_SIZE.y / 20.0)
	check(float(seen.size()) / total_cells > 0.6, "%d %% der Karte sind zu Fuß erreichbar (Suche %d ms)" % [int(100.0 * seen.size() / total_cells), Time.get_ticks_msec() - t0])
	var L := WorldLayout
	var targets := {
		"Höhleneingang": L.CAVE_POS + Vector2(0, 30),
		"Dorffeuer": L.VILLAGE_POS + Vector2(0, 40),
		"Dorfplatz Nord": L.VILLAGE_POS + Vector2(0, -60),
		"Jägerfeuer": L.CAMP_POS + Vector2(0, 40),
		"Runenstein": L.RUINS_POS + Vector2(0, 50),
		"Ruinen-Eingang": L.RUINS_POS + Vector2(0, -150),
		"Seeufer": L.LAKE_POS + Vector2(0, 250),
		"Mitte des Eissees": L.LAKE_POS + Vector2(-210, 150),
		"Teich": L.POND_POS + Vector2(0, 130),
		"Birkenhain": L.BIRCH_POS + Vector2(0, 40),
		"Schneefeld": L.SNOWFIELD_POS + Vector2(0, 100),
		"Kohlfeld": L.VILLAGE_POS + Vector2(-222, 388),
		"Kürbisfeld": L.VILLAGE_POS + Vector2(10, 400),
		"Möhrenfeld": L.VILLAGE_POS + Vector2(240, 380),
	}
	for name in targets:
		var d := TestNav.nearest(seen, targets[name])
		check(d < 35.0, "%s erreichbar (%.0f px)" % [name, d])
	for s in L.SIGNS:
		var d := TestNav.nearest(seen, (s["pos"] as Vector2) + Vector2(0, 24))
		check(d < 35.0, "Wegweiser %s erreichbar" % str(s["lines"][0]))
	var blocked_on_trail := 0
	var blocked_list := []
	var samples := 0
	for t in L.TRAILS:
		var pts: Array = t["pts"]
		for i in pts.size() - 1:
			var a: Vector2 = pts[i]
			var b: Vector2 = pts[i + 1]
			var steps := int(a.distance_to(b) / 40.0)
			for k in steps:
				var p := a.lerp(b, float(k) / maxf(1.0, steps))
				samples += 1
				if player.test_move(Transform2D(0.0, p), Vector2(1, 0)):
					blocked_on_trail += 1
					blocked_list.append("%s %d,%d" % [t["name"], p.x, p.y])
	check(samples > 100 and blocked_on_trail == 0, "alle %d Wegpunkte sind frei (blockiert: %d %s)" % [samples, blocked_on_trail, str(blocked_list)])

func run_safe() -> void:
	print("-- Schutzzonen")
	var zones := get_tree().get_nodes_in_group("safe_zones")
	check(zones.size() == 2, "Dorf und Jägerlager sind Schutzzonen")
	player.global_position = WorldLayout.VILLAGE_SAFE_CENTER + Vector2(0, WorldLayout.VILLAGE_SAFE_RADIUS - 10.0)    # am Rand des Dorfes: der Ring um den Spieler liegt teils draußen
	await frames(3)
	var bad := 0
	for i in 60:
		main._spawn_enemy(150.0)
	for e in get_tree().get_nodes_in_group("enemies"):
		var p := (e as Node2D).global_position
		if p.distance_to(WorldLayout.VILLAGE_SAFE_CENTER) < WorldLayout.VILLAGE_SAFE_RADIUS or p.distance_to(WorldLayout.CAMP_POS) < WorldLayout.CAMP_SAFE_RADIUS or p.distance_to(main.FIRE_POS) < main.FIRE_SAFE_RADIUS:
			bad += 1
	check(get_tree().get_nodes_in_group("enemies").size() > 20 and bad == 0, "von %d neuen Gegnern taucht keiner in einer Schutzzone auf" % get_tree().get_nodes_in_group("enemies").size())
	for n in get_tree().get_nodes_in_group("enemies"):
		n.queue_free()
	await frames(3)
	# Ein Gegner im Dorf greift nicht an und wird hinausgedrängt
	player._invuln = 0.0
	player.health = Game.max_health()
	player.global_position = WorldLayout.VILLAGE_POS + Vector2(0, 60)
	var e: Enemy = load("res://scenes/enemy.tscn").instantiate()
	e.position = WorldLayout.VILLAGE_POS + Vector2(-110, 70)
	main.entities.add_child(e)
	e.setup("blob", 1, player, main.FIRE_POS, main.FIRE_SAFE_RADIUS)
	e.state = Enemy.State.CHASE
	var d0 := e.global_position.distance_to(WorldLayout.VILLAGE_SAFE_CENTER)
	var hp0 := player.health
	var attacked := false
	for i in 300:
		await get_tree().physics_frame
		if e.state == Enemy.State.WINDUP or e.state == Enemy.State.LUNGE:
			attacked = true
	check(not attacked and player.health == hp0, "Gegner im Dorf greift nicht an (Leben %d)" % player.health)
	check(e.global_position.distance_to(WorldLayout.VILLAGE_SAFE_CENTER) > d0, "und wird aus dem Dorf hinausgedrängt (%.0f -> %.0f px)" % [d0, e.global_position.distance_to(WorldLayout.VILLAGE_SAFE_CENTER)])
	e.queue_free()

func run_repeat() -> void:
	print("-- Die Welt ist bei jedem Start gleich")
	var sig1 := signature(main)
	var second: Node = load("res://scenes/main.tscn").instantiate()
	add_child(second)
	await frames(2)
	var sig2 := signature(second)
	check(sig1 == sig2 and sig1[0] > 2000, "gleiche Welt beim zweiten Aufbau (%d Dinge, Prüfsumme %.0f)" % [sig2[0], sig2[1]])
	second.queue_free()

func signature(root: Node) -> Array:
	var count := 0
	var sum := 0.0
	for n in root.entities.get_children():
		if n is StaticBody2D or n is Sprite2D:
			count += 1
			sum += (n as Node2D).position.x * 3.0 + (n as Node2D).position.y * 7.0
	return [count, snappedf(sum, 0.01)]
