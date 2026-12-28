extends CharacterBody3D
## GCS third-person hero controller: keyboard + touch joystick, walk/run and imported GLB clips.

@export var walk_speed: float = 3.2
@export var run_speed: float = 6.4
@export var acceleration: float = 18.0
@export var gravity: float = 18.0
@export var jump_velocity: float = 5.4
@export var camera_sensitivity: float = 0.006

const IDLE_CLIP := "res://assets/animations/hero/Hero_Idle.glb"
const WALK_CLIP := "res://assets/animations/hero/Hero_Walk.glb"
const RUN_CLIP := "res://assets/animations/hero/Hero_Run.glb"
const WEAPON_MODEL_PATHS := {
	1: "res://assets/weapons/glock17.glb",
	2: "res://assets/weapons/ak47.glb",
	3: "res://assets/weapons/m4.glb",
	4: "res://assets/weapons/rpg7.glb",
	5: "res://assets/weapons/grenade.glb"
}
const WEAPON_TYPES := ["", "glock17", "ak47", "m4", "rpg7", "grenade"]

@onready var camera_pivot: Node3D = $CameraPivot
@onready var camera_arm: SpringArm3D = $CameraPivot/SpringArm3D
@onready var visual: Node3D = $HeroVisual

var camera_yaw: float = 0.0
var camera_pitch: float = -0.18
var mobile_input := Vector2.ZERO
var mobile_run := false
var animation_player: AnimationPlayer
var current_animation := ""
var extra_animation_director: Node
var action_animation_rig: Node
var _weapon_animation_bridge: Node
var _weapon_attachment: BoneAttachment3D
var _equipped_weapon: Node3D
var _selected_weapon_slot := 0
var _recoil_tween: Tween
var _was_airborne := false
var _landing_animation_lock := 0.0
var _swimming := false
var _jump_requested := false
var _mobile_hud: Control
var _driving_vehicle: CharacterBody3D
var _nearby_vehicle: CharacterBody3D
var _vehicle_action_animator: Node
var _vehicle_transitioning := false
var _cinematic_camera_director: Node
var _cinematic_activity_animator: Node


func _ready() -> void:
	camera_yaw = rotation.y
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_setup_runtime_hero_model()
	_setup_hero_animations()
	_setup_extra_animations()
	_setup_vehicle_action_animator()
	_setup_action_animation_rig()
	_setup_weapon_animation_bridge()
	_setup_mobile_hud()
	_setup_cinematic_camera_director()
	_setup_cinematic_activity_animator()
	_equip_weapon(0)


func _setup_runtime_hero_model() -> void:
	if visual == null or visual.find_child("HumanForge", true, false) != null:
		return
	var document := GLTFDocument.new()
	var state := GLTFState.new()
	var error := document.append_from_file("res://assets/characters/hero/HumanForge.glb", state)
	if error != OK:
		push_warning("GCS hero model could not be runtime-imported.")
		return
	var scene := document.generate_scene(state)
	if not scene is Node3D:
		push_warning("GCS hero model did not generate a Node3D scene.")
		return
	var model := scene as Node3D
	model.name = "HumanForge"
	model.position = Vector3(0.0, -0.9, 0.0)
	model.scale = Vector3.ONE
	visual.add_child(model)


func _setup_extra_animations() -> void:
	var director_script := load("res://scripts/animation/gcs_animation_director.gd") as Script
	if director_script == null:
		push_warning("GCS extra animation director could not be loaded.")
		return
	var director := Node.new()
	director.name = "GCSExtraAnimationDirector"
	director.set_script(director_script)
	director.set("target_visual_path", NodePath("../HeroVisual"))
	add_child(director)
	extra_animation_director = director


func _setup_vehicle_action_animator() -> void:
	var animator_script := (
		load("res://scripts/animation/gcs_vehicle_character_animator.gd") as Script
	)
	if animator_script == null:
		push_warning("GCS vehicle character animator could not be loaded.")
		return
	_vehicle_action_animator = Node.new()
	_vehicle_action_animator.name = "GCSVehicleCharacterAnimator"
	_vehicle_action_animator.set_script(animator_script)
	_vehicle_action_animator.set("visual_path", NodePath("../HeroVisual"))
	add_child(_vehicle_action_animator)


