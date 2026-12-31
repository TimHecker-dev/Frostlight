class_name WorldLayout
extends RefCounted
## Die große Karte als Tabellen: Orte, Wege, Dorf, Lager, Ruinen, See und Truhen.
## Hier lässt sich alles verschieben oder ergänzen; world.gd baut die Welt daraus auf.
## Koordinaten in Pixeln: x nach rechts, y nach unten. Ein Prop steht mit dem Fußpunkt auf seiner Position.

const MAP_SIZE := Vector2(3600, 2520)           # gut fünfmal so viel Fläche wie die erste Karte (1600 x 1120)

# Orte
const FIRE_POS := Vector2(1780, 1300)           # Lagerfeuer, hier beginnt man
const CAVE_POS := Vector2(1780, 120)            # Eingang zur Frosthöhle (Norden)
const VILLAGE_POS := Vector2(2740, 1420)        # Mitte des Dorfplatzes (Dorffeuer)
const VILLAGE_BOX := Rect2(-400, -210, 800, 700)   # Dorf samt Feldern, relativ zu VILLAGE_POS (hier wachsen keine Bäume)
const VILLAGE_SAFE_CENTER := Vector2(2740, 1590)   # Schutzzone: Gegner meiden das ganze Dorf
const VILLAGE_SAFE_RADIUS := 480.0
const CAMP_POS := Vector2(760, 1200)            # Jägerlager (mit eigenem Feuer)
const CAMP_SAFE_RADIUS := 92.0
const RUINS_POS := Vector2(840, 1990)           # alte Ruinen im Südwesten
const LAKE_POS := Vector2(2870, 520)            # Eissee im Nordosten
const LAKE_SIZE := Vector2(720, 460)
const POND_POS := Vector2(700, 560)             # kleiner Teich im Nordwesten
const POND_SIZE := Vector2(300, 200)
const BIRCH_POS := Vector2(2980, 2090)          # Birkenhain im Südosten
const SNOWFIELD_POS := Vector2(1800, 2050)      # offenes Schneefeld im Süden

# Wege (Mittellinie und Breite). Auf ihnen und neben ihnen wachsen keine Bäume.
const TRAILS := [
	{"name": "Höhlenweg", "w": 46.0, "pts": [Vector2(1780, 1230), Vector2(1800, 1060), Vector2(1750, 880), Vector2(1810, 680), Vector2(1760, 480), Vector2(1790, 300), Vector2(1780, 170)]},
	{"name": "Dorfweg", "w": 44.0, "pts": [Vector2(1850, 1300), Vector2(2080, 1330), Vector2(2300, 1390), Vector2(2480, 1420), Vector2(2560, 1420)]},
	{"name": "Lagerweg", "w": 40.0, "pts": [Vector2(1710, 1300), Vector2(1480, 1270), Vector2(1220, 1230), Vector2(960, 1210), Vector2(880, 1200)]},
	{"name": "Seeweg", "w": 38.0, "pts": [Vector2(2740, 1240), Vector2(2700, 1060), Vector2(2780, 880), Vector2(2800, 770)]},
	{"name": "Ruinenweg", "w": 38.0, "pts": [Vector2(780, 1290), Vector2(740, 1480), Vector2(800, 1690), Vector2(840, 1770), Vector2(840, 1870)]},
	{"name": "Hainweg", "w": 38.0, "pts": [Vector2(3040, 1510), Vector2(3150, 1600), Vector2(3180, 1760), Vector2(3150, 1900), Vector2(3050, 2010)]},
	{"name": "Feldweg", "w": 38.0, "pts": [Vector2(1780, 1380), Vector2(1800, 1560), Vector2(1770, 1760), Vector2(1800, 1940)]},
	{"name": "Teichweg", "w": 34.0, "pts": [Vector2(760, 1130), Vector2(730, 950), Vector2(715, 730)]},
]

# Truhen im Wald (fester Inhalt, jede nur einmal). Frost-Items gibt es nicht hier, nur in der Frosthöhle.
const CHESTS := [
	{"id": "forest_nw", "pos": Vector2(1450, 1040), "item": "armor_fur"},        # nah am Start, abseits vom Weg
	{"id": "forest_camp", "pos": Vector2(610, 1248), "item": "sword_iron"},      # beim Jägerlager
	{"id": "forest_ruins", "pos": Vector2(770, 2030), "item": "axe_iron"},       # in den Ruinen
	{"id": "forest_lake", "pos": Vector2(2480, 800), "item": "armor_iron"},      # am Westufer des Eissees
	{"id": "forest_grove", "pos": Vector2(3010, 2160), "item": "hammer_iron"},   # im Birkenhain
]

