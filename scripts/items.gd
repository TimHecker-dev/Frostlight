class_name Items
extends RefCounted
## Alle Items des Spiels als Tabelle. Ein neues Item ist ein neuer Eintrag in DEFS (plus Symbol art/items/<id>.png).
##   slot: "weapon" oder "armor"            tier: 1 = einfach, 2 = Eisen, 3 = Frost
##   Waffen:   dmg = Schaden-Bonus (kommt zu Grundwert und Angriffs-Fähigkeiten dazu)
##             reach / arc / time / hit_at = Reichweite (px), Öffnungswinkel (Grad), Dauer und Trefferzeitpunkt (s) des Schlags
##             impact = Wucht beim Treffer (Wackeln, kurzer Stillstand), swing_pitch = Tonhöhe des Schlag-Geräuschs
##   Die Waffenarten: Schwert = schnell, wenig Schaden | Axt = mittel, breiter Bogen, mehr Schaden | Hammer = langsam, am meisten Schaden
##   Rüstung:  def = Verteidigung (kommt zu den Fähigkeiten dazu)
##   price:    für den späteren Händler

const SLOT_WEAPON := "weapon"
const SLOT_ARMOR := "armor"
const START_WEAPON := "sword_rusty"

const TIER_NAMES := {1: "Einfach", 2: "Eisen", 3: "Frost"}
const TYPE_NAMES := {"sword": "Schwert", "axe": "Axt", "hammer": "Hammer", "armor": "Rüstung"}
const TIER_COLORS := {
	1: Color(0.92, 0.70, 0.48),
	2: Color(0.80, 0.86, 0.94),
	3: Color(0.58, 0.90, 1.00),
}

const DEFS := {
	"sword_rusty": {
		"name": "Rostiges Schwert", "slot": "weapon", "type": "sword", "tier": 1, "price": 15,
		"dmg": 0, "reach": 26.0, "arc": 140.0, "time": 0.36, "hit_at": 0.10,
		"sprite": "res://art/weapons/sword_rust.png", "tint": Color(1.0, 0.90, 0.78),
		"desc": "Alt und rostig, aber es schlägt noch zu.",
	},
	"sword_iron": {
		"name": "Eisenschwert", "slot": "weapon", "type": "sword", "tier": 2, "price": 80,
		"dmg": 4, "reach": 26.0, "arc": 140.0, "time": 0.36, "hit_at": 0.10,
		"sprite": "res://art/weapons/sword_iron.png", "tint": Color(1.0, 1.0, 1.0),
		"desc": "Solides Eisen. Liegt gut in der Hand.",
	},
	"sword_frost": {
		"name": "Frostschwert", "slot": "weapon", "type": "sword", "tier": 3, "price": 300,
		"dmg": 8, "reach": 28.0, "arc": 150.0, "time": 0.34, "hit_at": 0.09,
		"sprite": "res://art/weapons/sword_frost.png", "tint": Color(0.72, 0.95, 1.0),
		"desc": "Eisblau und eiskalt. Schneidet fast ohne Widerstand.",
	},
	"axe_iron": {
		"name": "Eisenaxt", "slot": "weapon", "type": "axe", "tier": 2, "price": 110,
		"dmg": 8, "reach": 25.0, "arc": 170.0, "time": 0.44, "hit_at": 0.15, "impact": 1.4, "swing_pitch": 0.9,
		"sprite": "res://art/weapons/axe_iron.png", "tint": Color(1.0, 1.0, 1.0),
		"desc": "Etwas langsamer als ein Schwert, dafür schlägt sie einen breiten Bogen.",
	},
	"axe_frost": {
		"name": "Frostaxt", "slot": "weapon", "type": "axe", "tier": 3, "price": 380,
		"dmg": 14, "reach": 27.0, "arc": 180.0, "time": 0.41, "hit_at": 0.14, "impact": 1.5, "swing_pitch": 0.9,
		"sprite": "res://art/weapons/axe_frost.png", "tint": Color(0.72, 0.95, 1.0),
		"desc": "Eis auf der Schneide. Fegt Gegner in einem weiten Bogen davon.",
	},
	"hammer_iron": {
		"name": "Eisenhammer", "slot": "weapon", "type": "hammer", "tier": 2, "price": 140,
		"dmg": 20, "reach": 27.0, "arc": 120.0, "time": 0.66, "hit_at": 0.27, "impact": 2.2, "swing_pitch": 0.75,
		"sprite": "res://art/weapons/hammer_iron.png", "tint": Color(1.0, 1.0, 1.0),
		"desc": "Langsam, aber jeder Treffer sitzt. Der Boden bebt.",
	},
	"hammer_frost": {
		"name": "Frosthammer", "slot": "weapon", "type": "hammer", "tier": 3, "price": 450,
		"dmg": 28, "reach": 29.0, "arc": 130.0, "time": 0.62, "hit_at": 0.25, "impact": 2.4, "swing_pitch": 0.75,
		"sprite": "res://art/weapons/hammer_frost.png", "tint": Color(0.72, 0.95, 1.0),
		"desc": "Ein Kopf aus massivem Eis. Selbst der Winterschläfer würde das spüren.",
	},
	"armor_fur": {
		"name": "Pelzrüstung", "slot": "armor", "type": "armor", "tier": 1, "price": 40, "def": 1,
		"desc": "Dicker Pelz hält den Wind ab. Warm und kuschelig.",
	},
	"armor_iron": {
		"name": "Eisenrüstung", "slot": "armor", "type": "armor", "tier": 2, "price": 120, "def": 2,
		"desc": "Schwer und robust. Klirrt bei jedem Schritt.",
	},
	"armor_frost": {
		"name": "Frostrüstung", "slot": "armor", "type": "armor", "tier": 3, "price": 400, "def": 4,
		"desc": "Aus Kristallen des Winterschläfers gefertigt.",
	},
}