func _setup_action_animation_rig() -> void:
	var rig_script := load("res://scripts/animation/gcs_police_animation_rig.gd") as Script
	if rig_script == null:
		push_warning("GCS action animation rig could not be loaded.")
		return
	action_animation_rig = Node.new()
	action_animation_rig.name = "GCSActionAnimationRig"
	action_animation_rig.set_script(rig_script)
	action_animation_rig.set("character_root_path", NodePath(".."))
	action_animation_rig.set("initial_animation", "Idle")
	visual.add_child(action_animation_rig)


func _setup_weapon_animation_bridge() -> void:
	var bridge_script := load("res://scripts/animation/gcs_npc_animation_bridge.gd") as Script
	if bridge_script == null:
		push_warning("GCS weapon animation bridge could not be loaded.")
		return
	_weapon_animation_bridge = Node.new()
	_weapon_animation_bridge.name = "GCSWeaponAnimationBridge"
	_weapon_animation_bridge.set_script(bridge_script)
	_weapon_animation_bridge.set("visual_path", NodePath(".."))
	visual.add_child(_weapon_animation_bridge)


func play_gameplay_action(action_name: String, blend: float = 0.12) -> bool:
	if action_animation_rig == null:
		return false
	_stop_non_locomotion_animation_layers()
	current_animation = "action:" + action_name
	return bool(action_animation_rig.call("play", action_name, blend))

func _stop_non_locomotion_animation_layers() -> void:
	if animation_player != null:
		animation_player.stop()
	if extra_animation_director != null and extra_animation_director.has_method("stop_animation"):
		extra_animation_director.call("stop_animation")
	if _cinematic_activity_animator != null and _cinematic_activity_animator.has_method("stop_activity"):
		_cinematic_activity_animator.call("stop_activity")
	if action_animation_rig != null:
		var rig_player := action_animation_rig.get("animation_player") as AnimationPlayer
		if rig_player != null:
			rig_player.stop()

func stop_cinematic_activity() -> void:
	if _cinematic_activity_animator != null:
		_cinematic_activity_animator.call("stop_activity")
	current_animation = ""

func get_cinematic_rig_diagnostics() -> Dictionary:
	if _cinematic_activity_animator == null:
		return {"animator_found": false}
	return _cinematic_activity_animator.call("get_rig_diagnostics")

func set_swimming(active: bool) -> void:
	_swimming = active
	if _swimming:
		play_extra_animation("Swim Idle")
	else:
		current_animation = ""


func play_character_activity(clip_name: String, blend: float = 0.18) -> bool:
	return play_extra_animation(clip_name, blend)


func play_extra_animation(clip_name: String, blend: float = 0.18) -> bool:
	if extra_animation_director == null:
		return false
	var state_name := "extra:" + clip_name
	if current_animation == state_name:
		return true
	_stop_non_locomotion_animation_layers()
	var played: bool = bool(extra_animation_director.call("play_animation", clip_name, blend))
	if played:
		current_animation = state_name
	return played

func _setup_cinematic_activity_animator() -> void:
	var animator_script := load("res://scripts/animation/gcs_cinematic_activity_animator.gd") as Script
	if animator_script == null:
		push_warning("GCS cinematic activity animator could not be loaded.")
		return
	_cinematic_activity_animator = Node.new()
	_cinematic_activity_animator.name = "GCSCinematicActivityAnimator"
	_cinematic_activity_animator.set_script(animator_script)
	_cinematic_activity_animator.set("visual_path", NodePath("../HeroVisual"))
	add_child(_cinematic_activity_animator)

func play_cinematic_activity(activity_name: String, blend: float = 0.22) -> bool:
	if _cinematic_activity_animator == null:
		return false
	_stop_non_locomotion_animation_layers()
	var played := bool(_cinematic_activity_animator.call("play_activity", activity_name, blend))
	if played:
		current_animation = "cinematic:" + activity_name
	return played

func _setup_cinematic_camera_director() -> void:
	var director_script := load("res://scripts/animation/gcs_cinematic_camera_director.gd") as Script
	if director_script == null:
		push_warning("GCS cinematic camera director could not be loaded.")
		return
	_cinematic_camera_director = Node.new()
	_cinematic_camera_director.name = "GCSCinematicCameraDirector"
	_cinematic_camera_director.set_script(director_script)
	add_child(_cinematic_camera_director)