# --------------------------------------------------------------------------------------------
# Häuser: Bild, Kollision (Breite x Höhe am Fuß), Schornstein und Fenster (relativ zum Fußpunkt)
const HOUSES := {
	"cabin": {"tex": "house_cabin", "coll": Vector2(62, 16), "chimney": Vector2(22, -76), "lights": [Vector2(-21, -22), Vector2(20, -22)]},
	"small": {"tex": "house_small", "coll": Vector2(42, 16), "chimney": Vector2(13, -58), "lights": [Vector2(-12, -18)]},
	"shop": {"tex": "house_shop", "coll": Vector2(80, 16), "chimney": Vector2(-24, -78), "lights": [Vector2(-25, -22), Vector2(32, -18)]},
	"barn": {"tex": "house_barn", "coll": Vector2(86, 16), "chimney": Vector2.ZERO, "lights": [Vector2(-30, -22), Vector2(30, -22)]},
}

# Kollision je Prop: Zahl = Kreis-Radius, Vector2 = Rechteck (Breite, Höhe), 0 = man läuft hindurch
const COLL := {
	"well": 11.0, "stall": Vector2(46, 10), "lantern_post": 3.0, "bench": Vector2(28, 6), "snowman": 5.0, "woodpile": Vector2(24, 8),
	"barrel": 5.0, "crate": 6.0, "sack": 0.0, "hay_bale": 8.0, "scarecrow": 3.0, "fence_h": Vector2(30, 5), "fence_v": Vector2(5, 28),
	"tree_birch_a": 4.0, "tree_birch_b": 3.5, "tree_dead": 4.0, "bush": 5.0, "bush_berry": 5.0, "log": Vector2(28, 6), "stump": 5.0,
	"boulder_a": 14.0, "boulder_b": 11.0, "reeds": 0.0, "mushroom": 0.0, "frost_flower": 0.0, "sapling": 0.0,
	"tent_a": Vector2(34, 12), "tent_b": Vector2(26, 10), "drying_rack": Vector2(32, 6), "log_seat": Vector2(22, 6),
	"pillar_a": 7.0, "pillar_b": 7.0, "standing_stone": 6.0, "rune_stone": 10.0, "fishing_hut": Vector2(30, 14), "stool": 3.0,
	"ice_hole": 0.0, "bucket": 0.0,
}

# --------------------------------------------------------------------------------------------
# Dorf (alles relativ zu VILLAGE_POS = Dorffeuer). Der Dorfweg kommt von Westen auf den Platz zu.
const VILLAGE_HOUSES := [
	{"kind": "shop", "off": Vector2(60, -96)},                 # Händler-Haus: Markise und Münzschild
	{"kind": "cabin", "off": Vector2(-210, -96)},
	{"kind": "small", "off": Vector2(250, -112)},
	{"kind": "cabin", "off": Vector2(-250, 160), "tint": Color(0.96, 0.94, 1.0)},
	{"kind": "small", "off": Vector2(255, 150), "tint": Color(1.0, 0.96, 0.92)},
	{"kind": "barn", "off": Vector2(-6, 236)},                 # Scheune
]
const VILLAGE_PROPS := [
	{"t": "well", "o": Vector2(-124, -6)},
	{"t": "stall", "o": Vector2(150, 2)},
	{"t": "bench", "o": Vector2(-62, 74)}, {"t": "bench", "o": Vector2(62, 76)},
	{"t": "snowman", "o": Vector2(212, 72)}, {"t": "snowman", "o": Vector2(-186, 96)},
	{"t": "lantern_post", "o": Vector2(-96, -52)}, {"t": "lantern_post", "o": Vector2(108, -58)}, {"t": "lantern_post", "o": Vector2(-148, 118)},
	{"t": "lantern_post", "o": Vector2(150, 112)}, {"t": "lantern_post", "o": Vector2(-330, -50)}, {"t": "lantern_post", "o": Vector2(-330, 28)},
	{"t": "barrel", "o": Vector2(-22, -90)}, {"t": "crate", "o": Vector2(2, -88)}, {"t": "sack", "o": Vector2(-36, -86)},
	{"t": "crate", "o": Vector2(186, 8)}, {"t": "barrel", "o": Vector2(122, 22)}, {"t": "sack", "o": Vector2(196, -4)},
	{"t": "woodpile", "o": Vector2(-166, -62)}, {"t": "woodpile", "o": Vector2(306, -92)}, {"t": "woodpile", "o": Vector2(-296, 150)},
	{"t": "hay_bale", "o": Vector2(-84, 232)}, {"t": "hay_bale", "o": Vector2(76, 236)}, {"t": "hay_bale", "o": Vector2(100, 252)},
	{"t": "barrel", "o": Vector2(318, 160)}, {"t": "crate", "o": Vector2(300, 172)},
	{"t": "frost_flower", "o": Vector2(-60, -64)}, {"t": "frost_flower", "o": Vector2(98, -44)}, {"t": "mushroom", "o": Vector2(-258, 112)},
]
# Felder: Mitte, Feldfrucht. Jedes Feld besteht aus 3 x 3 Ackerstücken (192 x 120 px) mit Zaun.
const VILLAGE_FIELDS := [
	{"o": Vector2(-222, 388), "crop": "cabbage"},
	{"o": Vector2(10, 428), "crop": "pumpkin", "scarecrow": true},
	{"o": Vector2(240, 380), "crop": "carrot"},
]
const COBBLE_TILES := Rect2i(-3, -2, 6, 4)     # Pflaster des Dorfplatzes in 64-px-Kacheln, relativ zu VILLAGE_POS + (0, 30)

