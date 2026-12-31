extends Node
## Test: Ausweich-Dash (Boden) – Aufruf: godot --headless --fixed-fps 60 --path . res://tests/dash_test.tscn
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
	main._spawn_t = 99999.0
	for n in get_tree().get_nodes_in_group("enemies"):
		n.queue_free()
	await frames(2)
	await run()
	print("== ERGEBNIS: ", "ALLES OK" if fails == 0 else "%d FEHLER" % fails)
	get_tree().quit(1 if fails > 0 else 0)

func run() -> void:
	print("-- Eingabe")
	check(InputMap.has_action("dash"), "Aktion dash ist registriert")
	var kinds := {}
	var keys := []
	for ev in InputMap.action_get_events("dash"):
		kinds[ev.get_class()] = true
		if ev is InputEventKey:
			keys.append(ev.physical_keycode)
	check(kinds.has("InputEventKey") and kinds.has("InputEventMouseButton") and kinds.has("InputEventJoypadButton"), "Tasten, Rechtsklick und Controller belegt")
	check(keys.has(KEY_CTRL) and keys.has(KEY_Q), "Strg und Q")

	print("-- Dash seitwärts")
	player.global_position = main.FIRE_POS + Vector2(60, 90)
	player.stamina = Player.STAMINA_MAX
	await frames(5)
	var p0 := player.global_position
	var hp0 := player.health
	Input.action_press("move_left")
	await frames(3)
	press_dash()
	await frames(2)
	check(player._dash_t > 0.0, "Dash startet über das Eingabeereignis")
	check(player.collision_layer == 0 and (player.collision_mask & 4) == 0 and (player.collision_mask & 1) != 0, "während des Dashs: für Gegner unsichtbar, Wände halten")
	check(main.ui.dash_bar.value < 0.5, "Dash-Leiste leert sich (%.2f)" % main.ui.dash_bar.value)
	await frames(6)
	var hb := player.health
	player.take_hit(10, player.global_position + Vector2(8, 0))
	check(player.health == hb, "mitten im Dash unverwundbar")
	check(player._dodge_shown, "Rückmeldung \"Ausgewichen!\"")
	await secs(0.3)
	var moved := player.global_position - p0
	check(moved.x < -60.0 and absf(moved.y) < 8.0, "Dash nach links: %.0f px (Laufrichtung)" % -moved.x)
	check(player._dash_t <= 0.0 and player.collision_mask == player._base_mask and player.collision_layer == player._base_layer, "danach Kollisionen wieder normal")
	check(player.stamina >= Player.STAMINA_MAX - 0.5, "kostet keine Ausdauer")
	Input.action_release("move_left")
	await secs(0.4)
	player._invuln = 0.0
	hb = player.health
	player.take_hit(10, player.global_position + Vector2(8, 0))
	check(player.health < hb, "nach dem Dash wieder verwundbar")

	print("-- Pause und Vormerken")
	await secs(0.8)
	check(main.ui.dash_bar.value >= 0.99, "Dash-Leiste wieder voll")
	player._try_dash()
	await secs(0.25)
	check(player._dash_t <= 0.0 and player._dash_cd > 0.0, "gleich noch einmal: noch in der Pause")
	player._dash_cd = 0.08
	player._try_dash()
	check(player._dash_t <= 0.0, "knapp vor Ende der Pause: nur vorgemerkt")
	await secs(0.2)
	check(player._dash_cd > 0.0 and player._dash_cd < Player.DASH_COOLDOWN, "vorgemerkter Dash wurde ausgeführt (Pause läuft neu)")
	await secs(1.0)

	print("-- Ohne Richtung: nach hinten")
	player.global_position = main.FIRE_POS + Vector2(60, 90)
	player.aim = Vector2.RIGHT
	await frames(5)
	p0 = player.global_position
	press_dash()
	await secs(0.35)
	check(player.global_position.x - p0.x < -55.0, "Schritt nach hinten (%.0f px)" % (p0.x - player.global_position.x))
	await secs(0.8)

	print("-- Durch Gegner hindurch")
	player.global_position = main.FIRE_POS + Vector2(60, 90)
	player.aim = Vector2.LEFT
	await frames(5)
	var e: Enemy = load("res://scenes/enemy.tscn").instantiate()
	e.position = player.global_position + Vector2(-34, 0)
	main.entities.add_child(e)
	e.setup("blob", 1, player, main.FIRE_POS, main.FIRE_SAFE_RADIUS)
	e.state = Enemy.State.RECOVER
	e._timer = 999.0
	Input.action_press("move_left")
	await frames(2)
	press_dash()
	await secs(0.35)
	Input.action_release("move_left")
	check(player.global_position.x < e.global_position.x - 8.0 and absf(e.global_position.x - (player.global_position.x + 34.0 + 0.0)) < 80.0, "auf der anderen Seite des Gegners (%.0f px dahinter), Gegner nicht weggeschoben" % (e.global_position.x - player.global_position.x))
	e.queue_free()
	await secs(0.9)

	print("-- Wand hält")
	player.global_position = Vector2(55, 300)
	await frames(5)
	Input.action_press("move_left")
	await frames(2)
	press_dash()
	await secs(0.6)
	Input.action_release("move_left")
	check(player.global_position.x >= main.WALL_INSET - 1.0, "durch die Wand geht es nicht (x=%.0f)" % player.global_position.x)
	await secs(0.8)

	print("-- Bricht Schläge ab")
	player.global_position = main.FIRE_POS + Vector2(60, 90)
	await frames(5)
	player.aim = Vector2.RIGHT
	player._begin_attack()
	await frames(4)
	check(player._attack_t > 0.0, "Schlag läuft")
	press_dash()
	await frames(2)
	check(player._attack_t == 0.0 and player._dash_t > 0.0, "Dash bricht den Schlag ab")
	await secs(0.9)

	print("-- Respawn setzt zurück")
	press_dash()
	await frames(3)
	player.respawn(main.FIRE_POS + Vector2(0, 62))
	check(player._dash_t == 0.0 and player._dash_cd == 0.0 and player.collision_mask == player._base_mask and player.collision_layer == player._base_layer, "Dash-Zustand zurückgesetzt")