func _setup_mobile_hud() -> void:
	var layer := CanvasLayer.new()
	layer.name = "MobileHUDLayer"
	add_child(layer)
	var hud_script := load("res://scripts/player/mobile_hud.gd") as Script
	if hud_script == null:
		push_warning("GCS mobile HUD script could not be loaded.")
		return
	var hud := Control.new()
	hud.name = "MobileHUD"
	hud.set_script(hud_script)
	layer.add_child(hud)
	_mobile_hud = hud
	hud.move_changed.connect(func(value: Vector2): mobile_input = value)
	hud.run_changed.connect(func(value: bool): mobile_run = value)
	hud.jump_pressed.connect(func(): _jump_requested = true)
	hud.camera_dragged.connect(_on_mobile_camera_drag)
	hud.vehicle_interact_pressed.connect(_toggle_vehicle_interaction)
	hud.vehicle_brake_changed.connect(_set_vehicle_brake)
	hud.weapon_selected.connect(_equip_weapon)
	hud.weapon_fire_pressed.connect(_play_visual_recoil)


func _process(_delta: float) -> void:
	if _vehicle_transitioning:
		_mobile_hud.call("set_vehicle_context", false, false)
		return
	if _driving_vehicle != null and not is_instance_valid(_driving_vehicle):
		_driving_vehicle = null
		visual.visible = true
		$CollisionShape3D.set_deferred("disabled", false)
	if _driving_vehicle != null:
		_mobile_hud.call(
			"set_vehicle_context",
			false,
			true,
			_driving_vehicle.call("get_speed_kph"),
			_driving_vehicle.call("get_gear")
		)
		_mobile_hud.call("set_mirror_vehicle", _driving_vehicle)
		return
	_mobile_hud.call("set_mirror_vehicle", null)
	_nearby_vehicle = null
	var nearest_distance := 3.5
	for candidate in get_tree().get_nodes_in_group("drivable_vehicle"):
		if not candidate is CharacterBody3D:
			continue
		var vehicle := candidate as CharacterBody3D
		if vehicle.call("get_driver") != null and vehicle.call("get_driver") != self:
			continue
		var distance := global_position.distance_to(vehicle.global_position)
		if distance < nearest_distance:
			nearest_distance = distance
			_nearby_vehicle = vehicle
	_mobile_hud.call("set_vehicle_context", _nearby_vehicle != null, false)


func _toggle_vehicle_interaction() -> void:
	if _vehicle_transitioning:
		return
	if _driving_vehicle != null:
		_exit_vehicle()
	elif is_instance_valid(_nearby_vehicle):
		_enter_vehicle(_nearby_vehicle)


func _enter_vehicle(vehicle: CharacterBody3D) -> void:
	if (
		_vehicle_transitioning
		or vehicle == null
		or not is_instance_valid(vehicle)
		or not vehicle.has_method("set_driver")
	):
		return
	if vehicle.call("get_driver") != null or float(vehicle.call("get_speed_kph")) > 2.0:
		return
	_vehicle_transitioning = true
	_driving_vehicle = vehicle
	var vehicle_basis := vehicle.global_transform.basis
	if vehicle.has_method("set_driver_door_open"):
		vehicle.call("set_driver_door_open", true)
	if _vehicle_action_animator != null:
		_vehicle_action_animator.call("begin_enter")
	_play_animation("walk")
	var approach_position := (
		vehicle.global_position - vehicle_basis.x * 1.35 + vehicle_basis.z * 0.15
	)
	var seat_position := (
		vehicle.global_position
		- vehicle_basis.x * 0.42
		- vehicle_basis.z * 0.12
		+ Vector3.UP * 0.28
	)
	var enter_tween := create_tween()
	enter_tween.set_trans(Tween.TRANS_CUBIC)
	enter_tween.set_ease(Tween.EASE_IN_OUT)
	enter_tween.tween_property(self, "global_position", approach_position, 0.38)
	enter_tween.parallel().tween_property(self, "global_rotation", vehicle.global_rotation, 0.38)
	enter_tween.tween_property(self, "global_position", seat_position, 0.46)
	await enter_tween.finished
	if not is_instance_valid(vehicle):
		_vehicle_transitioning = false
		_driving_vehicle = null
		if _vehicle_action_animator != null:
			_vehicle_action_animator.call("finish_vehicle_action")
		return
	if vehicle.has_method("set_driver_door_open"):
		vehicle.call("set_driver_door_open", false)
	reparent(vehicle, true)
	position = Vector3(-0.42, 0.28, -0.12)
	rotation = Vector3.ZERO
	camera_pivot.rotation = Vector3(camera_pitch, 0.0, 0.0)
	vehicle.call("set_driver", self)
	if vehicle.has_signal("gear_changed"):
		vehicle.connect("gear_changed", Callable(self, "_on_vehicle_gear_changed"))
	$CollisionShape3D.set_deferred("disabled", true)
	animation_player.stop()
	if _vehicle_action_animator != null:
		_vehicle_action_animator.call("begin_driving")
	current_animation = "vehicle:driving"
	var camera_tween := create_tween()
	(
		camera_tween
		. tween_property(camera_arm, "spring_length", 3.35, 0.6)
		. set_trans(Tween.TRANS_SINE)
		. set_ease(Tween.EASE_IN_OUT)
	)
	_mobile_hud.call("set_mirror_vehicle", vehicle)
	_vehicle_transitioning = false


