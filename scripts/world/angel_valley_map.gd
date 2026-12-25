extends CanvasLayer
## GCS Angel Valley map: minimap HUD plus full-screen district overview.
const DISTRICTS := [
	{"map": Vector2(0.0, -250.0), "color": Color(1.0, 0.78, 0.22), "label": "DT"},
	{"map": Vector2(-400.0, 920.0), "color": Color(0.25, 0.85, 0.85), "label": "MD"},
	{"map": Vector2(650.0, -260.0), "color": Color(0.95, 0.82, 0.58), "label": "LR"},
	{"map": Vector2(-1000.0, -450.0), "color": Color(0.70, 0.79, 0.64), "label": "NR"},
	{"map": Vector2(200.0, 100.0), "color": Color(1.0, 0.58, 0.26), "label": "CO"},
	{"map": Vector2(780.0, -180.0), "color": Color(1.0, 0.45, 0.75), "label": "SH"},
	{"map": Vector2(1350.0, 500.0), "color": Color(0.74, 0.64, 0.52), "label": "IN"},
	{"map": Vector2(-1120.0, 260.0), "color": Color(0.4, 0.75, 1.0), "label": "AP"},
	{"map": Vector2(100.0, 1150.0), "color": Color(0.92, 0.82, 0.60), "label": "BE"},
	{"map": Vector2(1450.0, 900.0), "color": Color(0.25, 0.57, 0.29), "label": "JU"},
	{"map": Vector2(0.0, -1640.0), "color": Color(0.58, 0.60, 0.62), "label": "MT"},
	{"map": Vector2(0.0, 700.0), "color": Color(0.25, 0.58, 0.95), "label": "RV"},
	{"map": Vector2(450.0, -450.0), "color": Color(0.93, 0.40, 0.52), "label": "EN"},
	{"map": Vector2(420.0, 790.0), "color": Color(0.84, 0.65, 0.38), "label": "OC"},
	{"map": Vector2(-900.0, -1150.0), "color": Color(0.85, 0.78, 0.50), "label": "CC"},
	{"map": Vector2(820.0, 1135.0), "color": Color(0.52, 0.76, 0.88), "label": "HA"}
]
@export var world_extent := 2100.0
var hero: Node3D
var expanded := false
var panel: Control
var map_view: Control
var toggle: Button

func _ready() -> void:
	name = "AngelValleyMapSystem"
	layer = 18
	await get_tree().process_frame
	hero = get_tree().get_first_node_in_group("player") as Node3D
	_build_ui()
	set_process(true)

func _process(_delta: float) -> void:
	if is_instance_valid(map_view):
		map_view.queue_redraw()

func _build_ui() -> void:
	panel = Control.new()
	panel.name = "MapPanel"
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)
	map_view = Control.new()
	map_view.name = "AngelValleyMap"
	map_view.custom_minimum_size = Vector2(170, 170)
	map_view.position = Vector2(18, 18)
	map_view.size = Vector2(170, 170)
	map_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map_view.draw.connect(_draw_map)
	panel.add_child(map_view)
	toggle = Button.new()
	toggle.text = "MAP"
	toggle.position = Vector2(18, 194)
	toggle.size = Vector2(88, 42)
	toggle.pressed.connect(_toggle_map)
	panel.add_child(toggle)
	_update_layout()

func _toggle_map() -> void:
	expanded = not expanded
	_update_layout()

func _update_layout() -> void:
	if not is_instance_valid(map_view):
		return
	if expanded:
		map_view.position = Vector2(20, 20)
		map_view.size = get_viewport().get_visible_rect().size - Vector2(40, 82)
		map_view.custom_minimum_size = map_view.size
		toggle.text = "CLOSE MAP"
		toggle.position = Vector2(20, map_view.size.y + 30)
		toggle.size = Vector2(130, 42)
	else:
		map_view.position = Vector2(18, 18)
		map_view.size = Vector2(170, 170)
		map_view.custom_minimum_size = Vector2(170, 170)
		toggle.text = "MAP"
		toggle.position = Vector2(18, 194)
		toggle.size = Vector2(88, 42)
	map_view.queue_redraw()

func _draw_map() -> void:
	var rect := Rect2(Vector2.ZERO, map_view.size)
	map_view.draw_rect(rect, Color(0.035, 0.075, 0.09, 0.94), true)
	map_view.draw_rect(rect, Color(0.35, 0.75, 0.78), false, 2.0)
	var s := minf(map_view.size.x, map_view.size.y) * 0.88
	var origin := map_view.size * 0.5
	# stylised connected road grid covering the complete playable region
	for i in range(-4, 5):
		var offset := float(i) * s / 9.0
		map_view.draw_line(
			origin + Vector2(offset, -s * 0.5),
			origin + Vector2(offset, s * 0.5),
			Color(0.52, 0.57, 0.55, 0.8),
			2.0
		)
		map_view.draw_line(
			origin + Vector2(-s * 0.5, offset),
			origin + Vector2(s * 0.5, offset),
			Color(0.52, 0.57, 0.55, 0.8),
			2.0
		)
	# River, coast and the named 16-district network use world-space coordinates.
	var map_scale := s * 0.5 / world_extent
	map_view.draw_line(
		origin + Vector2(-900.0 * map_scale, 700.0 * map_scale),
		origin + Vector2(900.0 * map_scale, 700.0 * map_scale),
		Color(0.12, 0.48, 0.82),
		5.0
	)
	map_view.draw_rect(
		Rect2(
			origin + Vector2(-950.0 * map_scale, 1040.0 * map_scale),
			Vector2(1900.0 * map_scale, 740.0 * map_scale)
		),
		Color(0.04, 0.24, 0.42, 0.85),
		true
	)
	for district in DISTRICTS:
		var point: Vector2 = origin + district["map"] * map_scale
		map_view.draw_circle(point, 4.0 if expanded else 3.0, district["color"])
		if expanded:
			map_view.draw_string(
				ThemeDB.fallback_font,
				point + Vector2(5, 4),
				district["label"],
				HORIZONTAL_ALIGNMENT_LEFT,
				-1,
				10,
				Color.WHITE
			)
	_draw_marker(Vector2.ZERO, Color(0.25, 0.95, 0.48), "H")
	if is_instance_valid(hero):
		var hp := Vector2(
			hero.global_position.x / world_extent,
			hero.global_position.z / world_extent
		).clamp(Vector2(-1, -1), Vector2(1, 1))
		var dot := origin + hp * s * 0.5
		map_view.draw_circle(dot, 6.0, Color.WHITE)
		map_view.draw_arc(dot, 9.0, 0, TAU, 24, Color(0.25,0.95,0.65), 2.0)
	map_view.draw_string(
		ThemeDB.fallback_font, Vector2(8, 18), "ANGEL VALLEY",
		HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color.WHITE
	)

func _draw_marker(world_position: Vector2, color: Color, label: String) -> void:
	var map_radius := minf(map_view.size.x, map_view.size.y) * 0.44
	var point := map_view.size * 0.5 + world_position * (map_radius / world_extent)
	map_view.draw_circle(point, 5.0, color)
	map_view.draw_string(
		ThemeDB.fallback_font, point + Vector2(7, 4), label,
		HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color.WHITE
	)
