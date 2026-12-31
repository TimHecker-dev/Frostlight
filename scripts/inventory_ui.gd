class_name InventoryPanel
extends ColorRect
## Inventar (Taste I, Controller: Select): links was du trägst und deine Werte, in der Mitte alle Items als Sammlung
## (noch nicht gefundene als Silhouette), rechts die Details. Anlegen per Klick oder Enter, eine Rüstung zieht man
## mit demselben Klick wieder aus. Neue Items erscheinen hier automatisch (Reihen stehen in Items.ROWS).

const PANEL_SIZE := Vector2(860, 640)
const SLOT := Vector2(76, 76)
const LEFT_X := 28.0
const MID_X := 336.0
const RIGHT_X := 624.0
const ROW_TOP := 80.0
const ROW_STEP := 118.0

var ui: GameUI
var panel: Panel
var slots := {}                    # Item-ID -> Button
var _slot_icons := {}              # Item-ID -> TextureRect
var _slot_marks := {}              # Item-ID -> Label ("angelegt")
var cards := {}                    # "weapon" / "armor" -> {icon, name, stats}
var stat_values := {}              # "attack" / "defence" / "health" -> [Label, Label]
var detail := {}
var _detail_id := ""


func setup(ui_ref: GameUI) -> void:
	ui = ui_ref
	color = Color(0.02, 0.04, 0.09, 0.62)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false

	panel = Panel.new()
	panel.custom_minimum_size = PANEL_SIZE
	panel.size = PANEL_SIZE
	panel.add_theme_stylebox_override("panel", ui._box(GameUI.PANEL_BG, GameUI.GOLD.darkened(0.25), 2, 18))
	add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_KEEP_SIZE)

	var title := ui._label("Inventar", 30, GameUI.GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	title.position = Vector2(0, 14)
	title.size = Vector2(PANEL_SIZE.x, 40)
	panel.add_child(title)
	var tip := ui._label("Klick oder Enter: anlegen   ·   Pfeiltasten: auswählen", 14, GameUI.TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER)
	tip.position = Vector2(0, 52)
	tip.size = Vector2(PANEL_SIZE.x, 22)
	panel.add_child(tip)

	_build_left()
	_build_slots()
	_build_detail()

	var close_btn := ui._button("Schließen (I)", Vector2(200, 44))
	close_btn.position = Vector2(PANEL_SIZE.x * 0.5 - 100.0, PANEL_SIZE.y - 62.0)
	close_btn.pressed.connect(toggle.bind(false))
	panel.add_child(close_btn)
	Game.inventory_changed.connect(_on_changed)
	Game.stats_changed.connect(_on_changed)


func _on_changed() -> void:
	if visible:
		refresh()


# --------------------------------------------------------------------- Aufbau
func _build_left() -> void:
	var cap := ui._label("Ausgerüstet", 18, GameUI.GOLD)
	cap.position = Vector2(LEFT_X, ROW_TOP)
	panel.add_child(cap)
	cards["weapon"] = _make_card("WAFFE", Vector2(LEFT_X, ROW_TOP + 28.0))
	cards["armor"] = _make_card("RÜSTUNG", Vector2(LEFT_X, ROW_TOP + 146.0))
	var wcap := ui._label("Werte", 18, GameUI.GOLD)
	wcap.position = Vector2(LEFT_X, ROW_TOP + 268.0)
	panel.add_child(wcap)
	var names := {"attack": "Angriff", "defence": "Verteidigung", "health": "Max. Leben"}
	var i := 0
	for key in ["attack", "defence", "health"]:
		var y := ROW_TOP + 298.0 + i * 54.0
		var head := ui._label(names[key], 16, GameUI.TEXT)
		head.position = Vector2(LEFT_X, y)
		panel.add_child(head)
		var value := ui._label("", 20, GameUI.GOLD, HORIZONTAL_ALIGNMENT_RIGHT)
		value.position = Vector2(LEFT_X + 150.0, y - 3.0)
		value.size = Vector2(114, 28)
		panel.add_child(value)
		var sub := ui._label("", 12, GameUI.TEXT_DIM)
		sub.position = Vector2(LEFT_X, y + 22.0)
		sub.size = Vector2(264, 18)
		panel.add_child(sub)
		stat_values[key] = [value, sub]
		i += 1


func _make_card(title: String, pos: Vector2) -> Dictionary:
	var card := Panel.new()
	card.position = pos
	card.size = Vector2(264, 108)
	card.add_theme_stylebox_override("panel", ui._box(Color(0.10, 0.14, 0.24, 0.96), Color(1, 1, 1, 0.12), 2, 12))
	panel.add_child(card)
	var cap := ui._label(title, 12, GameUI.TEXT_DIM)
	cap.position = Vector2(92, 8)
	card.add_child(cap)
	var icon := _icon_rect(Vector2(64, 64))
	icon.position = Vector2(14, 22)
	card.add_child(icon)
	var nm := ui._label("", 19, GameUI.TEXT)
	nm.position = Vector2(92, 26)
	nm.size = Vector2(166, 28)
	card.add_child(nm)
	var st := ui._label("", 12, GameUI.TEXT_DIM)
	st.position = Vector2(92, 54)
	st.size = Vector2(166, 52)
	st.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card.add_child(st)
	return {"icon": icon, "name": nm, "stats": st}


func _icon_rect(px: Vector2) -> TextureRect:
	var r := TextureRect.new()
	r.size = px
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST        # scharfe Pixel
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


func _build_slots() -> void:
	var rows: Array = Items.ROWS
	for r in rows.size():
		var y := ROW_TOP + r * ROW_STEP
		var cap := ui._label(String(rows[r][0]), 18, GameUI.GOLD)
		cap.position = Vector2(MID_X, y)
		panel.add_child(cap)
		var ids: Array = rows[r][1]
		for j in ids.size():
			var id := String(ids[j])
			var b := Button.new()
			b.position = Vector2(MID_X + j * (SLOT.x + 12.0), y + 28.0)
			b.size = SLOT
			b.custom_minimum_size = SLOT
			b.focus_mode = Control.FOCUS_ALL
			b.pressed.connect(_on_slot_pressed.bind(id))
			b.focus_entered.connect(_show_detail.bind(id))
			b.mouse_entered.connect(_show_detail.bind(id))
			ui._wire_hover(b)
			panel.add_child(b)
			var icon := _icon_rect(Vector2(64, 64))
			icon.position = Vector2(6, 4)
			icon.texture = Items.icon(id)
			b.add_child(icon)
			var mark := ui._label("angelegt", 11, GameUI.GOLD, HORIZONTAL_ALIGNMENT_CENTER)
			mark.position = Vector2(0, 58)
			mark.size = Vector2(SLOT.x, 16)
			b.add_child(mark)
			slots[id] = b
			_slot_icons[id] = icon
			_slot_marks[id] = mark


func _build_detail() -> void:
	var box := Panel.new()
	box.position = Vector2(RIGHT_X, ROW_TOP)
	box.size = Vector2(208, 440)
	box.add_theme_stylebox_override("panel", ui._box(Color(0.10, 0.14, 0.24, 0.96), Color(1, 1, 1, 0.12), 2, 12))
	panel.add_child(box)
	detail["icon"] = _icon_rect(Vector2(96, 96))
	(detail["icon"] as Control).position = Vector2(56, 16)
	box.add_child(detail["icon"])
	detail["name"] = ui._label("", 21, GameUI.TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	detail["tier"] = ui._label("", 13, GameUI.TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER)
	detail["stats"] = ui._label("", 15, GameUI.TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	detail["desc"] = ui._label("", 14, GameUI.TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER)
	detail["action"] = ui._label("", 14, GameUI.GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	var ys := {"name": 122.0, "tier": 154.0, "stats": 190.0, "desc": 264.0, "action": 392.0}
	var hs := {"name": 30.0, "tier": 20.0, "stats": 66.0, "desc": 110.0, "action": 36.0}
	for k in ys:
		var l: Label = detail[k]
		l.position = Vector2(8, ys[k])
		l.size = Vector2(192, hs[k])
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(l)


# --------------------------------------------------------------------- Anzeigen
func toggle(open: bool) -> void:
	if open == visible:
		return
	visible = open
	ui.get_tree().paused = open
	Sound.play("ui_open" if open else "ui_close")
	if not open:
		return
	refresh()
	var first: Button = slots.get(String(Game.equipped["weapon"]), null)
	if first == null and not slots.is_empty():
		first = slots.values()[0]
	if first != null:
		ui._quiet_focus = true
		first.grab_focus()
		ui._quiet_focus = false


func refresh() -> void:
	for id in slots:
		var owned := Game.has_item(id)
		var worn: bool = String(Game.equipped[Items.def(id)["slot"]]) == id
		var col := Items.tier_color(id)
		var bg := Color(0.07, 0.09, 0.16, 0.9)
		var border := Color(1, 1, 1, 0.08)
		var width := 2
		if worn:
			bg = col.darkened(0.6)
			border = GameUI.GOLD
			width = 3
		elif owned:
			bg = Color(0.13, 0.18, 0.30, 0.98)
			border = col.darkened(0.2)
		var btn: Button = slots[id]
		for sname in ["normal", "pressed", "disabled"]:
			btn.add_theme_stylebox_override(sname, ui._box(bg, border, width, 10))
		btn.add_theme_stylebox_override("hover", ui._box(bg.lightened(0.12), border, width, 10))
		btn.add_theme_stylebox_override("focus", ui._focus_box())
		(_slot_icons[id] as TextureRect).modulate = Color.WHITE if owned else Color(0.10, 0.13, 0.24, 0.9)   # Silhouette
		(_slot_marks[id] as Label).visible = worn
	for key in ["weapon", "armor"]:
		var id := String(Game.equipped[key])
		var c: Dictionary = cards[key]
		(c["icon"] as TextureRect).texture = Items.icon(id) if id != "" else null
		(c["name"] as Label).text = String(Items.def(id)["name"]) if id != "" else "nichts angelegt"
		(c["name"] as Label).add_theme_color_override("font_color", Items.tier_color(id) if id != "" else GameUI.TEXT_DIM)
		(c["stats"] as Label).text = Items.stats_text(id).replace("  ·  ", "\n") if id != "" else "Rüstungen gibt es als Beute und in Truhen."
	var wd: int = int(Game.weapon_def().get("dmg", 0))
	var ad: int = int(Items.def(String(Game.equipped["armor"])).get("def", 0))
	_set_stat("attack", Game.attack_damage(), "%d Grundwert  +  %d Fähigkeiten  +  %d Waffe" % [Game.BASE_ATTACK, Game._bonus("attack"), wd])
	_set_stat("defence", Game.defence(), "%d Fähigkeiten  +  %d Rüstung" % [Game._bonus("defence"), ad])
	_set_stat("health", Game.max_health(), "%d Grundwert  +  %d Fähigkeiten" % [Game.BASE_MAX_HEALTH, Game._bonus("health")])
	_show_detail(_detail_id if _detail_id != "" else String(Game.equipped["weapon"]))


func _set_stat(key: String, value: int, breakdown: String) -> void:
	(stat_values[key][0] as Label).text = str(value)
	(stat_values[key][1] as Label).text = breakdown


func _show_detail(id: String) -> void:
	_detail_id = id
	var d := Items.def(id)
	if d.is_empty():
		return
	var owned := Game.has_item(id)
	var worn: bool = String(Game.equipped[d["slot"]]) == id
	var icon: TextureRect = detail["icon"]
	icon.texture = Items.icon(id)
	icon.modulate = Color.WHITE if owned else Color(0.10, 0.13, 0.24, 0.9)
	var nm: Label = detail["name"]
	nm.text = String(d["name"]) if owned else "???"
	nm.add_theme_color_override("font_color", Items.tier_color(id) if owned else GameUI.TEXT_DIM)
	(detail["tier"] as Label).text = "%s  ·  %s" % [Items.TIER_NAMES[int(d["tier"])], Items.TYPE_NAMES.get(String(d["type"]), "")]
	(detail["stats"] as Label).text = Items.stats_text(id).replace("  ·  ", "\n") if owned else ""
	(detail["desc"] as Label).text = String(d["desc"]) if owned else "Noch nicht gefunden."
	var action := ""
	if owned:
		if worn:
			action = "Angelegt" if d["slot"] == Items.SLOT_WEAPON else "Angelegt  (Klick: ausziehen)"
		else:
			action = "Klick oder Enter: anlegen"
	(detail["action"] as Label).text = action


func _on_slot_pressed(id: String) -> void:
	if not Game.has_item(id):
		Sound.play("deny")
		return
	if Game.equip(id):
		Sound.play("equip")
	refresh()