func _exit_vehicle() -> void:
	if _vehicle_transitioning or not is_instance_valid(_driving_vehicle):
		return
	var vehicle := _driving_vehicle
	if float(vehicle.call("get_speed_kph")) > 3.0:
		return
	_vehicle_transitioning = true
	if _vehicle_action_animator != null:
		_vehicle_action_animator.call("begin_exit")
	_mobile_hud.call("set_mirror_vehicle", null)
	if vehicle.has_method("set_driver_door_open"):
		vehicle.call("set_driver_door_open", true)
	await get_tree().create_timer(0.18).timeout
	if vehicle.has_signal("gear_changed"):
		var gear_callback := Callable(self, "_on_vehicle_gear_changed")
		if vehicle.is_connected("gear_changed", gear_callback):
			vehicle.disconnect("gear_changed", gear_callback)
	vehicle.call("set_driver", null)
	var vehicle_basis := vehicle.global_transform.basis
	var exit_position := vehicle.global_position - vehicle_basis.x * 2.0 + Vector3.UP * 0.08
	reparent(get_tree().current_scene, true)
	global_position = vehicle.global_position - vehicle_basis.x * 1.0 + Vector3.UP * 0.28
	global_rotation = vehicle.global_rotation
	visual.visible = true
	_play_animation("walk")
	var exit_tween := create_tween()
	exit_tween.set_trans(Tween.TRANS_CUBIC)
	exit_tween.set_ease(Tween.EASE_IN_OUT)
	exit_tween.tween_property(self, "global_position", exit_position, 0.52)
	await exit_tween.finished
	if vehicle.has_method("set_driver_door_open"):
		vehicle.call("set_driver_door_open", false)
	velocity = vehicle.velocity
	$CollisionShape3D.set_deferred("disabled", false)
	_driving_vehicle = null
	_nearby_vehicle = null
	_vehicle_transitioning = false
	if _vehicle_action_animator != null:
		_vehicle_action_animator.call("finish_vehicle_action")
	current_animation = ""
	_play_animation("idle")
	var camera_tween := create_tween()
	(
		camera_tween
		. tween_property(camera_arm, "spring_length", 4.0, 0.55)
		. set_trans(Tween.TRANS_SINE)
		. set_ease(Tween.EASE_IN_OUT)
	)
	_mobile_hud.call("set_mirror_vehicle", null)


func _on_vehicle_gear_changed(_gear: int) -> void:
	if _vehicle_action_animator != null:
		_vehicle_action_animator.call("play_gear_shift")


func _set_vehicle_brake(pressed: bool) -> void:
	if is_instance_valid(_driving_vehicle):
		_driving_vehicle.call("set_brake_pressed", pressed)


