extends CanvasLayer
## GCS Angel Valley map: minimap HUD plus full-screen district overview.
@export var world_extent := 1400.0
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
		map_view.draw_line(origin + Vector2(offset, -s*0.5), origin + Vector2(offset, s*0.5), Color(0.52,0.57,0.55,0.8), 2.0)
		map_view.draw_line(origin + Vector2(-s*0.5, offset), origin + Vector2(s*0.5, offset), Color(0.52,0.57,0.55,0.8), 2.0)
	# river and bridges
	map_view.draw_line(origin + Vector2(-s*0.52, s*0.18), origin + Vector2(s*0.52, -s*0.24), Color(0.12,0.48,0.82), 5.0)
	for p in [Vector2(-0.26,0.12), Vector2(0.18,-0.12)]:
		map_view.draw_circle(origin + p*s, 4.0, Color(0.9,0.8,0.45))
	# key districts: villa, downtown, airport, village, malls, mountain region
	_draw_marker(Vector2(-0.30,0.30), Color(0.25,0.95,0.48), "H")
	_draw_marker(Vector2(0.02,-0.02), Color(1.0,0.78,0.22), "C")
	_draw_marker(Vector2(0.34,-0.34), Color(0.4,0.75,1.0), "A")
	_draw_marker(Vector2(-0.36,-0.30), Color(0.75,0.85,0.55), "V")
	_draw_marker(Vector2(0.30,0.20), Color(1.0,0.45,0.75), "M")
	_draw_marker(Vector2(0.69,0.0), Color(0.35,0.9,1.0), "N")
	if is_instance_valid(hero):
		var hp := Vector2(hero.global_position.x / world_extent, hero.global_position.z / world_extent)
		var dot := origin + Vector2(hp.x, hp.y) * s * 0.5
		map_view.draw_circle(dot, 6.0, Color.WHITE)
		map_view.draw_arc(dot, 9.0, 0, TAU, 24, Color(0.25,0.95,0.65), 2.0)
	map_view.draw_string(ThemeDB.fallback_font, Vector2(8,18), "ANGEL VALLEY", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color.WHITE)

func _draw_marker(normalized: Vector2, color: Color, label: String) -> void:
	var point := map_view.size * 0.5 + normalized * minf(map_view.size.x, map_view.size.y) * 0.44
	map_view.draw_circle(point, 5.0, color)
	map_view.draw_string(ThemeDB.fallback_font, point + Vector2(7,4), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color.WHITE)
