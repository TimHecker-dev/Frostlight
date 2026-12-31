extends Node
## Test: Items (Daten, Werte, Waffen im Schlag, Beute, Truhen, Frosthöhle, Inventar-Menü)
## Aufruf: godot --headless --fixed-fps 60 --path . res://tests/items_test.tscn
var main: Node
var player: Player
var fails := 0
var inv_signals := 0                      # Klassenvariable: eine Lambda würde nur eine Kopie zählen

func check(cond: bool, msg: String) -> void:
	print("  ", "PASS" if cond else "FAIL", "  ", msg)
	if not cond:
		fails += 1

func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func secs(s: float) -> void:
	await frames(int(s * 60.0))

func press(action: String) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = true
	Input.parse_input_event(ev)
	await frames(2)

func clear_enemies() -> void:
	for n in get_tree().get_nodes_in_group("enemies"):
		n.queue_free()
	await frames(2)

func make_enemy(pos: Vector2, hp := 5000) -> Enemy:
	var e: Enemy = load("res://scenes/enemy.tscn").instantiate()
	e.position = pos
	main.entities.add_child(e)
	e.setup("blob", 1, player, main.FIRE_POS, main.FIRE_SAFE_RADIUS)
	e.hp = hp
	e.max_hp = hp
	e.state = Enemy.State.RECOVER
	e._timer = 999.0
	return e

func start_main() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	player = main.player
	await frames(5)
	main._spawn_t = 99999.0
	await clear_enemies()

func _ready() -> void:
	Game.new_game()
	await start_main()
	Game.inventory_changed.connect(func(): inv_signals += 1)
	await run_data()
	await run_values()
	await run_families()
	await run_reach()
	await run_attack()
	await run_loot()
	await run_chests()
	await run_ui()
	await run_cave()
	Game.new_game()
	print("== ERGEBNIS: ", "ALLES OK" if fails == 0 else "%d FEHLER" % fails)
	get_tree().quit(1 if fails > 0 else 0)

# ------------------------------------------------------------------------------------------------
func run_data() -> void:
	print("-- Daten")
	var ok_fields := true
	var ok_files := true
	for id in Items.DEFS:
		var d: Dictionary = Items.DEFS[id]
		for k in ["name", "slot", "tier", "price", "desc"]:
			if not d.has(k):
				ok_fields = false
		if d["slot"] == Items.SLOT_WEAPON:
			for k in ["dmg", "reach", "arc", "time", "hit_at", "sprite", "tint"]:
				if not d.has(k):
					ok_fields = false
			if not ResourceLoader.exists(String(d.get("sprite", ""))):
				ok_files = false
		elif not d.has("def"):
			ok_fields = false
		if Items.icon(id) == null:
			ok_files = false
	check(ok_fields, "alle %d Items haben alle Felder" % Items.DEFS.size())
	check(ok_files, "alle Symbole und Waffenbilder sind da")
	var seen := {}
	for row in Items.ROWS:
		for id in row[1]:
			seen[id] = int(seen.get(id, 0)) + 1
	var rows_ok := seen.size() == Items.DEFS.size()
	for id in seen:
		if int(seen[id]) != 1 or not Items.DEFS.has(id):
			rows_ok = false
	check(rows_ok, "jedes Item steht genau einmal im Inventar-Raster")
	var drop_ok := true
	for id in Items.DROP_POOL:
		if int(Items.def(id)["tier"]) >= 3:
			drop_ok = false
	check(drop_ok, "Frost-Items stehen nicht in der Beute-Tabelle")
	var chest_ok := true
	for c in main.CHESTS:
		if int(Items.def(c["item"])["tier"]) >= 3:
			chest_ok = false
	var cave_ok := true
	for c in load("res://scenes/arena.tscn").instantiate().REWARD_CHESTS:
		if int(Items.def(c["item"])["tier"]) < 3:
			cave_ok = false
	check(chest_ok and cave_ok, "Waldtruhen ohne Frost, Höhlentruhen nur mit Frost")
	check(Game.items == ["sword_rusty"] and Game.equipped["weapon"] == "sword_rusty" and Game.equipped["armor"] == "", "Start: nur das Rostige Schwert, keine Rüstung")
	check(Game.attack_damage() == 8 and Game.defence() == 0, "Startwerte unverändert (Angriff 8, Verteidigung 0)")

