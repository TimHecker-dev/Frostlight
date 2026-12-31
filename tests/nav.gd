class_name TestNav
extends RefCounted
## Hilfen für Tests: Was ist zu Fuß erreichbar? (Flächensuche mit dem echten Spielerkörper)

## Alle von start aus zu Fuß erreichbaren Rasterzellen (Zelle = Vector2i, Schrittweite step).
static func flood(body: CharacterBody2D, start: Vector2, map: Vector2, step := 20.0) -> Dictionary:
	var seen := {}
	var first := Vector2i(roundi(start.x / step), roundi(start.y / step))
	var queue: Array[Vector2i] = [first]
	seen[first] = true
	var dirs := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	var hi := Vector2i(int(map.x / step) - 1, int(map.y / step) - 1)
	var idx := 0
	while idx < queue.size():
		var cell: Vector2i = queue[idx]
		idx += 1
		for d in dirs:
			var nxt: Vector2i = cell + d
			if seen.has(nxt) or nxt.x < 1 or nxt.y < 1 or nxt.x > hi.x or nxt.y > hi.y:
				continue
			var from := Vector2(cell.x * step, cell.y * step)
			if body.test_move(Transform2D(0.0, from), Vector2(d.x, d.y) * step):
				continue
			seen[nxt] = true
			queue.append(nxt)
	return seen

## Abstand von pos zur nächsten erreichbaren Zelle.
static func nearest(seen: Dictionary, pos: Vector2, step := 20.0) -> float:
	var best := 99999.0
	var c := Vector2i(roundi(pos.x / step), roundi(pos.y / step))
	var r := 6
	for dx in range(-r, r + 1):
		for dy in range(-r, r + 1):
			var cell := Vector2i(c.x + dx, c.y + dy)
			if seen.has(cell):
				best = minf(best, Vector2(cell.x * step, cell.y * step).distance_to(pos))
	return best