func _equip_weapon(slot: int) -> void:
	if slot < 0 or slot >= WEAPON_TYPES.size():
		return
	_selected_weapon_slot = slot
	if is_instance_valid(_weapon_attachment):
		_weapon_attachment.queue_free()
		_weapon_attachment = null
		_equipped_weapon = null
	if _weapon_animation_bridge != null:
		_weapon_animation_bridge.call("set_weapon_type", WEAPON_TYPES[slot])
	if slot == 0:
		return
	var skeleton := _find_skeleton(visual)
	if skeleton == null:
		push_warning("GCS weapon equip: player has no Skeleton3D; weapon remains hidden.")
		return
	var hand_index := _find_weapon_hand(skeleton)
	if hand_index < 0:
		push_warning(
			"GCS weapon equip: player skeleton has no right-hand bone; weapon remains hidden."
		)
		return
	_weapon_attachment = BoneAttachment3D.new()
	_weapon_attachment.name = "GCSPlayerWeaponAttachment"
	_weapon_attachment.bone_name = skeleton.get_bone_name(hand_index)
	skeleton.add_child(_weapon_attachment)
	var weapon_path := str(WEAPON_MODEL_PATHS[slot])
	var packed: PackedScene = null
	if ResourceLoader.exists(weapon_path):
		packed = load(weapon_path) as PackedScene
	if packed != null:
		var instance := packed.instantiate()
		if instance is Node3D:
			_equipped_weapon = instance as Node3D
			_equipped_weapon.name = "GCSPlayerWeapon_" + WEAPON_TYPES[slot]
			_weapon_attachment.add_child(_equipped_weapon)
			_configure_weapon_transform(_equipped_weapon, slot)
		elif is_instance_valid(instance):
			instance.queue_free()
	if _equipped_weapon == null:
		_equipped_weapon = _make_weapon_placeholder(slot)
		_weapon_attachment.add_child(_equipped_weapon)


func _configure_weapon_transform(weapon: Node3D, slot: int) -> void:
	match slot:
		1:
			weapon.scale = Vector3.ONE * 2.5
			weapon.position = Vector3(0.0, -0.015, -0.045)
			weapon.rotation_degrees = Vector3(0.0, 0.0, 0.0)
		2:
			weapon.scale = Vector3.ONE * 0.85
			weapon.position = Vector3(0.0, -0.01, -0.24)
			weapon.rotation_degrees = Vector3(0.0, 90.0, 0.0)
		3:
			weapon.scale = Vector3.ONE * 0.015
			weapon.position = Vector3(0.0, -0.01, -0.24)
			weapon.rotation_degrees = Vector3(0.0, 90.0, 0.0)
		4:
			weapon.scale = Vector3.ONE * 0.2
			weapon.position = Vector3(0.0, 0.0, -0.30)
			weapon.rotation_degrees = Vector3(0.0, 90.0, 0.0)
		5:
			weapon.scale = Vector3.ONE * 0.25
			weapon.position = Vector3(0.0, -0.025, -0.035)
			weapon.rotation_degrees = Vector3.ZERO


func _make_weapon_placeholder(slot: int) -> Node3D:
	var root := Node3D.new()
	root.name = "GCSWeaponFallback"
	var body := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.055, 0.035, 0.16) if slot != 5 else Vector3(0.11, 0.12, 0.11)
	body.mesh = box
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.13, 0.15, 0.16) if slot != 5 else Color(0.22, 0.29, 0.13)
	material.metallic = 0.2
	body.material_override = material
	root.add_child(body)
	return root


func _find_weapon_hand(skeleton: Skeleton3D) -> int:
	for index in range(skeleton.get_bone_count()):
		var bone := (
			skeleton
			. get_bone_name(index)
			. to_lower()
			. replace("_", "")
			. replace(".", "")
			. replace(" ", "")
		)
		if (
			bone == "mixamorig:righthand"
			or bone == "righthand"
			or bone.ends_with("righthand")
			or bone == "handr"
		):
			return index
	return -1


func _play_visual_recoil() -> void:
	if _selected_weapon_slot == 0 or _selected_weapon_slot == 5:
		return
	if extra_animation_director != null:
		extra_animation_director.call("play_weapon_recoil", WEAPON_TYPES[_selected_weapon_slot])
	if is_instance_valid(_recoil_tween):
		_recoil_tween.kill()
	if _equipped_weapon == null:
		return
	var origin := _equipped_weapon.position
	var original_rotation := _equipped_weapon.rotation
	_recoil_tween = create_tween()
	_recoil_tween.tween_property(
		_equipped_weapon, "position", origin + Vector3(0.0, 0.0, 0.045), 0.055
	)
	_recoil_tween.parallel().tween_property(
		_equipped_weapon, "rotation", original_rotation + Vector3(-0.09, 0.0, 0.0), 0.055
	)
	_recoil_tween.tween_property(_equipped_weapon, "position", origin, 0.12)
	_recoil_tween.parallel().tween_property(_equipped_weapon, "rotation", original_rotation, 0.12)