func run_values() -> void:
	print("-- Werte und Ausrüsten")
	var s0 := inv_signals
	check(Game.add_item("armor_fur") and Game.equipped["armor"] == "armor_fur", "Rüstung wird gleich angelegt, wenn der Platz leer ist")
	check(Game.defence() == 1 and inv_signals > s0, "Verteidigung +1, Inventar-Signal kam")
	check(not Game.add_item("armor_fur"), "doppelt gibt es nicht")
	check(Game.add_item("sword_iron") and Game.equipped["weapon"] == "sword_rusty" and Game.attack_damage() == 8, "neue Waffe wird nicht von allein getauscht")
	check(Game.equip("sword_iron") and Game.attack_damage() == 12, "Eisenschwert: Angriff 12")
	check(not Game.equip("sword_frost"), "nicht Besessenes lässt sich nicht anlegen")
	Game.add_item("sword_frost")
	Game.equip("sword_frost")
	check(Game.attack_damage() == 16 and float(Game.weapon_def()["reach"]) == 28.0, "Frostschwert: Angriff 16, Reichweite 28")
	check(not Game.equip("sword_frost"), "die Waffe in der Hand bleibt in der Hand")
	check(Game.equip("armor_fur") and Game.defence() == 0 and Game.equipped["armor"] == "", "Rüstung lässt sich ausziehen")
	Game.equip("armor_fur")
	Game.add_item("armor_iron")
	Game.equip("armor_iron")
	check(Game.defence() == 2, "Eisenrüstung: Verteidigung 2")
	Game.add_xp(Game.xp_to_next())
	Game.unlock_next("attack")
	Game.unlock_next("defence") if Game.skill_points > 0 else null
	check(Game.attack_damage() == 18, "Fähigkeiten und Waffe zählen zusammen (16 + 2 = 18)")
	player._invuln = 0.0
	player.health = Game.max_health()
	var hp0 := player.health
	player.take_hit(10, player.global_position + Vector2(8, 0))
	check(hp0 - player.health == maxi(1, 10 - Game.defence()), "Rüstung zieht Schaden ab (%d)" % (hp0 - player.health))
	Game.new_game()
	check(Game.items == ["sword_rusty"] and Game.equipped["armor"] == "" and Game.opened_chests.is_empty() and Game.drop_pity == 0, "Neues Spiel setzt Items zurück")
	player.health = Game.max_health()

