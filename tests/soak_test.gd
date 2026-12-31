extends Node
## Dauertest: eine Minute zufällige Eingaben bei laufendem Spiel. Die Bildauswahl der Figur muss jederzeit gültig sein.
## Aufruf: godot --headless --fixed-fps 60 --path . res://tests/soak_test.tscn
var main: Node
var player: Player
var fails := 0
var steps := 0                                   # Klassenvariable: eine Lambda würde nur eine Kopie zählen

func check(cond: bool, msg: String) -> void:
	print("  ", "PASS" if cond else "FAIL", "  ", msg)
	if not cond:
		fails += 1

func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func press_dash() -> void:
	var ev := InputEventAction.new()
	ev.action = "dash"
	ev.pressed = true
	Input.parse_input_event(ev)

func _ready() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	player = main.player
	await frames(5)
	Game.level = 3
	Game.drop_pity = 1000                          # Beute fällt öfter: so wird auch das Einsammeln im Dauertest geprüft
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var actions := ["move_left", "move_right", "move_up", "move_down", "sprint"]
	var bad := 0
	var bad_items := 0
	var sheets := {}
	var rows := {}
	player.stepped.connect(func(_p, _d, _s): steps += 1)
	for f in 3600:
		if f % 20 == 0:
			for a in actions:
				if rng.randf() < 0.45:
					Input.action_press(a)
				else:
					Input.action_release(a)
			if rng.randf() < 0.25:
				player._begin_attack()
			if rng.randf() < 0.15:
				press_dash()
			player.health = Game.max_health()            # am Leben bleiben, Gegner sind trotzdem da
		await get_tree().physics_frame
		var sp := player.sprite
		var total := sp.hframes * sp.vframes
		if sp.texture == null or sp.frame < 0 or sp.frame >= total or is_nan(sp.rotation) or is_nan(sp.scale.x) or is_nan(sp.position.y):
			bad += 1
		sheets[player._sheet] = true
		if f % 30 == 0:                                 # Rucksack bleibt in Ordnung: keine Doppelten, angelegt nur Besessenes
			var seen := {}
			for id in Game.items:
				if seen.has(id) or not Items.DEFS.has(id):
					bad_items += 1
				seen[id] = true
			for slot in Game.equipped:
				var eq := String(Game.equipped[slot])
				if eq != "" and not Game.items.has(eq):
					bad_items += 1
			if not Game.items.has(Items.START_WEAPON) or String(Game.equipped["weapon"]) == "":
				bad_items += 1
		rows[int(sp.frame / sp.hframes)] = true
	for a in actions:
		Input.action_release(a)
	check(bad == 0, "3600 Bilder lang immer ein gültiges Bild (%d Fehler)" % bad)
	check(sheets.has("idle") and sheets.has("walk") and sheets.has("run"), "alle drei Bildtabellen kamen vor %s" % str(sheets.keys()))
	check(rows.has(0) and rows.has(1) and rows.has(2), "alle drei Ansichten kamen vor")
	check(steps > 40, "Schritte gesetzt: %d" % steps)
	check(bad_items == 0, "Rucksack immer in Ordnung (%d Items, %d Fehler)" % [Game.items.size(), bad_items])
	print("== ERGEBNIS: ", "ALLES OK" if fails == 0 else "%d FEHLER" % fails)
	get_tree().quit(1 if fails > 0 else 0)