func _on_mobile_camera_drag(delta: Vector2) -> void:
	camera_yaw -= delta.x * camera_sensitivity
	camera_pitch = clampf(camera_pitch - delta.y * camera_sensitivity, -0.75, 0.25)
	_update_camera()


func _setup_hero_animations() -> void:
	var skeleton := _find_skeleton(visual)
	if skeleton == null:
		push_warning(
			"GCS Hero: no Skeleton3D found; movement will work without skeletal animation."
		)
		return
	animation_player = AnimationPlayer.new()
	animation_player.name = "GCSAnimationPlayer"
	animation_player.root_node = NodePath("..")
	visual.add_child(animation_player)
	var library := AnimationLibrary.new()
	var skeleton_path := visual.get_path_to(skeleton)
	var loaded_count := 0
	loaded_count += _import_clip(IDLE_CLIP, "idle", skeleton_path, library)
	loaded_count += _import_clip(WALK_CLIP, "walk", skeleton_path, library)
	loaded_count += _import_clip(RUN_CLIP, "run", skeleton_path, library)
	if loaded_count > 0:
		var err := animation_player.add_animation_library("gcs", library)
		if err == OK:
			_play_animation("idle")
		else:
			push_warning("GCS could not register imported hero animation library: %s" % err)
	else:
		push_warning("GCS found no compatible bone tracks in the supplied animation GLBs.")


func _import_clip(
	path: String, clip_name: String, target_skeleton_path: NodePath, library: AnimationLibrary
) -> int:
	if not ResourceLoader.exists(path):
		push_warning("GCS animation file missing: " + path)
		return 0
	var packed := load(path) as PackedScene
	if packed == null:
		push_warning("GCS animation GLB did not import as a PackedScene: " + path)
		return 0
	var source_root := packed.instantiate()
	if source_root is Node3D:
		(source_root as Node3D).visible = false
	visual.add_child(source_root)
	var source_player := _find_animation_player(source_root)
	if source_player == null:
		source_root.queue_free()
		push_warning("GCS animation GLB has no AnimationPlayer: " + path)
		return 0
	var selected: Animation
	for animation_name in source_player.get_animation_list():
		if animation_name.to_upper() == "RESET":
			continue
		selected = source_player.get_animation(animation_name)
		if selected != null:
			break
	if selected == null:
		source_root.queue_free()
		push_warning("GCS animation GLB contains no usable clip: " + path)
		return 0
	var clip := selected.duplicate(true) as Animation
	var compatible_tracks := 0
	for track_index in range(clip.get_track_count()):
		var track_type := clip.track_get_type(track_index)
		if (
			track_type != Animation.TYPE_POSITION_3D
			and track_type != Animation.TYPE_ROTATION_3D
			and track_type != Animation.TYPE_SCALE_3D
		):
			continue
		var source_track_path := clip.track_get_path(track_index)
		if source_track_path.get_subname_count() < 1:
			continue
		var source_bone_name := source_track_path.get_subname(
			source_track_path.get_subname_count() - 1
		)
		var target_bone_name := _find_bone_name(source_bone_name)
		if target_bone_name.is_empty():
			continue
		clip.track_set_path(
			track_index, NodePath(str(target_skeleton_path) + ":" + target_bone_name)
		)
		compatible_tracks += 1
	source_root.queue_free()
	if compatible_tracks == 0:
		push_warning("GCS animation has no retargetable bone tracks: " + clip_name)
		return 0
	library.add_animation(clip_name, clip)
	print("GCS imported ", clip_name, " animation with ", compatible_tracks, " bone tracks.")
	return 1


func _find_bone_name(wanted: String) -> String:
	var skeleton := _find_skeleton(visual)
	if skeleton == null:
		return ""
	var exact := skeleton.find_bone(wanted)
	if exact >= 0:
		return skeleton.get_bone_name(exact)
	for index in range(skeleton.get_bone_count()):
		var actual := skeleton.get_bone_name(index)
		if actual.to_lower() == wanted.to_lower():
			return actual
	return ""


func _find_skeleton(node: Node) -> Skeleton3D:
	if node is Skeleton3D:
		return node as Skeleton3D
	for child in node.get_children():
		var found := _find_skeleton(child)
		if found != null:
			return found
	return null