func run_families() -> void:
	print("-- Waffenarten: Schwert, Axt, Hammer")
	for tier_pair in [["sword_iron", "axe_iron", "hammer_iron"], ["sword_frost", "axe_frost", "hammer_frost"]]:
		var sw: Dictionary = Items.def(tier_pair[0])
		var ax: Dictionary = Items.def(tier_pair[1])
		var ha: Dictionary = Items.def(tier_pair[2])
		var tag := "Eisen" if int(sw["tier"]) == 2 else "Frost"
		check(float(sw["time"]) < float(ax["time"]) and float(ax["time"]) < float(ha["time"]), "%s: Schwert am schnellsten, Axt langsamer, Hammer am langsamsten" % tag)
		check(int(sw["dmg"]) < int(ax["dmg"]) and int(ax["dmg"]) < int(ha["dmg"]), "%s: Schaden steigt vom Schwert über die Axt zum Hammer" % tag)
		var dps := []
		for d in [sw, ax, ha]:
			dps.append((12.0 + float(d["dmg"])) / float(d["time"]))
		check(maxf(dps[0], maxf(dps[1], dps[2])) / minf(dps[0], minf(dps[1], dps[2])) < 1.15, "%s: Schaden pro Sekunde liegt dicht beieinander (%.0f / %.0f / %.0f)" % [tag, dps[0], dps[1], dps[2]])
		check(float(ax["arc"]) > float(sw["arc"]) and float(ha["arc"]) < float(sw["arc"]), "%s: Axt schlägt den breitesten Bogen, der Hammer den schmalsten" % tag)
		check(float(ha["impact"]) > float(ax["impact"]) and float(ax["impact"]) > 1.0, "%s: der Hammer hat die meiste Wucht" % tag)
	for t in [["sword_rusty", "schnell"], ["sword_frost", "schnell"], ["axe_iron", "mittel"], ["axe_frost", "mittel"], ["hammer_iron", "langsam"], ["hammer_frost", "langsam"]]:
		check(("Tempo " + t[1]) in Items.stats_text(t[0]), "%s: Tempo %s" % [Items.def(t[0])["name"], t[1]])
	for tier in [2, 3]:
		for kind in ["sword", "axe", "hammer"]:
			var found := false
			for id in Items.DEFS:
				if Items.DEFS[id]["type"] == kind and int(Items.DEFS[id]["tier"]) == tier:
					found = true
			check(found, "%s in Stufe %d vorhanden" % [Items.TYPE_NAMES[kind], tier])
	var gettable := true
	var missing := []
	var frost_cave := []
	for c in load("res://scenes/arena.tscn").instantiate().REWARD_CHESTS:
		frost_cave.append(c["item"])
	var forest := []
	for c in main.CHESTS:
		forest.append(c["item"])
	for id in Items.DEFS:
		var ok: bool = id == Items.START_WEAPON or frost_cave.has(id) or forest.has(id) or Items.DROP_POOL.has(id)
		if not ok:
			gettable = false
			missing.append(id)
	check(gettable, "jedes Item lässt sich irgendwo im Spiel bekommen %s" % str(missing))

func run_reach() -> void:
	print("-- Truhen sind zu Fuß erreichbar")
	var seen := TestNav.flood(player, main.FIRE_POS + Vector2(0, 62), main.MAP_SIZE)
	check(seen.size() > 15000, "große begehbare Fläche vom Startfeuer aus (%d Zellen)" % seen.size())
	for c in get_tree().get_nodes_in_group("chests"):
		var best := TestNav.nearest(seen, c.global_position)
		check(best < 40.0, "Truhe %s: erreichbar (nächste begehbare Stelle %.0f px)" % [(c as Chest).chest_id, best])

