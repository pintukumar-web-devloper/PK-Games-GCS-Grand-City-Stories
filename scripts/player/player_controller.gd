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

@onready var camera_pivot: Node3D = $CameraPivot
@onready var visual: Node3D = $HeroVisual

var camera_yaw: float = 0.0
var camera_pitch: float = -0.18
var mobile_input := Vector2.ZERO
var mobile_run := false
var animation_player: AnimationPlayer
var current_animation := ""
var extra_animation_director: Node
var action_animation_rig: Node
var _was_airborne := false
var _landing_animation_lock := 0.0
var _swimming := false
var _jump_requested := false

func _ready() -> void:
	camera_yaw = rotation.y
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_setup_hero_animations()
	_setup_extra_animations()
	_setup_action_animation_rig()
	_setup_mobile_hud()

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

func play_gameplay_action(action_name: String, blend: float = 0.12) -> bool:
	if action_animation_rig == null:
		return false
	if animation_player != null:
		animation_player.stop()
	if extra_animation_director != null:
		extra_animation_director.call("stop_animation")
	current_animation = "action:" + action_name
	return bool(action_animation_rig.call("play", action_name, blend))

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
	if animation_player != null:
		animation_player.stop()
	var played: bool = bool(extra_animation_director.call("play_animation", clip_name, blend))
	if played:
		current_animation = state_name
	return played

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
	hud.move_changed.connect(func(value: Vector2): mobile_input = value)
	hud.run_changed.connect(func(value: bool): mobile_run = value)
	hud.jump_pressed.connect(func(): _jump_requested = true)
	hud.camera_dragged.connect(_on_mobile_camera_drag)

func _on_mobile_camera_drag(delta: Vector2) -> void:
	camera_yaw -= delta.x * camera_sensitivity
	camera_pitch = clampf(camera_pitch - delta.y * camera_sensitivity, -0.75, 0.25)
	_update_camera()

func _setup_hero_animations() -> void:
	var skeleton := _find_skeleton(visual)
	if skeleton == null:
		push_warning("GCS Hero: no Skeleton3D found; movement will work without skeletal animation.")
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

func _import_clip(path: String, clip_name: String, target_skeleton_path: NodePath, library: AnimationLibrary) -> int:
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
		if track_type != Animation.TYPE_POSITION_3D and track_type != Animation.TYPE_ROTATION_3D and track_type != Animation.TYPE_SCALE_3D:
			continue
		var source_track_path := clip.track_get_path(track_index)
		if source_track_path.get_subname_count() < 1:
			continue
		var source_bone_name := source_track_path.get_subname(source_track_path.get_subname_count() - 1)
		var target_bone_name := _find_bone_name(source_bone_name)
		if target_bone_name.is_empty():
			continue
		clip.track_set_path(track_index, NodePath(str(target_skeleton_path) + ":" + target_bone_name))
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
	animation_player.play("gcs/" + animation_name, 0.18)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_rotate_camera(event.relative)
	elif event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _rotate_camera(delta: Vector2) -> void:
	camera_yaw -= delta.x * camera_sensitivity
	camera_pitch = clampf(camera_pitch - delta.y * camera_sensitivity, -0.75, 0.25)
	_update_camera()

func _update_camera() -> void:
	camera_pivot.rotation = Vector3(camera_pitch, camera_yaw, 0.0)

func _physics_process(delta: float) -> void:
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
		_landing_animation_lock = 0.25
	if not jump_started:
		if not is_on_floor():
			velocity.y -= gravity * delta
		else:
			if _was_airborne:
				_was_airborne = false
				_landing_animation_lock = 0.45
				play_extra_animation("Land Three Point")
			velocity.y = maxf(velocity.y, 0.0)
	move_and_slide()
	if _landing_animation_lock > 0.0:
		_landing_animation_lock = maxf(0.0, _landing_animation_lock - delta)
		if _landing_animation_lock > 0.0:
			return
	if direction.length_squared() > 0.01:
		visual.rotation.y = lerp_angle(visual.rotation.y, atan2(direction.x, direction.z), delta * 10.0)
		_play_animation("run" if running else "walk")
	else:
		_play_animation("idle")