# --------------------------------------------------------------------------------------------
# Jägerlager (relativ zu CAMP_POS = Feuer)
const CAMP_PROPS := [
	{"t": "tent_a", "o": Vector2(-98, -36)}, {"t": "tent_b", "o": Vector2(94, -44)}, {"t": "drying_rack", "o": Vector2(-6, -84)},
	{"t": "log_seat", "o": Vector2(-52, 20)}, {"t": "log_seat", "o": Vector2(50, 22)}, {"t": "log_seat", "o": Vector2(2, 56)},
	{"t": "barrel", "o": Vector2(126, 6)}, {"t": "crate", "o": Vector2(142, 20)}, {"t": "sack", "o": Vector2(114, 28)},
	{"t": "lantern_post", "o": Vector2(72, -70)}, {"t": "woodpile", "o": Vector2(-150, -8)}, {"t": "mushroom", "o": Vector2(-120, 60)},
]

# Ruinen (relativ zu RUINS_POS = Runenstein in der Mitte)
const RUINS_PROPS := [
	{"t": "rune_stone", "o": Vector2(0, 8)},
	{"t": "standing_stone", "o": Vector2(0, -118)}, {"t": "standing_stone", "o": Vector2(104, -58)}, {"t": "standing_stone", "o": Vector2(104, 66)},
	{"t": "standing_stone", "o": Vector2(0, 124)}, {"t": "standing_stone", "o": Vector2(-104, 68)}, {"t": "standing_stone", "o": Vector2(-104, -56)},
	{"t": "pillar_a", "o": Vector2(-186, -86)}, {"t": "pillar_a", "o": Vector2(196, 40)}, {"t": "pillar_b", "o": Vector2(-70, 176)},
	{"t": "pillar_b", "o": Vector2(150, -142)}, {"t": "mushroom", "o": Vector2(60, 24)}, {"t": "mushroom", "o": Vector2(-44, 50)},
	{"t": "frost_flower", "o": Vector2(24, -40)}, {"t": "frost_flower", "o": Vector2(-30, -20)},
]
const RUINS_ARCH_OFF := Vector2(0, -176)            # zerfallener Bogen am Nordeingang (der Weg führt hindurch)

# Eissee (relativ zu LAKE_POS = Mitte)
const LAKE_PROPS := [
	{"t": "fishing_hut", "o": Vector2(70, -26)}, {"t": "ice_hole", "o": Vector2(-120, 64)}, {"t": "ice_hole", "o": Vector2(-190, -30)},
	{"t": "ice_hole", "o": Vector2(130, 112)}, {"t": "stool", "o": Vector2(-98, 80)}, {"t": "bucket", "o": Vector2(-146, 76)},
	{"t": "stool", "o": Vector2(48, 24)}, {"t": "log_seat", "o": Vector2(-30, 258)}, {"t": "lantern_post", "o": Vector2(30, 262)},
]
const POND_PROPS := [
	{"t": "bench", "o": Vector2(-20, 120)}, {"t": "stool", "o": Vector2(-60, 14)}, {"t": "ice_hole", "o": Vector2(-70, 20)},
	{"t": "lantern_post", "o": Vector2(40, 124)},
]

# Wegweiser: Ort und Beschriftung (jede Zeile ein Ziel)
const SIGNS := [
	{"pos": Vector2(1850, 1226), "lines": ["Frosthöhle  ↑", "Dorf  →", "←  Jägerlager", "Schneefeld  ↓"]},
	{"pos": Vector2(2470, 1462), "lines": ["Dorf Birkenfeld"]},
	{"pos": Vector2(958, 1250), "lines": ["Jägerlager"]},
	{"pos": Vector2(870, 1852), "lines": ["Alte Ruinen"]},
	{"pos": Vector2(2760, 800), "lines": ["Eissee"]},
	{"pos": Vector2(3030, 1990), "lines": ["Birkenhain"]},
]