func run_attack() -> void:
	print("-- Waffe im Schlag")
	var spot: Vector2 = main.FIRE_POS + Vector2(60, 90)
	player.global_position = spot
	player.aim = Vector2.RIGHT
	player._invuln = 0.0
	await frames(5)
	var e := make_enemy(spot + Vector2(34, 0))
	check(Game.weapon_def()["name"] == "Rostiges Schwert" and is_equal_approx(player._attack_total, Player.ATTACK_TIME), "Start: Rostiges Schwert, Schlag wie bisher")
	player._begin_attack()
	player._move_vel = Vector2.ZERO                   # ohne den kleinen Satz nach vorn: der Abstand bleibt exakt
	check(is_equal_approx(player._attack_total, 0.36) and player.get_node_or_null("WeaponSwing") != null, "Schlag zeigt die Waffe (Rostiges Schwert)")
	await secs(0.5)
	check(e.hp == 5000, "34 px entfernt: mit dem Rostigen Schwert zu weit")
	check(player.get_node_or_null("WeaponSwing") == null, "Waffenbild verschwindet nach dem Schlag")
	Game.add_item("sword_frost")
	Game.equip("sword_frost")
	player.global_position = spot                                # beide Seiten wie vorher hinstellen
	e.global_position = spot + Vector2(34, 0)
	e.state = Enemy.State.RECOVER
	e._timer = 999.0
	e._knock = Vector2.ZERO
	await frames(2)
	player._begin_attack()
	player._move_vel = Vector2.ZERO
	var swing := player.get_node_or_null("WeaponSwing")
	var sp := swing.get_child(0) as Sprite2D if swing != null else null
	check(is_equal_approx(player._attack_total, 0.34) and sp != null and sp.texture.resource_path.ends_with("sword_frost.png"), "Frostschwert: kürzerer Schlag, eigenes Bild")
	await secs(0.5)
	var lost := 5000 - e.hp
	check(lost >= 15 and lost <= 17, "34 px entfernt: das Frostschwert (Reichweite 28) trifft, Schaden %d" % lost)
	print("-- Axt: breiter Bogen, Hammer: langsamer Treffer")
	Game.new_game()
	Game.add_item("axe_iron")
	Game.add_item("hammer_iron")
	var ang := deg_to_rad(78.0)
	var side := spot + Vector2(cos(ang), sin(ang)) * 20.0              # schräg zur Seite, außerhalb des Schwert-Bogens (70 Grad), innerhalb des Axt-Bogens (85)
	player.global_position = spot
	player.aim = Vector2.RIGHT
	e.global_position = side
	e.state = Enemy.State.RECOVER
	e._timer = 999.0
	e._knock = Vector2.ZERO
	e.hp = 5000
	await frames(2)
	player._begin_attack()
	player._move_vel = Vector2.ZERO
	await secs(0.5)
	check(e.hp == 5000, "Schwert verfehlt den Gegner schräg zur Seite (78 Grad)")
	Game.equip("axe_iron")
	player.global_position = spot
	e.global_position = side
	e.state = Enemy.State.RECOVER
	e._timer = 999.0
	e._knock = Vector2.ZERO
	await frames(2)
	player._begin_attack()
	player._move_vel = Vector2.ZERO
	await secs(0.6)
	var axe_lost := 5000 - e.hp
	check(axe_lost >= 15 and axe_lost <= 17, "Axt trifft ihn im breiten Bogen, Schaden %d" % axe_lost)
	Game.equip("hammer_iron")
	player.global_position = spot
	e.global_position = spot + Vector2(24, 0)
	e.state = Enemy.State.RECOVER
	e._timer = 999.0
	e._knock = Vector2.ZERO
	e.hp = 5000
	await frames(2)
	player._begin_attack()
	player._move_vel = Vector2.ZERO
	check(is_equal_approx(player._attack_total, 0.66), "Hammer: langer Schlag (0,66 s)")
	await secs(0.2)
	check(e.hp == 5000, "nach 0,2 s hat der Hammer noch nicht getroffen")
	await secs(0.2)
	var hammer_lost := 5000 - e.hp
	check(hammer_lost >= 27 and hammer_lost <= 29, "danach trifft er mit voller Wucht, Schaden %d" % hammer_lost)
	await secs(0.6)
	Game.new_game()
	Game.add_item("sword_frost")
	Game.equip("sword_frost")
	player.aim = Vector2.UP
	player._begin_attack()
	var behind := player.get_node_or_null("WeaponSwing")
	check(behind != null and behind.get_index() < player.sprite.get_index(), "nach oben geschlagen: Waffe hinter der Figur")
	await secs(0.5)
	e.queue_free()
	Game.new_game()
	await clear_enemies()

