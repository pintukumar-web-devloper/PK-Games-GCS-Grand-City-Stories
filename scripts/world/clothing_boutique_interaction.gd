extends Node3D
## Adds walkable floor collision and a fitting-room outfit selector to the boutique GLB.

const OUTFITS := [
	{"id": &"streetwear", "label": "Streetwear"},
	{"id": &"coastal", "label": "Coastal"},
	{"id": &"evening", "label": "Evening"}
]
const OUTFIT_COLORS := {
	&"streetwear": Color(0.82, 0.78, 0.69),
	&"coastal": Color(0.22, 0.58, 0.76),
	&"evening": Color(0.58, 0.17, 0.20)
}

var _player_near_fitting_room := false
var _selector: PanelContainer
var _prompt: Label

func _ready() -> void:
	_add_interior_collision()
	_add_fitting_room_trigger()
	_build_outfit_ui()
	GameState.outfit_changed.connect(_apply_outfit)
	await get_tree().process_frame
	_apply_outfit(GameState.selected_outfit_id)

func _unhandled_input(event: InputEvent) -> void:
	if not _player_near_fitting_room or not event is InputEventKey:
		return
	if event.pressed and not event.echo and event.keycode == KEY_E:
		_selector.visible = not _selector.visible
		get_viewport().set_input_as_handled()

func _add_interior_collision() -> void:
	var body := StaticBody3D.new()
	body.name = "BoutiqueInteriorCollision"
	add_child(body)
	_add_box_collision(body, "WalkableShopFloor", Vector3(11.6, 0.3, 12.6), Vector3(0, -0.15, 0.2))
	_add_box_collision(body, "ShopLeftWall", Vector3(0.3, 3.2, 12.5), Vector3(-6.0, 1.6, 0.2))
	_add_box_collision(body, "ShopRightWall", Vector3(0.3, 3.2, 12.5), Vector3(6.0, 1.6, 0.2))
	_add_box_collision(body, "ShopRearWall", Vector3(12.0, 3.2, 0.3), Vector3(0, 1.6, 6.35))
	_add_box_collision(body, "ShopFrontLeft", Vector3(4.5, 3.2, 0.3), Vector3(-3.75, 1.6, -5.55))
	_add_box_collision(body, "ShopFrontRight", Vector3(4.5, 3.2, 0.3), Vector3(3.75, 1.6, -5.55))

func _add_box_collision(
	parent: Node3D, label: String, dimensions: Vector3, local_position: Vector3
) -> void:
	var shape := BoxShape3D.new()
	shape.size = dimensions
	var collision := CollisionShape3D.new()
	collision.name = label
	collision.shape = shape
	collision.position = local_position
	parent.add_child(collision)

func _add_fitting_room_trigger() -> void:
	var area := Area3D.new()
	area.name = "FittingRoomInteractionArea"
	area.position = Vector3(-3.55, 1.0, 1.86)
	area.collision_layer = 0
	area.body_entered.connect(_on_body_entered)
	area.body_exited.connect(_on_body_exited)
	var shape := SphereShape3D.new()
	shape.radius = 1.7
	var collision := CollisionShape3D.new()
	collision.shape = shape
	area.add_child(collision)
	add_child(area)

func _build_outfit_ui() -> void:
	var layer := CanvasLayer.new()
	layer.name = "BoutiqueOutfitUI"
	layer.layer = 26
	add_child(layer)
	var full_rect := Control.new()
	full_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	full_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(full_rect)

	_selector = PanelContainer.new()
	_selector.name = "OutfitSelector"
	_selector.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_selector.position = Vector2(-270, -150)
	_selector.size = Vector2(540, 130)
	_selector.visible = false
	_selector.mouse_filter = Control.MOUSE_FILTER_STOP
	full_rect.add_child(_selector)
	var layout := VBoxContainer.new()
	_selector.add_child(layout)
	_prompt = Label.new()
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.text = "FITTING ROOM  |  Choose a saved style"
	layout.add_child(_prompt)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	layout.add_child(buttons)
	for outfit in OUTFITS:
		var button := Button.new()
		button.text = str(outfit["label"])
		button.pressed.connect(_select_outfit.bind(StringName(outfit["id"])))
		buttons.add_child(button)
	var hint := Label.new()
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.text = "Press E near the changing rooms to open or close"
	layout.add_child(hint)

func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("player"):
		_player_near_fitting_room = true
		_selector.visible = true

func _on_body_exited(body: Node3D) -> void:
	if body.is_in_group("player"):
		_player_near_fitting_room = false
		_selector.visible = false

func _select_outfit(outfit_id: StringName) -> void:
	GameState.set_selected_outfit(outfit_id)
	_prompt.text = "Saved style: %s" % str(outfit_id).capitalize()

func _apply_outfit(outfit_id: StringName) -> void:
	var player := get_tree().get_first_node_in_group("player")
	if player == null:
		return
	var suit := player.find_child("male_worksuit01", true, false) as MeshInstance3D
	if suit == null or suit.mesh == null:
		push_warning("Boutique could not find the hero's worksuit mesh to recolor.")
		return
	var tint: Color = OUTFIT_COLORS.get(outfit_id, OUTFIT_COLORS[&"streetwear"])
	if not _tint_mesh(suit, tint):
		push_warning("Boutique outfit style saved, but the worksuit has no tintable material.")
	var shoes := player.find_child("shoes01", true, false) as MeshInstance3D
	if shoes != null and shoes.mesh != null:
		_tint_mesh(shoes, tint.darkened(0.55))

func _tint_mesh(mesh_instance: MeshInstance3D, tint: Color) -> bool:
	var changed := false
	for surface_index in range(mesh_instance.mesh.get_surface_count()):
		var active_material := mesh_instance.get_active_material(surface_index)
		if not active_material is StandardMaterial3D:
			continue
		var material := (active_material as StandardMaterial3D).duplicate() as StandardMaterial3D
		if material == null:
			continue
		material.albedo_color = tint
		mesh_instance.set_surface_override_material(surface_index, material)
		changed = true
	return changed