func _find_animation_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node as AnimationPlayer
	for child in node.get_children():
		var found := _find_animation_player(child)
		if found != null:
			return found
	return null


func _play_animation(animation_name: String) -> void:
	if animation_player == null or not animation_player.has_animation("gcs/" + animation_name):
		return
	if current_animation == animation_name:
		return
	current_animation = animation_name
	if extra_animation_director != null:
		extra_animation_director.call("stop_animation")
	if _cinematic_activity_animator != null:
		_cinematic_activity_animator.call("stop_activity")
	if action_animation_rig != null:
		var cinematic_rig_player := action_animation_rig.get("animation_player") as AnimationPlayer
		if cinematic_rig_player != null:
			cinematic_rig_player.stop()
	if _selected_weapon_slot > 0 and _weapon_animation_bridge != null:
		var movement_speed := 0.0
		if animation_name == "walk":
			movement_speed = 1.0
		elif animation_name == "run":
			movement_speed = 5.0
		_weapon_animation_bridge.call("set_locomotion", movement_speed)
		return
	animation_player.play("gcs/" + animation_name, 0.18)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_rotate_camera(event.relative)
	elif event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_E:
		_toggle_vehicle_interaction()
	elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _rotate_camera(delta: Vector2) -> void:
	camera_yaw -= delta.x * camera_sensitivity
	camera_pitch = clampf(camera_pitch - delta.y * camera_sensitivity, -0.75, 0.25)
	_update_camera()


func _update_camera() -> void:
	camera_pivot.rotation = Vector3(camera_pitch, camera_yaw, 0.0)


func _physics_process(delta: float) -> void:
	if _vehicle_transitioning:
		return
	if is_instance_valid(_driving_vehicle):
		return
	if _swimming:
		velocity.x = move_toward(velocity.x, 0.0, acceleration * delta)
		velocity.z = move_toward(velocity.z, 0.0, acceleration * delta)
		velocity.y = 0.0
		move_and_slide()
		if mobile_input.length_squared() > 0.01:
			play_extra_animation("Swim Forward")
		else:
			play_extra_animation("Swim Idle")
		return
	var input_2d := mobile_input
	if input_2d.length_squared() < 0.01:
		input_2d = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		if input_2d == Vector2.ZERO:
			input_2d = Vector2(
				float(Input.is_key_pressed(KEY_D)) - float(Input.is_key_pressed(KEY_A)),
				float(Input.is_key_pressed(KEY_S)) - float(Input.is_key_pressed(KEY_W))
			)
	var basis := camera_pivot.global_transform.basis
	var forward := -basis.z
	var right := basis.x
	forward.y = 0.0
	right.y = 0.0
	forward = forward.normalized()
	right = right.normalized()
	var direction := (right * input_2d.x + forward * -input_2d.y).normalized()
	var running := mobile_run or Input.is_key_pressed(KEY_SHIFT)
	var target_speed := run_speed if running else walk_speed
	var target := direction * target_speed
	velocity.x = move_toward(velocity.x, target.x, acceleration * delta)
	velocity.z = move_toward(velocity.z, target.z, acceleration * delta)
	var jump_started := false
	if is_on_floor() and (Input.is_action_just_pressed("ui_accept") or _jump_requested):
		_jump_requested = false
		velocity.y = jump_velocity
		_was_airborne = true
		jump_started = true
		play_extra_animation("Run Jump")
		if _cinematic_camera_director != null:
			_cinematic_camera_director.call("play_landing_impact", 0.22)
		_landing_animation_lock = 0.25
	if not jump_started:
		if not is_on_floor():
			velocity.y -= gravity * delta
		else:
			if _was_airborne:
				_was_airborne = false
				_landing_animation_lock = 0.45
				play_extra_animation("Land Three Point")
				if _cinematic_camera_director != null:
					_cinematic_camera_director.call("play_landing_impact", 1.0)
			velocity.y = maxf(velocity.y, 0.0)
	move_and_slide()
	if _landing_animation_lock > 0.0:
		_landing_animation_lock = maxf(0.0, _landing_animation_lock - delta)
		if _landing_animation_lock > 0.0:
			return
	if direction.length_squared() > 0.01:
		visual.rotation.y = lerp_angle(
			visual.rotation.y, atan2(direction.x, direction.z), delta * 10.0
		)
		_play_animation("run" if running else "walk")
	else:
		_play_animation("idle")