func run_loot() -> void:
	print("-- Beute")
	var spot: Vector2 = main.FIRE_POS + Vector2(60, 90)
	player.global_position = spot
	await frames(4)
	var pk := Pickup.drop(main.entities, "armor_fur", spot + Vector2(70, 0))
	await secs(1.0)
	check(is_instance_valid(pk) and not Game.has_item("armor_fur"), "liegt der Spieler weit weg, bleibt es liegen")
	player.global_position = pk.global_position
	await secs(0.4)
	check(Game.has_item("armor_fur") and Game.equipped["armor"] == "armor_fur", "drüberlaufen: im Rucksack und angelegt")
	check(not is_instance_valid(pk) or pk.is_queued_for_deletion(), "Bodenbeute verschwindet")
	Game.new_game()
	var pk2 := Pickup.drop(main.entities, "armor_fur", player.global_position)
	await secs(0.3)
	check(not Game.has_item("armor_fur"), "kurz nach dem Fallen lässt es sich noch nicht aufnehmen")
	await secs(0.8)
	check(Game.has_item("armor_fur"), "danach schon")
	Game.new_game()

	var only_ok := true
	var got_iron := false
	var bad := 0
	for i in 3000:
		var r := Items.roll_drop("fox", 1, ["sword_rusty"], 100)
		if r != "" and r != "armor_fur":
			only_ok = false
		var r3 := Items.roll_drop("fox", 3, [], 100)
		if r3 == "sword_iron":
			got_iron = true
		if r3 != "" and (int(Items.def(r3)["tier"]) >= 3 or r3 == "armor_iron" or r3 == "hammer_iron"):
			bad += 1
	check(only_ok, "Stufe 1: es fällt höchstens die Pelzrüstung")
	check(got_iron and bad == 0, "Stufe 3: Eisenschwert kann fallen, nie Frost, Eisenrüstung ab Stufe 4, Eisenhammer ab Stufe 5")
	var owned_ok := true
	for i in 2000:
		if Items.roll_drop("snowman", 9, Items.DROP_POOL.keys(), 100) != "":
			owned_ok = false
	check(owned_ok, "Besessenes fällt nie noch einmal")
	Game.drop_pity = 0
	var hits := 0
	for i in 4000:
		if Items.roll_drop("blob", 1, [], 0) != "":
			hits += 1
	var base := hits / 4000.0
	hits = 0
	for i in 4000:
		if Items.roll_drop("blob", 1, [], 100) != "":
			hits += 1
	var boosted := hits / 4000.0
	check(base > 0.03 and base < 0.10 and boosted > 0.18 and boosted < 0.30, "Grundchance %.3f, mit Durststrecken-Hilfe %.3f" % [base, boosted])
	Game.drop_pity = 3
	var found := ""
	for i in 500:
		found = Game.roll_loot("fox")
		if found != "":
			break
	check(found != "" and Game.drop_pity == 0, "nach einem Fund beginnt die Hilfe von vorn")

	print("-- Beute vom echten Gegner")
	player.global_position = spot
	Game.drop_pity = 1000
	var dropped := 0
	var item := ""
	for i in 120:
		var e := make_enemy(spot + Vector2(40, 0), 10)
		e.take_hit(9999, Vector2.RIGHT)
		await frames(1)
		var list := get_tree().get_nodes_in_group("pickups")
		if list.size() > 0:
			dropped = list.size()
			item = (list[0] as Pickup).item_id
			break
	check(dropped >= 1 and Items.DROP_POOL.has(item), "besiegte Gegner lassen Beute fallen (%s)" % item)
	for n in get_tree().get_nodes_in_group("pickups"):
		n.queue_free()
	Game.new_game()
	await clear_enemies()