# Anordnung im Inventar: Überschrift und die Items der Zeile (in Stufen-Reihenfolge)
const ROWS := [
	["Schwerter", ["sword_rusty", "sword_iron", "sword_frost"]],
	["Äxte", ["axe_iron", "axe_frost"]],
	["Hämmer", ["hammer_iron", "hammer_frost"]],
	["Rüstungen", ["armor_fur", "armor_iron", "armor_frost"]],
]

# Beute: Grundchance je Gegnerart. Jeder Gegner ohne Beute erhöht die Chance etwas (bis PITY_MAX),
# damit es keine endlosen Durststrecken gibt. Nach einem Fund geht sie wieder auf den Grundwert.
const DROP_CHANCE := {"blob": 0.06, "wisp": 0.06, "fox": 0.09, "hedgehog": 0.11, "snowman": 0.13}
const PITY_STEP := 0.012
const PITY_MAX := 0.18
# Was fallen kann (Item -> ab welcher Spielerstufe). Bereits besessene fallen nie. Frost-Items stehen hier
# absichtlich nicht drin: die gibt es nur in der Frosthöhle.
const DROP_POOL := {"armor_fur": 1, "sword_iron": 3, "axe_iron": 3, "armor_iron": 4, "hammer_iron": 5}


static func def(id: String) -> Dictionary:
	return DEFS.get(id, {})


static func tier_color(id: String) -> Color:
	return TIER_COLORS.get(int(def(id).get("tier", 1)), Color.WHITE)


static func icon(id: String) -> Texture2D:
	var path := "res://art/items/%s.png" % id
	return load(path) if ResourceLoader.exists(path) else null


## Kurzer Werte-Text, z. B. "Schaden +4 · Reichweite 26 · Tempo normal".
static func stats_text(id: String) -> String:
	var d := def(id)
	if d.is_empty():
		return ""
	if d["slot"] == SLOT_ARMOR:
		return "Verteidigung +%d" % int(d["def"])
	var t := float(d["time"])
	var speed := "schnell" if t <= 0.37 else ("mittel" if t <= 0.50 else "langsam")
	return "Schaden +%d  ·  Reichweite %d  ·  Tempo %s" % [int(d["dmg"]), int(d["reach"]), speed]


## Würfelt die Beute eines besiegten Gegners. Leerer Text = nichts gefallen.
static func roll_drop(kind: String, level: int, owned: Array, pity := 0) -> String:
	var chance := float(DROP_CHANCE.get(kind, 0.06)) + minf(PITY_MAX, PITY_STEP * pity)
	if randf() >= chance:
		return ""
	var options: Array[String] = []
	for id in DROP_POOL:
		if level >= int(DROP_POOL[id]) and not owned.has(id):
			options.append(id)
	if options.is_empty():
		return ""
	return options[randi() % options.size()]


## Item einsammeln, mit allen Rückmeldungen (Klang, Text, Hinweis). Gibt true zurück, wenn es neu war.
## Etwas, das man schon hat, wird in ein paar Erfahrungspunkte umgetauscht.
static func collect(id: String, from: Node, pos: Vector2) -> bool:
	var d := def(id)
	if d.is_empty():
		return false
	var col := tier_color(id)
	var ui := from.get_tree().get_first_node_in_group("ui") as GameUI
	if Game.add_item(id):
		Sound.play("pickup")
		Fx.text(from, pos + Vector2(0, -26), String(d["name"]), col, 22, 1.6)
		Fx.burst(from, pos + Vector2(0, -8), col, 14, 0.6, 70.0)
		if ui != null:
			var worn: bool = String(Game.equipped[d["slot"]]) == id
			ui.announce("%s gefunden%s   (Inventar: I)" % [d["name"], " und angelegt" if worn else ""], col)
		return true
	var xp := 10 * int(d["tier"]) + 10
	Game.add_xp(xp)
	Sound.play("pickup")
	Fx.text(from, pos + Vector2(0, -26), "+%d EP" % xp, Color(1.0, 0.86, 0.42), 20, 1.2)
	if ui != null:
		ui.announce("%s hattest du schon: +%d EP" % [d["name"], xp], Color(1.0, 0.86, 0.42))
	return false
