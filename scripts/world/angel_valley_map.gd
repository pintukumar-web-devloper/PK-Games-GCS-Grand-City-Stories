extends CanvasLayer
## GCS Angel Valley map: minimap HUD plus full-screen district overview.
const DISTRICTS := [
	{
		"map": Vector2(0.0, -350.0),
		"color": Color(1.0, 0.78, 0.22),
		"label": "DT",
		"name": "Angel Valley Downtown"
	},
	{
		"map": Vector2(650.0, -300.0),
		"color": Color(0.95, 0.82, 0.58),
		"label": "RH",
		"name": "Royal Heights"
	},
	{
		"map": Vector2(180.0, 60.0),
		"color": Color(1.0, 0.58, 0.26),
		"label": "BD",
		"name": "Grand Business District"
	},
	{
		"map": Vector2(1220.0, -760.0),
		"color": Color(1.0, 0.45, 0.75),
		"label": "SC",
		"name": "Shopping Capital"
	},
	{
		"map": Vector2(-400.0, 820.0),
		"color": Color(0.25, 0.85, 0.85),
		"label": "MB",
		"name": "Marina Bay"
	},
	{
		"map": Vector2(300.0, 1050.0),
		"color": Color(0.92, 0.82, 0.60),
		"label": "OD",
		"name": "Ocean Drive"
	},
	{
		"map": Vector2(-900.0, -450.0),
		"color": Color(0.70, 0.79, 0.64),
		"label": "GV",
		"name": "Green Valley"
	},
	{
		"map": Vector2(420.0, 820.0),
		"color": Color(0.84, 0.65, 0.38),
		"label": "OT",
		"name": "Old Angel Town"
	},
	{
		"map": Vector2(1450.0, 500.0),
		"color": Color(0.74, 0.64, 0.52),
		"label": "IV",
		"name": "Industrial Valley"
	},
	{
		"map": Vector2(-1100.0, 260.0),
		"color": Color(0.4, 0.75, 1.0),
		"label": "AC",
		"name": "Airport City"
	},
	{
		"map": Vector2(0.0, -900.0),
		"color": Color(0.25, 0.58, 0.95),
		"label": "RQ",
		"name": "Railway Quarter"
	},
	{
		"map": Vector2(1450.0, 900.0),
		"color": Color(0.25, 0.57, 0.29),
		"label": "FE",
		"name": "Forest Edge"
	},
	{
		"map": Vector2(0.0, -1550.0),
		"color": Color(0.58, 0.60, 0.62),
		"label": "MR",
		"name": "Mountain Ridge"
	},
	{
		"map": Vector2(820.0, 1135.0),
		"color": Color(0.52, 0.76, 0.88),
		"label": "HD",
		"name": "Harbour District"
	},
	{
		"map": Vector2(520.0, -420.0),
		"color": Color(0.85, 0.78, 0.50),
		"label": "MZ",
		"name": "Military Zone"
	}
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
	# River, coast and the named 15-district network use world-space coordinates.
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
	if expanded:
		_draw_district_legend()
		_draw_landmark_markers(origin, map_scale)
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

func _draw_district_legend() -> void:
	var legend_width := 360.0
	var heading_height := 18.0
	var row_height := 17.0
	var entries: Array[Dictionary] = []
	for district in DISTRICTS:
		entries.append({
			"category": "DISTRICTS",
			"id": str(district["label"]),
			"name": str(district["name"]),
			"color": district["color"]
		})
	var landmark_groups := [
		{"group": "city_landmark_mall", "category": "MALLS", "color": Color(1.0, 0.73, 0.24)},
		{"group": "city_landmark_tower", "category": "TOWERS", "color": Color(0.38, 0.82, 1.0)},
		{"group": "city_boutique", "category": "BOUTIQUES", "color": Color(1.0, 0.45, 0.78)}
	]
	for group_info in landmark_groups:
		for landmark in get_tree().get_nodes_in_group(str(group_info["group"])):
			var node := landmark as Node3D
			if node == null:
				continue
			var landmark_name := str(node.get_meta("shop_name", ""))
			if landmark_name.is_empty() and node is Label3D:
				landmark_name = (node as Label3D).text
			entries.append({
				"category": str(group_info["category"]),
				"id": str(node.get_meta("location_id", "")),
				"name": landmark_name,
				"color": group_info["color"]
			})
	var category_count := 1 + landmark_groups.size()
	var legend_height := 10.0 + heading_height * category_count + row_height * entries.size()
	var legend_rect := Rect2(
		Vector2(map_view.size.x - legend_width - 12.0, 30.0),
		Vector2(legend_width, legend_height)
	)
	map_view.draw_rect(legend_rect, Color(0.025, 0.045, 0.06, 0.94), true)
	map_view.draw_rect(legend_rect, Color(0.35, 0.75, 0.78, 0.9), false, 1.0)
	var row_y := legend_rect.position.y + 17.0
	var active_category := ""
	for entry in entries:
		var category := str(entry["category"])
		if category != active_category:
			active_category = category
			map_view.draw_string(
				ThemeDB.fallback_font,
				Vector2(legend_rect.position.x + 10.0, row_y),
				category,
				HORIZONTAL_ALIGNMENT_LEFT,
				legend_width - 20.0,
				10,
				Color(0.47, 0.83, 0.88)
			)
			row_y += heading_height
		map_view.draw_circle(
			Vector2(legend_rect.position.x + 14.0, row_y - 4.0), 3.5, entry["color"]
		)
		map_view.draw_string(
			ThemeDB.fallback_font,
			Vector2(legend_rect.position.x + 26.0, row_y),
			"%s  %s" % [str(entry["id"]), str(entry["name"])],
			HORIZONTAL_ALIGNMENT_LEFT,
			legend_width - 34.0,
			10,
			Color.WHITE
		)
		row_y += row_height


func _draw_landmark_markers(origin: Vector2, map_scale: float) -> void:
	var landmark_groups := [
		{"group": "city_landmark_mall", "color": Color(1.0, 0.73, 0.24)},
		{"group": "city_landmark_tower", "color": Color(0.38, 0.82, 1.0)},
		{"group": "city_boutique", "color": Color(1.0, 0.45, 0.78)}
	]
	for group_info in landmark_groups:
		for landmark in get_tree().get_nodes_in_group(str(group_info["group"])):
			var node := landmark as Node3D
			if node == null:
				continue
			var world_position: Vector2 = node.get_meta(
				"map_position", Vector2(node.global_position.x, node.global_position.z)
			)
			var point := origin + world_position * map_scale
			map_view.draw_circle(point, 5.0, group_info["color"])
			var location_id := str(node.get_meta("location_id", ""))
			map_view.draw_string(
				ThemeDB.fallback_font,
				point + Vector2(5.0, -4.0),
				location_id.get_slice("-", 1),
				HORIZONTAL_ALIGNMENT_LEFT,
				-1,
				8,
				Color.WHITE
			)

func _draw_marker(world_position: Vector2, color: Color, label: String) -> void:
	var map_radius := minf(map_view.size.x, map_view.size.y) * 0.44
	var point := map_view.size * 0.5 + world_position * (map_radius / world_extent)
	map_view.draw_circle(point, 5.0, color)
	map_view.draw_string(
		ThemeDB.fallback_font, point + Vector2(7, 4), label,
		HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color.WHITE
	)