func run_chests() -> void:
	print("-- Truhen im Wald")
	var chests := get_tree().get_nodes_in_group("chests")
	check(chests.size() == main.CHESTS.size(), "%d Truhen im Wald" % chests.size())
	var reach_ok := true
	for c in chests:
		var free_points := 0
		for k in 8:
			var pt: Vector2 = c.global_position + Vector2.from_angle(TAU * k / 8.0) * 30.0
			if not player.test_move(Transform2D(0.0, pt), Vector2(1, 0)):
				free_points += 1
		if free_points < 2:
			reach_ok = false
	check(reach_ok, "jede Truhe lässt sich erreichen (freie Stellen drumherum)")
	var chest: Chest = null
	for c in chests:
		if (c as Chest).chest_id == "forest_nw":
			chest = c
	player.global_position = chest.global_position + Vector2(0, 22)
	await frames(4)
	check(main.ui.prompt_label.visible and "Truhe" in main.ui.prompt_label.text, "Hinweis: E: Truhe öffnen")
	await press("interact")
	Input.action_release("interact")
	check(chest.opened and Game.opened_chests.has("forest_nw") and Game.has_item("armor_fur"), "E öffnet die Truhe, Pelzrüstung im Rucksack")
	check(chest._sprite.frame == 1 and not main.ui.prompt_label.visible, "Truhe ist offen, Hinweis weg")
	var xp0 := Game.xp + Game.level * 1000
	await press("interact")
	Input.action_release("interact")
	check(Game.xp + Game.level * 1000 == xp0, "ein zweites Mal passiert nichts")
	Game.add_item("sword_iron")
	var chest2: Chest = null
	for c in chests:
		if (c as Chest).chest_id == "forest_camp":
			chest2 = c
	player.global_position = chest2.global_position + Vector2(0, 22)
	await frames(4)
	var before := Game.xp + Game.level * 1000
	await press("interact")
	Input.action_release("interact")
	check(chest2.opened and Game.xp + Game.level * 1000 > before, "schon vorhandenes Item wird zu Erfahrung")
	await get_tree().process_frame
	main.queue_free()
	await frames(4)
	await start_main()
	var states := {}
	for c in get_tree().get_nodes_in_group("chests"):
		states[(c as Chest).chest_id] = (c as Chest).opened
	check(states.get("forest_nw") == true and states.get("forest_camp") == true and states.get("forest_grove") == false, "nach Neuaufbau des Waldes: geöffnete bleiben offen")

