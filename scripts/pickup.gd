class_name Pickup
extends Node2D
## Ein Item am Boden (Beute von einem Gegner). Läuft man darüber, wandert es in den Rucksack.

const PICK_RADIUS := 20.0
const ARM_TIME := 0.7              # so lange nach dem Fallen lässt es sich noch nicht aufnehmen

var item_id := ""
var _player: Player
var _age := 0.0
var _time := randf() * 6.0
var _icon: Sprite2D
var _taken := false


## Lässt ein Item an pos fallen (parent = die Ebene mit den Spielobjekten).
static func drop(parent: Node, id: String, pos: Vector2) -> Pickup:
	var p := Pickup.new()
	p.item_id = id
	p.position = pos
	parent.add_child(p)
	return p


func _ready() -> void:
	add_to_group("pickups")
	var col := Items.tier_color(item_id)
	var shadow := Sprite2D.new()
	shadow.texture = load("res://art/shadow.png")
	shadow.scale = Vector2.ONE * 0.5
	add_child(shadow)
	_icon = Sprite2D.new()
	_icon.texture = Items.icon(item_id)
	_icon.position = Vector2(0, -10)
	add_child(_icon)
	var glow := PointLight2D.new()
	glow.texture = load("res://art/light.png")
	glow.color = col
	glow.energy = 0.55
	glow.texture_scale = 0.22
	glow.position = Vector2(0, -8)
	add_child(glow)
	add_child(_make_sparkles(col))
	scale = Vector2.ONE * 0.2                                  # ploppt auf
	create_tween().tween_property(self, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _physics_process(delta: float) -> void:
	_age += delta
	_time += delta
	_icon.position.y = -10.0 + sin(_time * 3.0) * 1.6
	if _taken or _age < ARM_TIME:
		return
	if _player == null:
		_player = get_tree().get_first_node_in_group("player") as Player
		return
	if not _player.dead and _player.global_position.distance_to(global_position) < PICK_RADIUS:
		_collect()


func _collect() -> void:
	_taken = true
	Items.collect(item_id, self, global_position)
	remove_from_group("pickups")
	var tw := create_tween().set_parallel(true)
	tw.tween_property(self, "global_position", _player.global_position + Vector2(0, -8), 0.14)
	tw.tween_property(self, "scale", Vector2.ONE * 0.3, 0.14)
	tw.chain().tween_callback(queue_free)


func _make_sparkles(col: Color) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.position = Vector2(0, -8)
	p.amount = 6
	p.lifetime = 1.4
	p.preprocess = 1.4
	p.direction = Vector2.UP
	p.spread = 60.0
	p.gravity = Vector2(0, -4)
	p.initial_velocity_min = 3.0
	p.initial_velocity_max = 9.0
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 7.0
	p.scale_amount_min = 0.9
	p.scale_amount_max = 1.6
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	ramp.colors = PackedColorArray([Color(col.r, col.g, col.b, 0.0), Color(1, 1, 1, 0.95), Color(col.r, col.g, col.b, 0.0)])
	p.color_ramp = ramp
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	p.material = add
	return p
