extends Node
## Test: Avatar-Looks je nach angelegter Rüstung (Bilder und Umschalten im Spiel)
## Aufruf: godot --headless --fixed-fps 60 --path . res://tests/skin_test.tscn
var main: Node
var player: Player
var fails := 0
const ARMORS := ["armor_fur", "armor_iron", "armor_frost"]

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

func bottom_row(img: Image) -> int:
	for y in range(img.get_height() - 1, -1, -1):
		for x in img.get_width():
			if img.get_pixel(x, y).a > 0.5:
				return y
	return -1

func img_of(path: String) -> Image:
	return (load(path) as Texture2D).get_image()

func _ready() -> void:
	Game.new_game()
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	player = main.player
	await frames(5)
	main._spawn_t = 99999.0
	for n in get_tree().get_nodes_in_group("enemies"):
		n.queue_free()
	await frames(2)
	await run_art()
	await run_game()
	Game.new_game()
	print("== ERGEBNIS: ", "ALLES OK" if fails == 0 else "%d FEHLER" % fails)
	get_tree().quit(1 if fails > 0 else 0)

func run_art() -> void:
	print("-- Bilder der Looks")
	var ground := bottom_row(img_of("res://art/player.png").get_region(Rect2i(0, 0, 24, 32)))
	var idle_first := {"": img_of("res://art/player.png").get_region(Rect2i(0, 0, 24, 32)).get_data()}
	for id in ARMORS:
		var idle := img_of("res://art/skins/%s_idle.png" % id)
		var walk := img_of("res://art/skins/%s_walk.png" % id)
		var run := img_of("res://art/skins/%s_run.png" % id)
		check(idle.get_size() == Vector2i(72, 32) and walk.get_size() == Vector2i(96, 96) and run.get_size() == Vector2i(144, 96), "%s: Stand 72x32, Gehen 96x96, Sprint 144x96" % id)
		var grounded := true
		var changing := true
		var filled := true
		for sheet in [[idle, 3, 1], [walk, 4, 3], [run, 6, 3]]:
			var img: Image = sheet[0]
			for row in int(sheet[2]):
				for i in int(sheet[1]):
					var fr := img.get_region(Rect2i(24 * i, 32 * row, 24, 32))
					if bottom_row(fr) != ground:
						grounded = false
					if fr.is_invisible():
						filled = false
					if int(sheet[1]) > 3 or sheet[0] != idle:
						var nxt := img.get_region(Rect2i(24 * ((i + 1) % int(sheet[1])), 32 * row, 24, 32))
						if fr.get_data() == nxt.get_data():
							changing = false
		check(grounded and filled, "%s: alle Bilder stehen auf der Grundlinie, keines ist leer" % id)
		check(changing, "%s: Geh- und Sprintbilder wechseln sich ab" % id)
		idle_first[id] = idle.get_region(Rect2i(0, 0, 24, 32)).get_data()
	var distinct := true
	var keys := idle_first.keys()
	for a in keys.size():
		for b in range(a + 1, keys.size()):
			if idle_first[keys[a]] == idle_first[keys[b]]:
				distinct = false
	check(distinct, "Standard, Pelz, Eisen und Frost sehen alle verschieden aus")

func run_game() -> void:
	print("-- Look im Spiel")
	check(player._skin == "" and player.sprite.texture.resource_path.ends_with("art/player.png"), "ohne Rüstung: Standard-Look")
	Game.add_item("armor_fur")
	check(player._skin == "armor_fur" and player.sprite.texture.resource_path.ends_with("armor_fur_idle.png"), "Pelzrüstung gefunden und angelegt: Avatar trägt Pelz")
	Game.add_item("armor_iron")
	Game.add_item("armor_frost")
	check(player._skin == "armor_fur", "weitere Funde ändern den Look nicht von allein")
	for id in ARMORS:
		if String(Game.equipped["armor"]) != id:                 # sonst würde der Klick sie wieder ausziehen
			Game.equip(id)
		await frames(2)
		check(player._skin == id and player.sprite.texture.resource_path.ends_with("%s_idle.png" % id), "%s angelegt: Look wechselt" % id)
	Game.equip("armor_frost")                                    # nochmal = ausziehen
	check(Game.equipped["armor"] == "" and player._skin == "" and player.sprite.texture.resource_path.ends_with("art/player.png"), "Rüstung ausziehen: zurück zum Standard")
	Game.equip("armor_iron")
	await frames(2)

	var p0 := find_free(Vector2.RIGHT, 300.0)
	player.global_position = p0
	player._move_vel = Vector2.ZERO
	player.stamina = Player.STAMINA_MAX
	player.aim = Vector2.RIGHT
	await frames(4)
	Input.action_press("move_right")
	await secs(0.4)
	check(player._sheet == "walk" and player.sprite.texture.resource_path.ends_with("armor_iron_walk.png"), "Gehen: Gehbilder des Eisen-Looks")
	Input.action_press("sprint")
	await secs(0.4)
	check(player._sheet == "run" and player.sprite.texture.resource_path.ends_with("armor_iron_run.png"), "Sprint: Sprintbilder des Eisen-Looks")
	press_dash()
	await frames(3)
	var ghost_ok := false
	for c in player.get_parent().get_children():
		if c is Sprite2D and c != player.sprite and (c as Sprite2D).texture != null and (c as Sprite2D).texture.resource_path.ends_with("armor_iron_run.png"):
			ghost_ok = true
	check(player._dash_t > 0.0 and ghost_ok, "Dash: Nachbilder im Look der Rüstung")
	Input.action_release("sprint")
	Input.action_release("move_right")
	await secs(1.0)

	Game.equip("armor_frost")
	await frames(2)
	player.aim = Vector2.RIGHT
	player._begin_attack()
	await frames(4)
	check(player._sheet == "idle" and player.sprite.texture.resource_path.ends_with("armor_frost_idle.png"), "beim Schlagen: Stehbild des Frost-Looks")
	await secs(0.6)
	player.take_hit(9999, player.global_position + Vector2(5, 0))
	check(player.dead, "Spieler erschöpft")
	player.respawn(main.FIRE_POS + Vector2(0, 62))
	await frames(3)
	check(not player.dead and player._skin == "armor_frost" and player.sprite.texture.resource_path.ends_with("armor_frost_idle.png"), "nach dem Aufwachen: Look bleibt")
	var ui: GameUI = main.ui
	var ev := InputEventAction.new()
	ev.action = "inventory"
	ev.pressed = true
	Input.parse_input_event(ev)
	await frames(3)
	(ui.inventory.slots["armor_fur"] as Button).pressed.emit()
	check(player._skin == "armor_fur", "Inventar: Klick auf die Pelzrüstung wechselt den Look sofort")
	Input.parse_input_event(ev)
	await frames(3)
	Game.new_game()
	check(player._skin == "" and player.sprite.texture.resource_path.ends_with("art/player.png"), "Neues Spiel: wieder Standard-Look")
