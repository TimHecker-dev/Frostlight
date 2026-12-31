# Frostlicht – gemütliches Schnee-Abenteuer (Prototyp)

Ein kleines Top-Down-2D-Spiel für Godot 4. Du wanderst in der Dämmerung durch einen verschneiten Wald, kämpfst gegen
fünf Arten von Frostgegnern und verbesserst **Leben, Angriff und Verteidigung** im Fähigkeitenbaum. Am Lagerfeuer bist du
sicher. Im Norden wartet die **Frosthöhle** mit einem Boss: dem **Winterschläfer**.

## Starten

1. **Godot 4.7** (Standard-Version, nicht „.NET") von godotengine.org laden. Getestet mit 4.7.2.
2. Godot starten → **Importieren** → die Datei `project.godot` auswählen.
3. **F5** drücken (oder oben rechts auf ▶). Beim ersten Öffnen importiert Godot kurz Bilder und Klänge.

## Steuerung

| Aktion | Taste |
|---|---|
| Laufen | WASD oder Pfeiltasten (Controller ist eingebaut, aber noch ungetestet) |
| **Sprinten** | **Shift** halten (Controller: rechte Schultertaste / Stick drücken) |
| **Ausweichen (Dash)** | **Strg**, **Q** oder **Rechtsklick** (Controller: linke Schultertaste) |
| Zuschlagen | Leertaste, J oder Linksklick (mit der Maus zielst du) |
| Benutzen (Höhle betreten, Truhe öffnen) | **E** (Controller: B) |
| **Inventar** | **I** (Controller: Select) |
| Fähigkeitenbaum | K |
| Pause (mit Lautstärke-Reglern) | Esc oder P |
| Vollbild | F11 |
| Test: sofort eine Stufe aufsteigen | F9 |
| Test: direkt in die Frosthöhle | F10 |

## Spielprinzip

- Besiegte Gegner geben Erfahrung. Jede neue **Stufe** gibt 1 **Fähigkeitspunkt** und heilt dich voll.
- Im Fähigkeitenbaum (K) hat jeder Ast vier Stufen: Lebenskraft, Schlagkraft, Standfestigkeit.
  „Zurücksetzen" gibt alle Punkte kostenlos zurück. **Verteidigung** zieht von jedem Treffer flach Schaden ab.
- **Sprint und Ausdauer:** Sprinten ist 65 % schneller, kostet aber Ausdauer (der türkise Balken unter dem Leben,
  ca. 3 Sekunden am Stück). Sie erholt sich von selbst. Wirst du völlig außer Puste, geht es erst weiter, wenn
  wieder ein Drittel da ist (Balken wird orange). Zuschlagen bricht den Sprint ab.
  Beim Sprinten rennt die Figur richtig: vorgeneigt, Arme angewinkelt und der Schal weht nach hinten. Gehen hat einen ruhigeren Zyklus.
  Die Bilder wechseln nach zurückgelegter Strecke (die Füße rutschen nicht), Fußspuren und Schrittgeräusche kommen genau beim Aufsetzen.
- **Ausweich-Dash:** Ein kurzer, schneller Schritt (ca. 68 Pixel) in die Richtung, in die du gerade läufst, also seitwärts, wenn du
  seitwärts hältst. Ohne Richtung geht es kurz nach hinten. Dabei bist du unverwundbar (ein Treffer geht mit „Ausgewichen!" ins
  Leere), kommst durch Gegner hindurch und brichst einen laufenden Schlag ab. Er kostet keine Ausdauer, hat aber 0,65 Sekunden
  Pause. Die kleine blaue Leiste unter der Ausdauer zeigt, wann er wieder bereit ist. Drückst du kurz davor, wird der Dash vorgemerkt.
- Am **Lagerfeuer** heilst du dich, und Gegner trauen sich nicht in den Feuerschein.
- Wirst du erschöpft, wachst du am Lagerfeuer wieder auf (kein Fortschrittsverlust).

### Die Karte: Orte, Wege und das Dorf

Die Welt ist **3600 x 2520 Pixel** groß (gut fünfmal so viel Fläche wie die erste Karte) und hat verschiedene Gebiete. Die Wege sind als festgetretener
Schnee sichtbar, an den Hauptwegen stehen Laternen, und Wegweiser nennen die Ziele. Alle Orte sind zu Fuß erreichbar.

| Ort | Wo | Was es dort gibt |
|---|---|---|
| **Lagerfeuer** (Start) | Mitte | heilt, Gegner meiden es; Wegweiser in alle Richtungen, Wege in vier Richtungen |
| **Frosthöhle** | Norden, langer Höhlenweg | Boss; entlang des Wegs die **Frostzone** mit leuchtenden Eiskristallen und toten Bäumen |
| **Dorf Birkenfeld** | Osten, Dorfweg | sechs Holzhäuser (darunter das **Händler-Haus** mit Markise und Münzschild, eine Scheune), gepflasterter Platz mit **Dorffeuer** (heilt), Brunnen, Marktstand, Bänke, Schneemänner, Laternen, drei **Felder** (Kohl, Kürbis, Möhren) mit Zaun und Vogelscheuche |
| **Eissee** | Nordosten, Seeweg vom Dorf | man kann über das Eis laufen; Fischerhütte, Eislöcher, Schilf, Bank |
| **Jägerlager** | Westen, Lagerweg | Zelte, eigenes Feuer (heilt), Trockengestell, Truhe |
| **Alte Ruinen** | Südwesten, Ruinenweg | Kreis aus leuchtenden Stehsteinen, Runenstein, zerfallener Bogen am Eingang, Truhe |
| **Teich** | Nordwesten | kleiner zugefrorener Teich mit Bank |
| **Birkenhain** | Südosten, Hainweg | Wald aus Birken, Beerensträucher, Truhe |
| **Schneefeld** | Süden, Feldweg | offene Fläche mit wenig Bäumen und Schneemännern |

Dazwischen ist Wald, der nicht überall gleich dicht ist: offene Flächen, lichter Wald und dichtes Dickicht, dazu Kiefern, Birken und tote Bäume, Büsche
(auch mit Beeren), Felsen, Findlinge, Baumstämme, Stümpfe, Pilze und Blumen. Die Welt ist bei jedem Start gleich.

- **Schutzzonen:** Im Dorf (der ganze Ort samt Feldern) und im Jägerlager greifen Gegner nicht an und werden hinausgedrängt. Dort tauchen auch keine neuen auf.
- **Felder und später Essen:** Jede Feldpflanze steht in der Gruppe `crops` (Meta `crop` = Kohl, Kürbis oder Möhre), daran lässt sich später das Ernten anknüpfen.
- **Truhen:** fünf Stück an verschiedenen Orten (nah am Start, im Jägerlager, in den Ruinen, am Eissee, im Birkenhain).
- **Orte verschieben oder ergänzen:** alles steht als Tabellen in `scripts/world_layout.gd` (Orte, Wege, Dorfhäuser, Props mit Position, Felder, Wegweiser, Truhen).

### Items, Waffen und Rüstung

Mit **I** öffnest du das **Inventar**: links siehst du, was du trägst, und deine Werte, in der Mitte alle Items als Sammlung
(noch nicht gefundene als Silhouette), rechts die Details. Klick oder Enter legt ein Item an, eine Rüstung ziehst du mit demselben Klick wieder aus.
Jedes Item gibt es nur einmal. Du trägst **eine Waffe** und **eine Rüstung**. Die Waffe gibt Schaden **zusätzlich** zu deinen Angriffs-Fähigkeiten,
die Rüstung Verteidigung zusätzlich zu den Fähigkeiten. Beim Schlagen siehst du die Waffe schwingen, jede Waffe bestimmt Reichweite, Winkel und Tempo des Schlags.

Drei Waffenarten mit eigenem Gefühl: Das **Schwert** ist am schnellsten, macht aber etwas weniger Schaden. Die **Axt** schlägt etwas langsamer, mit
besonders breitem Bogen und mehr Schaden. Der **Hammer** ist am langsamsten, macht aber den meisten Schaden pro Treffer und hat die meiste Wucht
(Bildschirmwackeln, kurzer Stillstand, Staub am Boden). Auf die Sekunde gerechnet liegen alle drei dicht beieinander, schwere Waffen sind also
nicht einfach besser, nur anders. Beim Hammer und der Axt dauert es etwas, bis der Schlag trifft.

| Item | Stufe | Schaden / Verteidigung | Tempo | Woher |
|---|---|---|---|---|
| Rostiges Schwert | Einfach | +0 (das Startschwert) | schnell | von Anfang an |
| Eisenschwert | Eisen | +4 | schnell | Truhe im Wald, Beute ab Stufe 3 |
| Frostschwert | Frost | +8, Reichweite 28, Eisfunken | schnell | Frosthöhle |
| Eisenaxt | Eisen | +8, Bogen 170 Grad | mittel | Truhe im Wald, Beute ab Stufe 3 |
| Frostaxt | Frost | +14, Bogen 180 Grad | mittel | Frosthöhle |
| Eisenhammer | Eisen | +20, Bogen 120 Grad | langsam | Truhe im Wald, Beute ab Stufe 5 |
| Frosthammer | Frost | +28, Bogen 130 Grad | langsam | Frosthöhle |
| Pelzrüstung | Einfach | Verteidigung +1 | | Truhe im Wald, Beute |
| Eisenrüstung | Eisen | Verteidigung +2 | | Truhe im Wald, Beute ab Stufe 4 |
| Frostrüstung | Frost | Verteidigung +4 | | Frosthöhle |

**Der Avatar trägt die Rüstung:** Es gibt vier Looks. Ohne Rüstung siehst du den Standard-Look (rote Mütze, oranger Schal, blauer Mantel). Die
Pelzrüstung macht daraus einen Fellmantel mit Fellmütze, die Eisenrüstung eine Stahlrüstung mit Helm und rotem Busch, die Frostrüstung einen
Eis-Look mit Kristallen. Der Look wechselt sofort beim Anlegen (Stehen, Gehen, Sprinten und Dash sehen jeweils passend aus).

- **Beute von Gegnern:** Besiegte Gegner lassen mit etwas Glück ein Item fallen (Fuchs, Igel und Schneemann etwas öfter als Blobs).
  Wer lange Pech hat, bekommt eine kleine Chance-Hilfe. Besessenes fällt nie noch einmal, Frost-Items fallen nie. Einfach drüberlaufen zum Aufheben.
  Liegengebliebene Beute verschwindet, wenn du das Gebiet verlässt.
- **Truhen im Wald:** fünf Stück, mit **E** öffnen. Einmal geöffnet, bleiben sie offen. Wer den Inhalt schon hat, bekommt stattdessen ein paar Erfahrungspunkte.
- **Frosthöhle:** Sobald der Winterschläfer besiegt ist, tauchen kurz darauf vier Eistruhen auf (Frostschwert, Frostaxt, Frosthammer, Frostrüstung).

### Die Gegner

Alle holen vor dem Angriff aus (gelbes „!"), und sie werden mit deiner Stufe stärker. Neue Arten tauchen nach und nach auf:

| Gegner | ab Stufe | Verhalten | Tipp |
|---|---|---|---|
| Frostblob | 1 | langsam, springt zu | gerade Angriffe, gut zu treffen |
| Schneegeist | 1 | schnell und zerbrechlich | zuerst ausschalten |
| Frostfuchs | 2 | umkreist dich, springt blitzschnell zu, huscht zurück | im Zurückhuschen treffen |
| Eisigel | 3 | rollt sich ein und rast los | ausweichen, benommen trifft man ihn 60 % härter; im Ball nur 40 % Schaden |
| Schneemann | 3 | wirft langsame Schneebälle, hält Abstand | Schneebälle **wegschlagen** oder ausweichen |

### Frosthöhle und Boss

Im Norden führt der lange Höhlenweg (Wegweiser am Lagerfeuer, ab Stufe 3 ein Hinweis) zum **Höhleneingang**. Mit **E** geht es hinein.
Dort schläft **Der Winterschläfer**, ein riesiger Bär. Er wacht auf, wenn du ihm zu nahe kommst oder ihn angreifst.

- **Pranken-Hieb:** roter Kegel vor ihm. Seitlich herausdashen oder -laufen, bevor er zuschlägt.
- **Sprung:** roter Kreis am Boden. Dort landet er (in der Luft ist er unverwundbar, danach müde und verwundbar). Während er in der Luft ist, aus dem Kreis dashen.
- **Eissplitter:** ein Ring aus Splittern. In die Lücken stellen, hindurchdashen oder hinter einer Kristallsäule in Deckung gehen.
- **Unter der Hälfte seines Lebens wird er wütend:** schneller, kürzere Pausen, größere Splitter-Wellen, zwei Frostblobs kommen dazu.
- Solange er kämpft, ist der Ausgang zugefroren. Stirbst du, wachst du am Lagerfeuer auf, der Boss ist beim nächsten Mal wieder ausgeruht.
- **Belohnung:** Erfahrung, volle Heilung und **2 Fähigkeitspunkte**. Danach schläft er friedlich wieder ein.

## Klang und Musik

Alles ist selbst synthetisiert (keine fremden Samples, keine Lizenzfragen) und liegt in `audio/`.

- **Musik im Wald** (`music_calm.ogg`, 1:56): F-Dur, 66 BPM, weiche Akkorde, gezupfte Harfe, Klangteppich, Spieluhr-Melodie in der
  zweiten Runde und leises „Schnee-Funkeln". Dazu eine **Gefahr-Ebene** (`music_alert.ogg`), die leise einblendet, wenn Gegner hinter dir her sind.
- **Boss-Musik** (`music_boss.ogg`, 1:23): D-Moll (die Moll-Variante von F-Dur), 92 BPM, Marimba-Antrieb und weiche Trommeln.
  Wird der Boss wütend, kommt eine zusätzliche **Wut-Ebene** (`music_boss_rage.ogg`) dazu. Die Musik blendet beim Betreten
  des Kampfes über und nach dem Sieg zurück.
- **Ambiente:** Wind (am Lagerfeuer leiser) und räumliches Feuerknistern.
- **Effekte:** Schritte, Sprint, Dash, Schläge, Items aufheben, Truhen, Anlegen, alle Gegner, der Boss (Brüllen, Hieb, Aufprall, Splitter), Level-up, Fähigkeiten,
  Heilen, Tod, Sieg, Portal und alle Menütöne. Effekte von Gegnern kommen räumlich (links/rechts, leiser mit Abstand).
- **Menü:** Bei Pause und im Fähigkeitenbaum klingen Musik und Wind gedämpft.
- **Lautstärke:** Regler im Pause-Menü (Esc), werden gespeichert (`user://settings.cfg`). Feinabstimmung: Konstanten oben in `scripts/audio.gd`.

Neu erzeugen oder anpassen: `python3 tools/make_audio.py` (benötigt `pip install numpy soundfile`; einzeln: `music`, `boss`, `ambience`, `sfx`).
Tonart, Tempo, Akkorde und Melodien stehen im Skript. Eine Melodienote, die nicht zum Akkord passt, bricht das Skript mit einer Meldung ab.

## Wo ändere ich was?

| Datei | Inhalt |
|---|---|
| `scripts/game_state.gd` | Grundwerte, **Fähigkeitenbaum**, Erfahrungskurve, Tastenbelegung |
| `scripts/player.gd` | Lauf- und **Sprint-Tempo, Ausdauer, Dash** (Weite, Dauer, Unverwundbarkeit, Pause), Schlagreichweite/-winkel/-dauer, **Animationstakt** (`WALK_CYCLE`, `RUN_CYCLE`: Pixel pro Zyklus, kleiner = schnelleres Beinwechseln) |
| `scripts/enemy.gd` | Gegnerarten (`KINDS`: Leben, Schaden, Tempo, Aggro-Reichweite, Verhalten …) |
| `scripts/world_layout.gd` | **Alle Orte, Wege, Dorf, Lager, Ruinen, See, Wegweiser und Truhen** als Tabellen, Kartengröße (`MAP_SIZE`) |
| `scripts/world.gd` | Aufbau der Welt aus den Tabellen, Anzahl Bäume, Felsen und Büsche (`TREE_TARGET` ...), Waldverteilung, **welche Gegner ab welcher Stufe** (`KIND_TABLE`), Gegner-Nachschub |
| `scripts/boss.gd` | **Boss**: Leben, Schaden, Warnzeiten, Splitterzahl, Wut-Phase (Konstanten oben) |
| `scripts/arena.gd` | Frosthöhle: Größe, Kristallsäulen, Ablauf des Kampfes und der Belohnung |
| `scripts/portal.gd`, `scripts/scenes.gd` | Durchgänge und Gebietswechsel mit Überblenden |
| `scripts/projectile.gd` | Schneebälle und Eissplitter |
| `scripts/campfire.gd` | Flammen, Heilung, Knistern |
| `scripts/audio.gd` | **Sound-Manager**: Lautstärken, Musik-Ebenen, Boss-Musik, Menü-Dämpfung |
| `scripts/snowfall.gd`, `shaders/*.gdshader` | Schnee, Vignette/Dunst, Polarlicht |
| `scripts/ui.gd` | Oberfläche: HUD, Ausdauer, Boss-Leiste, Fähigkeitenbaum, Pause, Tod-Bildschirm |
| `scripts/items.gd` | **Alle Items** (Werte, Namen, Beschreibung, Preis; Tempo, Bogen und Wucht der Waffen), Beute-Chancen (`DROP_CHANCE`, `DROP_POOL`) |
| `scripts/inventory_ui.gd` | Das Inventar-Menü (Taste I) |
| `scripts/pickup.gd`, `scripts/chest.gd` | Beute am Boden und Truhen |
| `scenes/*.tscn` | Spieler, Gegner, Boss, Lagerfeuer, Portal, Geschoss, Wald (`main`) und Höhle (`arena`) |

Eine neue Gegnerart: Eintrag in `KINDS` (`scripts/enemy.gd`) ergänzen, ein Bild unter `art/` ablegen, in `KIND_TABLE` (`scripts/world.gd`) einplanen.
Ein neues Item: Eintrag in `DEFS` (`scripts/items.gd`), Symbol `art/items/<id>.png` (16 x 16) und bei Waffen ein Bild `art/weapons/…` (Klinge nach oben, Griff unten).
Bei einer neuen Rüstung kommen drei Bildtabellen `art/skins/<id>_idle.png`, `_walk.png` und `_run.png` dazu (gleiche Aufteilung wie beim Standard-Look),
dann trägt der Avatar sie automatisch. Waffen-Feeling stellst du mit `time`, `hit_at`, `arc`, `reach`, `dmg` und `impact` ein.
In `ROWS` bestimmst du, wo es im Inventar steht, in `DROP_POOL` ob und ab welcher Stufe es fällt, Truhen stehen in `CHESTS` (`world.gd`) und `REWARD_CHESTS` (`arena.gd`).
Als Verhalten stehen `lunge`, `pounce`, `ranged` und `roller` zur Wahl.

## Automatische Tests

Im Ordner `tests/` liegen Prüfungen, die das Spiel ohne Fenster durchspielen (Grundspiel, Sprint, Dash, alle Gegnerarten, Bosskampf,
Gebietswechsel, Klang, Lauf-/Sprintbilder, Items). Aufruf zum Beispiel:

```
godot --headless --fixed-fps 60 --path . res://tests/all_test.tscn
```

Die anderen: `map_test` (Karte, Dorf, Erreichbarkeit), `items_test`, `skin_test`, `anim_test`, `soak_test` (eine Minute Zufallseingaben), `dash_test`, `dash_boss_test`, `boss_test`, `area_test`. Am Ende steht „ALLES OK" oder die Liste der Fehler.
Nach Änderungen an Zahlen oder Skripten ist das ein schneller Sicherheitscheck.

## Eigene Grafiken

Alle Bilder in `art/` sind Platzhalter, die `tools/make_art.py` per Code zeichnet (benötigt `pip install pillow`).
Du kannst jede Datei einfach unter gleichem Namen durch eigene Pixelart ersetzen. Bei Figuren und Bäumen liegt der
Fußpunkt am unteren Bildrand. `player.png` ist ein Streifen mit drei Standbildern (vorn, hinten, seitlich). Für Bewegung gibt es zwei Tabellen mit je drei Zeilen
(vorn, hinten, seitlich nach rechts; links wird gespiegelt): `player_walk.png` mit 4 Bildern pro Zeile (Gehen) und `player_run.png`
mit 6 (Sprint). Alle Bilder sind 24 x 32 Pixel groß und stehen auf derselben Grundlinie. Items: `art/items/` (Symbole), `art/weapons/`
(Waffe beim Schlagen), `art/skins/` (Avatar-Looks der drei Rüstungen), `art/world/` (Häuser, Dorf-Props, Natur, Lager, Ruinen, Eissee, Bodenbilder; erzeugt von `tools/make_world_art.py`), `chest.png` und `chest_frost.png` (je zwei Bilder: zu, offen). `boss.png` mit drei Posen
(stehen, Pranke erhoben, brüllen), `enemy_hedgehog.png` mit zwei (normal, eingerollt).

# ❄️ Frostlicht – Development Roadmap

## Completed
- [x] Character
- [x] Sprinting
- [x] Enemies
- [x] Combat System
- [x] Skill System
- [x] Boss Fight
- [x] Music and Sound Effects
- [x] Main Menu with Settings

## Ready for Release – v0.2
The following features are finished but have not been uploaded yet. They will be included in a future release once more content is ready.

- [x] Dash Ability
- [x] Improved Sprint Animation (including Footprints)
- [x] **Items and Equipment**
  - **Weapons:**
    - Swords: Blunt Blade / Rusty Sword, Iron Sword, Frost Sword
    - Axes: Blunt Axe / Rusty Axe, Iron Axe, Frost Axe
    - Spears: Wooden Spear, Iron Spear, Frost Spear
  - **Armor:**
    - Fur Armor
    - Iron Armor
    - Frost Armor
- [x] **Expanded and More Diverse Map**
  - Larger world with more environmental variety
  - Small Village with 5–6 Houses, including a dedicated Merchant Area
    
## In Development
- [ ] **NPCs**
  - Merchants, Companions, Quest Givers, and more
  - Helpful interactions to make the world feel more alive

## Ideas for Future Development

### World and Atmosphere
- [ ] **Peaceful Wildlife**
  - Cats, Dogs, Rabbits, Deer, and more
- [ ] **Time of Day**
  - Morning, Noon, and Evening
  - No nighttime to preserve the cozy atmosphere
- [ ] **Dynamic Weather**
  - No Snowfall
  - Light Snowfall
  - Heavy Snowfall
  - Possibly Blizzards
- [ ] Minimap (Maybe?)

### Gameplay and Content
- [ ] **Additional Enemy Types**
  - More monsters, especially for late-game content
  - Ideas: Trolls, Gnomes, and more
- [ ] **Enemy Loot**
  - Enemies can drop items such as meat
  - Food can be consumed to restore health
- [ ] **Food and Healing System**
  - Additional food sources, such as crops from fields
  - Food will become an important source of healing
  - Remove the current campfire-based healing system
- [ ] **Official Game Ending**
  - Establish a clear main objective for the player
  - Expand the game beyond the current boss fight to provide a longer experience

### Audio and Extras
- [ ] **More Atmospheric Music**
  - More musical variety and different tracks for different areas and situations
- [ ] Easter Eggs

### Technical and Quality of Life
- [ ] **English Translation**
  - Full English localization
  - Language can be changed in the game settings
- [ ] **Full Title Screen**
  - New Game
  - Continue / Load Game
  - Settings
  - Credits
  - Quit Game
- [ ] Mod Support

---

*This roadmap is subject to change as development progresses.*

## Lizenzen

Schrift: Nunito, SIL Open Font License 1.1 (`fonts/OFL.txt`). Grafiken, Musik und Klänge wurden für dieses Projekt
per Code erzeugt (`tools/`).
