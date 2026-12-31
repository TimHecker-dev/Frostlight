extends Node
## Test: Grundspiel, Sprint, Gegnerarten, Geschosse, Klang-Logik
## Aufruf: godot --headless --fixed-fps 60 --path . res://tests/all_test.tscn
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

func make_enemy(kind: String, pos: Vector2) -> Enemy:
	var e: Enemy = load("res://scenes/enemy.tscn").instantiate()
	e.position = pos
	main.entities.add_child(e)
	e.setup(kind, Game.level, player, main.FIRE_POS, main.FIRE_SAFE_RADIUS)
	return e

func clear() -> void:
	for n in get_tree().get_nodes_in_group("enemies"):
		n.queue_free()
	for n in get_tree().get_nodes_in_group("projectiles"):
		n.queue_free()
	await frames(2)

func _ready() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	player = main.player
	await frames(5)
	await run()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Sound.SETTINGS_PATH))
	print("== ERGEBNIS: ", "ALLES OK" if fails == 0 else "%d FEHLER" % fails)
	get_tree().quit(1 if fails > 0 else 0)

func run() -> void:
	print("-- Start")
	check(Game.max_health() == 50 and player.health == 50, "Startwerte: 50 Leben")
	check(get_tree().get_nodes_in_group("enemies").size() == main.MAX_ENEMIES - 2, "Anfangsgegner gespawnt (%d)" % get_tree().get_nodes_in_group("enemies").size())
	check(main.entities.get_child_count() > 100, "Wald erzeugt (%d Objekte)" % main.entities.get_child_count())
	await clear()
	main._spawn_t = 99999.0

	print("-- Bewegung, Wand")
	var p0 := player.global_position
	Input.action_press("move_right")
	await secs(0.5)
	Input.action_release("move_right")
	check(player.global_position.x - p0.x > 25.0, "Laufen nach rechts (dx=%.0f)" % (player.global_position.x - p0.x))
	player.global_position = Vector2(60, 300)
	Input.action_press("move_left")
	await secs(2.0)
	Input.action_release("move_left")
	check(player.global_position.x >= main.WALL_INSET - 1.0, "Wand hält Spieler (x=%.0f)" % player.global_position.x)

	print("-- Kampf, XP")
	player.global_position = main.FIRE_POS + Vector2(0, 120)
	await frames(3)
	var e := make_enemy("blob", player.global_position + Vector2(22, 0))
	e.state = Enemy.State.RECOVER
	e._timer = 999.0
	player.aim = Vector2.RIGHT
	var hp0 := e.hp
	player._begin_attack()
	await secs(0.35)
	check(e.hp < hp0, "Schlag trifft (%d -> %d)" % [hp0, e.hp])
	await secs(0.5)
	var hp1 := e.hp
	player.aim = Vector2.LEFT
	player._begin_attack()
	await secs(0.4)
	check(e.hp == hp1, "Gegner hinter dem Spieler bleibt unverletzt")
	var guard := 0
	var xp0 := Game.xp
	while is_instance_valid(e) and not e.is_dead() and guard < 12:
		e.global_position = player.global_position + Vector2(20, 0)
		e.state = Enemy.State.RECOVER
		e._timer = 999.0
		player.aim = Vector2.RIGHT
		player._begin_attack()
		await secs(0.45)
		guard += 1
	check(not is_instance_valid(e) or e.is_dead(), "Gegner besiegt nach %d Schlägen" % guard)
	check(Game.xp > xp0 or Game.level > 1, "Erfahrung erhalten (Stufe %d, EP %d)" % [Game.level, Game.xp])
	await clear()

	print("-- Fähigkeiten")
	Game.add_xp(Game.xp_to_next())
	Game.add_xp(Game.xp_to_next())
	Game.add_xp(Game.xp_to_next())
	var atk0 := Game.attack_damage()
	var hpm0 := Game.max_health()
	var def0 := Game.defence()
	check(Game.unlock_next("attack") and Game.attack_damage() == atk0 + 2, "Angriff +2")
	check(Game.unlock_next("health") and Game.max_health() == hpm0 + 15 and player.health == Game.max_health(), "Leben +15, aktuelles Leben wächst mit")
	check(Game.unlock_next("defence") and Game.defence() == def0 + 1, "Verteidigung +1")
	player._invuln = 0.0
	var hb := player.health
	player.take_hit(10, player.global_position + Vector2(10, 0))
	check(hb - player.health == 10 - Game.defence(), "Verteidigung zieht Schaden ab (%d)" % (hb - player.health))
	var spent := int(Game.ranks["health"]) + int(Game.ranks["attack"]) + int(Game.ranks["defence"])
	var pts := Game.skill_points
	Game.reset_skills()
	check(Game.skill_points == pts + spent and Game.attack_damage() == Game.BASE_ATTACK, "Zurücksetzen gibt %d Punkte zurück" % spent)

	print("-- Lagerfeuer, Gegner greift an")
	player._invuln = 0.0
	player.global_position = main.FIRE_POS + Vector2(0, 40)
	player.health = 10
	var w := make_enemy("wisp", main.FIRE_POS + Vector2(0, 100))
	await secs(1.7)
	check(player.health > 10, "Heilung am Feuer (%d)" % player.health)
	check(w.state != Enemy.State.CHASE and w.state != Enemy.State.WINDUP, "Gegner greift am Feuer nicht an")
	await clear()
	player._invuln = 0.0
	player.global_position = main.FIRE_POS + Vector2(0, 150)
	player.health = Game.max_health()
	await frames(3)
	var foe := make_enemy("blob", player.global_position + Vector2(30, 0))
	foe.state = Enemy.State.CHASE
	var windup := false
	var hps := player.health
	for i in 300:
		await get_tree().physics_frame
		if foe.state == Enemy.State.WINDUP:
			windup = true
		if player.health < hps:
			break
	check(windup and player.health < hps, "Gegner holt aus und trifft (%d -> %d)" % [hps, player.health])
	await clear()

	print("-- Tod, Aufwachen, Menüs")
	var diedf := [false]
	player.died.connect(func(): diedf[0] = true)
	player._invuln = 0.0
	player.take_hit(9999, player.global_position + Vector2(5, 0))
	check(player.dead and diedf[0], "Spieler erschöpft")
	await get_tree().create_timer(1.3).timeout
	check(main.ui.death_dim.visible, "Tod-Bildschirm")
	main.ui.respawn_button.pressed.emit()
	await frames(5)
	check(not player.dead and player.health == Game.max_health() and player.global_position.distance_to(main.FIRE_POS) < 80.0, "Aufwachen am Feuer mit vollem Leben")
	Game.add_xp(Game.xp_to_next())
	main.ui._set_skill_tree(true)
	await frames(3)
	check(get_tree().paused and main.ui.skill_dim.visible, "Fähigkeitenbaum offen, Spiel pausiert")
	var pb := Game.skill_points
	(main.ui.node_buttons["defence"][0] as Button).pressed.emit()
	await frames(2)
	check(Game.skill_points == pb - 1, "Knopf schaltet frei")
	(main.ui.node_buttons["defence"][3] as Button).pressed.emit()
	check(int(Game.ranks["defence"]) == 1, "gesperrte Stufe lässt sich nicht kaufen")
	main.ui._set_skill_tree(false)
	main.ui._set_pause(true)
	check(get_tree().paused and main.ui.pause_dim.visible, "Pause an")
	main.ui._set_pause(false)
	check(not get_tree().paused, "Pause aus")
	await clear()
	main._spawn_t = 0.01
	await frames(10)
	check(get_tree().get_nodes_in_group("enemies").size() == 1, "Nachschub spawnt 1 Gegner")
	main._spawn_t = 99999.0
	await clear()

	print("-- Sprint")
	Game.new_game()
	player.stamina = Player.STAMINA_MAX
	player.global_position = main.FIRE_POS + Vector2(-100, 70)
	await frames(3)
	Input.action_press("move_up")
	await secs(0.5)
	var walk := player._move_vel.length()
	check(absf(walk - Player.SPEED) < 6.0 and not player.sprinting, "Gehen: %.0f px/s" % walk)
	Input.action_press("sprint")
	await secs(0.5)
	var sp := player._move_vel.length()
	check(player.sprinting and sp > Player.SPEED * 1.5, "Sprinten: %.0f px/s (%.2fx)" % [sp, sp / Player.SPEED])
	var st1 := player.stamina
	await secs(0.5)
	check(player.stamina < st1 - 10.0, "Ausdauer sinkt (%.0f -> %.0f)" % [st1, player.stamina])
	await secs(3.0)
	check(player.exhausted and not player.sprinting, "völlig erschöpft")
	await secs(0.3)
	check(player._move_vel.length() < Player.SPEED * 1.2, "erschöpft: Shift wirkt nicht")
	Input.action_release("sprint")
	Input.action_release("move_up")
	var low := player.stamina
	await secs(1.2)
	check(player.stamina > low + 10.0, "Erholung (%.0f -> %.0f)" % [low, player.stamina])
	await secs(2.5)
	check(not player.exhausted, "wieder einsatzbereit (%.0f)" % player.stamina)
	Input.action_press("move_up")
	Input.action_press("sprint")
	await secs(0.4)
	check(player.sprinting, "Sprint wieder möglich")
	player.aim = Vector2.UP
	player._begin_attack()
	await frames(3)
	check(not player.sprinting, "Zuschlagen bricht den Sprint ab")
	Input.action_release("sprint")
	Input.action_release("move_up")
	await secs(0.8)
	player.stamina = Player.STAMINA_MAX

	print("-- Gegnerauswahl")
	Game.level = 1
	var s1 := {}
	for i in 300:
		s1[main._pick_kind()] = true
	check(s1.size() == 2, "Stufe 1: nur %s" % str(s1.keys()))
	Game.level = 4
	var s4 := {}
	for i in 600:
		s4[main._pick_kind()] = true
	check(s4.size() == 5, "Stufe 4: alle 5 Arten")
	Game.level = 1
	var hh := make_enemy("blob", Vector2(100, 100))
	var okh := true
	for st in Enemy.State.values():
		hh.state = st
		if hh.is_hostile() != (st != Enemy.State.IDLE and st != Enemy.State.DEAD):
			okh = false
	check(okh, "is_hostile korrekt für alle Zustände")
	await clear()

	print("-- Fuchs")
	player._invuln = 0.0
	player.health = Game.max_health()
	player.global_position = main.FIRE_POS + Vector2(0, 150)
	await frames(3)
	var fox := make_enemy("fox", player.global_position + Vector2(110, 0))
	fox.state = Enemy.State.CHASE
	var seen := {}
	hps = player.health
	for i in 600:
		await get_tree().physics_frame
		seen[fox.state] = true
		if player.health < hps:
			break
	check(seen.has(Enemy.State.STRAFE) and seen.has(Enemy.State.WINDUP) and seen.has(Enemy.State.LUNGE), "umkreist, duckt sich, springt zu")
	check(player.health < hps, "trifft (%d -> %d)" % [hps, player.health])
	await clear()

	print("-- Schneemann, Schneebälle")
	player._invuln = 0.0
	player.health = Game.max_health()
	player.global_position = main.FIRE_POS + Vector2(0, 150)
	await frames(3)
	var sm := make_enemy("snowman", player.global_position + Vector2(100, 0))
	sm.state = Enemy.State.CHASE
	sm._throw_cd = 0.0
	var thrown := false
	hps = player.health
	for i in 600:
		await get_tree().physics_frame
		if get_tree().get_nodes_in_group("projectiles").size() > 0:
			thrown = true
		if player.health < hps:
			break
	check(thrown and player.health < hps, "wirft Schneeball, der trifft (%d -> %d)" % [hps, player.health])
	await clear()
	player._invuln = 0.0
	player.global_position = main.FIRE_POS + Vector2(0, 150)
	await frames(3)
	var ball: Projectile = load("res://scenes/projectile.tscn").instantiate()
	ball.position = player.global_position + Vector2(34, 0)
	main.entities.add_child(ball)
	ball.launch(Vector2.LEFT, 60.0, 8, "snowball")
	player.aim = Vector2.RIGHT
	player._begin_attack()
	await secs(0.35)
	check(not is_instance_valid(ball), "Schlag zerschlägt den Schneeball")
	await clear()

	print("-- Eisigel")
	player._invuln = 0.0
	player.health = Game.max_health()
	player.global_position = main.FIRE_POS + Vector2(-60, 80)
	await frames(3)
	var hg := make_enemy("hedgehog", player.global_position + Vector2(95, 0))
	hg.state = Enemy.State.CHASE
	hg._roll_cd = 0.0
	hg.hp = 500
	hg.max_hp = 500
	var saw := {}
	var armor_ok := false
	hps = player.health
	for i in 900:
		await get_tree().physics_frame
		saw[hg.state] = true
		if hg.state == Enemy.State.ROLL and not armor_ok:
			var before := hg.hp
			hg.take_hit(10, Vector2.LEFT)
			armor_ok = (before - hg.hp) == 4 and hg.state == Enemy.State.ROLL
		if hg.state == Enemy.State.DIZZY:
			break
	check(saw.has(Enemy.State.WINDUP) and saw.has(Enemy.State.ROLL) and saw.has(Enemy.State.DIZZY), "rollt sich ein, rast los, ist danach benommen")
	check(armor_ok, "im Ball nur 40 %% Schaden")
	var bd := hg.hp
	hg.take_hit(10, Vector2.LEFT)
	check(bd - hg.hp == 16, "benommen 160 %% Schaden (%d)" % (bd - hg.hp))
	check(player.health < hps, "Rolle trifft den Spieler (%d -> %d)" % [hps, player.health])
	await clear()

	print("-- Klang-Logik")
	var missing: Array = []
	for sname in Sound.SOUNDS:
		if (Sound._streams[sname] as Array).size() != (Sound.SOUNDS[sname][0] as Array).size():
			missing.append(sname)
	check(missing.is_empty(), "alle %d Effekte geladen %s" % [Sound.SOUNDS.size(), str(missing)])
	var calm: AudioStreamOggVorbis = Sound.loop_stream("music_calm")
	var alert: AudioStreamOggVorbis = Sound.loop_stream("music_alert")
	check(absf(calm.get_length() - alert.get_length()) < 0.001, "ruhige Musik und Gefahr-Ebene synchron")
	var bm: AudioStreamOggVorbis = Sound.loop_stream("music_boss")
	var br: AudioStreamOggVorbis = Sound.loop_stream("music_boss_rage")
	check(bm != null and br != null and bm.loop and absf(bm.get_length() - br.get_length()) < 0.001, "Boss-Musik und Wut-Ebene synchron (%.1f s)" % bm.get_length())
	Sound.set_mode("boss")
	await get_tree().create_timer(2.2).timeout
	check(Sound._boss_music != null and Sound._boss_music.playing and Sound._music.volume_db < -50.0, "Boss-Musik überblendet die ruhige Musik")
	Sound.set_boss_rage(true)
	await get_tree().create_timer(1.6).timeout
	check(Sound._boss_rage.volume_db > -4.0, "Wut-Ebene blendet ein")
	Sound.set_mode("world")
	await get_tree().create_timer(2.2).timeout
	check(Sound._boss_music == null and Sound._music.volume_db > -4.0, "zurück zur ruhigen Musik, Boss-Player freigegeben")
	main.ui._set_pause(true)
	await get_tree().create_timer(1.2).timeout
	check(Sound._lp_music.cutoff_hz < 900.0, "Pause dämpft die Musik (%.0f Hz)" % Sound._lp_music.cutoff_hz)
	main.ui._set_pause(false)
	await get_tree().create_timer(1.2).timeout
	Sound.set_music_volume(0.5)
	check(absf(AudioServer.get_bus_volume_db(AudioServer.get_bus_index(Sound.BUS_MUSIC)) - linear_to_db(0.25)) < 0.01, "Lautstärke-Regler wirkt")
	Sound.set_music_volume(0.8)
