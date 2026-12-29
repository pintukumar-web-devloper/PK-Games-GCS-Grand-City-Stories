extends Node3D
## Adds shop interaction and a persistent outfit-style purchase UI to the boutique GLB.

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

@export var outfit_visuals_controller := false

var _player_near_fitting_room := false
var _selector: PanelContainer
var _prompt_button: Button
var _status: Label
var _balance: Label
var _outfit_buttons: Dictionary = {}


func _ready() -> void:
	_add_interior_collision()
	_add_fitting_room_trigger()
	_build_outfit_ui()
	if outfit_visuals_controller:
		GameState.outfit_changed.connect(_apply_outfit)
		await get_tree().process_frame
		_apply_outfit(GameState.selected_outfit_id)


func _unhandled_input(event: InputEvent) -> void:
	if not _player_near_fitting_room or not event is InputEventKey:
		return
	if event.pressed and not event.echo and event.keycode == KEY_E:
		if _selector.visible:
			_close_shop()
		else:
			_open_shop()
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
	area.name = "BoutiqueInteractionArea"
	area.position = Vector3(-3.55, 1.0, 1.86)
	area.collision_layer = 0
	area.body_entered.connect(_on_body_entered)
	area.body_exited.connect(_on_body_exited)
	var shape := SphereShape3D.new()
	shape.radius = 2.4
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

	_prompt_button = Button.new()
	_prompt_button.name = "ShopInteractionPrompt"
	_prompt_button.text = "SHOP  |  Press E or tap"
	_prompt_button.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt_button.position = Vector2(-190, -78)
	_prompt_button.size = Vector2(380, 58)
	_prompt_button.visible = false
	_prompt_button.pressed.connect(_open_shop)
	full_rect.add_child(_prompt_button)

	_selector = PanelContainer.new()
	_selector.name = "OutfitSelector"
	_selector.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_selector.position = Vector2(-330, -270)
	_selector.size = Vector2(660, 240)
	_selector.visible = false
	_selector.mouse_filter = Control.MOUSE_FILTER_STOP
	full_rect.add_child(_selector)
	var layout := VBoxContainer.new()
	_selector.add_child(layout)
	var title := Label.new()
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.text = str(get_parent().get_meta("shop_name", "Clothing Boutique"))
	layout.add_child(title)
	_balance = Label.new()
	_balance.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layout.add_child(_balance)
	_status = Label.new()
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layout.add_child(_status)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	layout.add_child(buttons)
	for outfit in OUTFITS:
		var outfit_id: StringName = outfit["id"]
		var button := Button.new()
		button.custom_minimum_size = Vector2(190, 56)
		button.pressed.connect(_select_outfit.bind(outfit_id))
		buttons.add_child(button)
		_outfit_buttons[outfit_id] = button
	var close_button := Button.new()
	close_button.text = "CLOSE"
	close_button.pressed.connect(_close_shop)
	layout.add_child(close_button)
	_refresh_store_ui()


func _open_shop() -> void:
	if not _player_near_fitting_room:
		return
	_prompt_button.visible = false
	_selector.visible = true
	_refresh_store_ui()


func _close_shop() -> void:
	_selector.visible = false
	_prompt_button.visible = _player_near_fitting_room


func _refresh_store_ui() -> void:
	if not is_instance_valid(_balance):
		return
	_balance.text = "Wallet: %d coins" % GameState.currency_balance
	for outfit in OUTFITS:
		var outfit_id: StringName = outfit["id"]
		var button: Button = _outfit_buttons[outfit_id]
		var label := str(outfit["label"])
		if GameState.has_outfit(outfit_id):
			button.text = (
				"Equipped: %s" % label
				if GameState.selected_outfit_id == outfit_id
				else "Equip: %s" % label
			)
		else:
			button.text = "Buy %s (%d)" % [label, GameState.get_outfit_price(outfit_id)]


func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("player"):
		_player_near_fitting_room = true
		_prompt_button.visible = true
		_status.text = "Browse color styles; purchases save to your profile."


func _on_body_exited(body: Node3D) -> void:
	if body.is_in_group("player"):
		_player_near_fitting_room = false
		_prompt_button.visible = false
		_selector.visible = false


func _select_outfit(outfit_id: StringName) -> void:
	if GameState.has_outfit(outfit_id):
		if GameState.equip_outfit(outfit_id):
			_status.text = "Equipped %s." % str(outfit_id).capitalize()
		else:
			_status.text = "Could not save this outfit change."
	else:
		var price := GameState.get_outfit_price(outfit_id)
		if GameState.currency_balance < price:
			_status.text = "Not enough coins. Need %d." % price
		elif GameState.purchase_outfit(outfit_id):
			_status.text = "Purchased and equipped %s." % str(outfit_id).capitalize()
		else:
			_status.text = "Purchase failed; your balance was not changed."
	_refresh_store_ui()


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
