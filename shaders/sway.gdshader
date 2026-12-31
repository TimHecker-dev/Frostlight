shader_type canvas_item;
// Bäume wiegen sich im Wind: oben mehr als unten, jeder Baum mit eigener Phase (aus seiner Position).
// Läuft komplett auf der Grafikkarte, deshalb kosten tausende Bäume keine Skript-Zeit.
uniform float amount : hint_range(0.0, 4.0) = 1.3;
uniform float speed = 0.9;

void vertex() {
	float phase = MODEL_MATRIX[3].x * 0.021 + MODEL_MATRIX[3].y * 0.013;
	float h = clamp(-VERTEX.y / 58.0, 0.0, 1.0);
	VERTEX.x += sin(TIME * speed + phase) * amount * h * h;
}
