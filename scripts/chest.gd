class_name Chest
extends StaticBody2D
## Eine Truhe mit einem festen Item. Davorstehen und E drücken (Controller: B) öffnet sie.
## Geöffnete Truhen bleiben offen (der Spielstand merkt sich die chest_id).
## frost = true: Eistruhe aus der Frosthöhle.

const NEAR_DIST := 34.0

var chest_id := ""
var item_id := ""
var frost := false
var opened := false

var _sprite: Sprite2D
var _light: PointLight2D
var _near := false
var _player: Player
var _time := randf() * 8.0


func _ready() -> void:
	add_to_group("chests")
	collision_layer = 1
	collision_mask = 0
	opened = Game.opened_chests.has(chest_id)
	var shadow := Sprite2D.new()
	shadow.texture = load("res://art/shadow.png")
	shadow.scale = Vector2(0.95, 0.8)
	shadow.position = Vector2(0, -1)
	add_child(shadow)
	_sprite = Sprite2D.new()
	_sprite.texture = load("res://art/chest_frost.png" if frost else "res://art/chest.png")
	_sprite.hframes = 2
	_sprite.frame = 1 if opened else 0
	_sprite.offset = Vector2(0, -11)
	add_child(_sprite)
	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(18, 8)
	cs.shape = shape
	cs.position = Vector2(0, -5)
	add_child(cs)
	_light = PointLight2D.new()
	_light.texture = load("res://art/light.png")
	_light.color = Color(0.55, 0.9, 1.0) if frost else Color(1.0, 0.82, 0.5)
	_light.texture_scale = 0.3
	_light.position = Vector2(0, -12)
	_light.energy = 0.0 if opened else (0.55 if frost else 0.28)
	add_child(_light)


func _process(delta: float) -> void:
	_time += delta
	if not opened:
		_light.energy = (0.55 if frost else 0.28) + sin(_time * 2.2) * 0.08


func _physics_process(_delta: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group("player") as Player
		return
	var near := not opened and not _player.dead and _player.global_position.distance_to(global_position) < NEAR_DIST
	var ui := get_tree().get_first_node_in_group("ui") as GameUI
	if near != _near:
		_near = near
		if ui != null:
			ui.set_prompt("E: Truhe öffnen" if near else "")
	if _near and Input.is_action_just_pressed("interact"):
		open()


func open() -> void:
	if opened:
		return
	opened = true
	Game.opened_chests[chest_id] = true
	_sprite.frame = 1
	_light.energy = 0.0
	if _near:
		_near = false
		var ui := get_tree().get_first_node_in_group("ui") as GameUI
		if ui != null:
			ui.set_prompt("")
	Sound.play("chest")
	var col := Color(0.7, 0.95, 1.0) if frost else Color(1.0, 0.88, 0.5)
	Fx.burst(self, global_position + Vector2(0, -14), col, 18, 0.7, 70.0)
	Items.collect(item_id, self, global_position + Vector2(0, -14))