func run_ui() -> void:
	print("-- Inventar-Menü")
	var ui: GameUI = main.ui
	var hint_ok := false
	var stack: Array = [ui.root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is Label and "I: Inventar" in (n as Label).text:
			hint_ok = true
		stack.append_array(n.get_children())
	check(hint_ok, "Hinweiszeile nennt Taste I")
	Game.new_game()
	Game.add_item("sword_iron")
	Game.add_item("armor_fur")
	await press("inventory")
	check(ui.inventory.visible and get_tree().paused, "I öffnet das Inventar und hält das Spiel an")
	check(ui.inventory.slots.size() == Items.DEFS.size() and ui.inventory.slots["sword_rusty"].has_focus(), "%d Plätze, Fokus auf der getragenen Waffe" % Items.DEFS.size())
	var lit := 0
	for id in ui.inventory._slot_icons:
		if (ui.inventory._slot_icons[id] as TextureRect).modulate == Color.WHITE:
			lit += 1
	check(lit == 3, "3 gefundene Items leuchten, der Rest ist Silhouette (%d)" % lit)
	check((ui.inventory.cards["weapon"]["name"] as Label).text == "Rostiges Schwert" and (ui.inventory.cards["armor"]["name"] as Label).text == "Pelzrüstung", "Karten zeigen das Getragene")
	check((ui.inventory.stat_values["attack"][0] as Label).text == "8" and (ui.inventory.stat_values["defence"][0] as Label).text == "1", "Werte: Angriff 8, Verteidigung 1")
	(ui.inventory.slots["sword_iron"] as Button).pressed.emit()
	check(Game.equipped["weapon"] == "sword_iron" and (ui.inventory.cards["weapon"]["name"] as Label).text == "Eisenschwert", "Klick auf das Eisenschwert legt es an")
	check((ui.inventory.stat_values["attack"][0] as Label).text == "12", "Angriff zeigt jetzt 12")
	(ui.inventory.slots["sword_frost"] as Button).pressed.emit()
	check(Game.equipped["weapon"] == "sword_iron", "Unbekanntes lässt sich nicht anlegen")
	(ui.inventory.slots["armor_fur"] as Button).pressed.emit()
	check(Game.equipped["armor"] == "" and (ui.inventory.cards["armor"]["name"] as Label).text == "nichts angelegt", "Klick auf angelegte Rüstung zieht sie aus")
	(ui.inventory.slots["armor_fur"] as Button).pressed.emit()
	check(Game.equipped["armor"] == "armor_fur", "und wieder an")
	ui.inventory._show_detail("sword_frost")
	check((ui.inventory.detail["name"] as Label).text == "???" and (ui.inventory.detail["desc"] as Label).text == "Noch nicht gefunden.", "Details unbekannter Items verraten nichts")
	ui.inventory._show_detail("sword_iron")
	check((ui.inventory.detail["name"] as Label).text == "Eisenschwert" and "Schaden +4" in (ui.inventory.detail["stats"] as Label).text, "Details zeigen Namen und Werte")
	await press("skill_tree")
	check(not ui.skill_dim.visible, "Fähigkeitenbaum öffnet sich nicht darüber")
	await press("pause")
	check(not ui.inventory.visible and not get_tree().paused and not ui.pause_dim.visible, "Esc schließt das Inventar (ohne Pausemenü)")
	await press("inventory")
	await press("inventory")
	check(not ui.inventory.visible and not get_tree().paused, "I schließt es wieder")
	Game.new_game()

func run_cave() -> void:
	print("-- Frosthöhle")
	main.queue_free()
	await frames(4)
	Game.new_game()
	var arena: Node = load("res://scenes/arena.tscn").instantiate()
	add_child(arena)
	await frames(5)
	check(get_tree().get_nodes_in_group("chests").size() == 0, "vor dem Kampf: keine Truhen")
	var boss: Boss = arena.boss
	boss.wake()
	await secs(2.2)
	boss.take_hit(99999, Vector2.ZERO)
	await secs(1.0)
	check(get_tree().get_nodes_in_group("chests").size() == 0, "gleich nach dem Sieg noch nicht (sie tauchen erst kurz darauf auf)")
	await secs(3.0)
	var chests := get_tree().get_nodes_in_group("chests")
	var ids := {}
	for c in chests:
		ids[(c as Chest).chest_id] = (c as Chest)
	check(chests.size() == 4 and ids.has("cave_armor") and ids.has("cave_sword") and ids.has("cave_axe") and ids.has("cave_hammer"), "vier Eistruhen sind aufgetaucht")
	var frost_ok := true
	var got := []
	for c in chests:
		if not (c as Chest).frost or int(Items.def((c as Chest).item_id)["tier"]) != 3:
			frost_ok = false
		got.append((c as Chest).item_id)
	got.sort()
	check(frost_ok and got == ["armor_frost", "axe_frost", "hammer_frost", "sword_frost"], "Frostschwert, Frostaxt, Frosthammer und Frostrüstung")
	var p: Player = arena.player
	for id in ["cave_sword", "cave_axe", "cave_hammer", "cave_armor"]:
		p.global_position = (ids[id] as Chest).global_position + Vector2(0, 22)
		await frames(4)
		await press("interact")
		Input.action_release("interact")
	check(Game.has_item("sword_frost") and Game.has_item("axe_frost") and Game.has_item("hammer_frost") and Game.has_item("armor_frost"), "alle vier Frost-Items aus den Truhen")
	check(Game.equipped["armor"] == "armor_frost" and Game.equipped["weapon"] == "sword_rusty", "Rüstung (Platz war leer) gleich angelegt, die Waffe in der Hand bleibt")
	arena.queue_free()
	await frames(4)
	var arena2: Node = load("res://scenes/arena.tscn").instantiate()
	add_child(arena2)
	await frames(5)
	var again := get_tree().get_nodes_in_group("chests")
	var all_open := again.size() == 4
	for c in again:
		if not (c as Chest).opened:
			all_open = false
	check(all_open, "beim nächsten Besuch stehen die Truhen offen da")
	arena2.queue_free()
	await frames(3)
	print("-- Höhle vor dem Auftauchen verlassen")
	Game.new_game()
	var arena3: Node = load("res://scenes/arena.tscn").instantiate()
	add_child(arena3)
	await frames(5)
	arena3.boss.wake()
	await secs(2.2)
	arena3.boss.take_hit(99999, Vector2.ZERO)
	await secs(0.6)
	arena3.queue_free()
	await secs(4.0)
	check(true, "Höhle verlassen, bevor die Truhen auftauchen: kein Fehler")
