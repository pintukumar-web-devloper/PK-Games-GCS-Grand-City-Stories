extends Node3D

const MAX_IMAGE_DIMENSION := 1024
const MEDIA_PLAY_DISTANCE := 420.0

@export var screen_id := ""
@export var surface_path: NodePath
@export var label_path: NodePath

var _manager: Node
var _surface: MeshInstance3D
var _fallback_label: Label3D
var _base_material: StandardMaterial3D
var _video_viewport: SubViewport
var _video_player: VideoStreamPlayer
var _active_campaign_id := ""
var _rendered_elapsed := 0.0
var _payload_cache := ""


func _ready() -> void:
	_surface = get_node_or_null(surface_path) as MeshInstance3D
	_fallback_label = get_node_or_null(label_path) as Label3D
	if _surface == null:
		push_error("GCS city media screen has no valid surface: " + screen_id)
		return
	var source_material := _surface.material_override as StandardMaterial3D
	if source_material == null:
		source_material = StandardMaterial3D.new()
		source_material.albedo_color = Color(0.015, 0.035, 0.055)
		source_material.emission_enabled = true
		source_material.emission = Color(0.025, 0.16, 0.24)
		source_material.emission_energy_multiplier = 1.4
	_base_material = source_material.duplicate() as StandardMaterial3D
	_surface.visibility_range_end = 500.0
	_surface.visibility_range_end_margin = 60.0
	_surface.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	_manager = get_node_or_null("/root/GCSCityMedia")
	if _manager == null:
		push_error("GCS city media manager autoload is unavailable.")
		return
	_manager.call("register_screen", screen_id, self)


func _exit_tree() -> void:
	if is_instance_valid(_manager):
		_manager.call("unregister_screen", screen_id, self)


func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	var in_range := (
		camera != null
		and global_position.distance_to(camera.global_position) <= MEDIA_PLAY_DISTANCE
	)
	if _video_player != null:
		if in_range:
			_video_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			if not _video_player.is_playing():
				_video_player.play()
		else:
			_video_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
			if _video_player.is_playing():
				_video_player.stop()
	if _active_campaign_id.is_empty() or not is_instance_valid(_manager) or not in_range:
		return
	var is_rendering := _video_player != null and _video_player.is_playing()
	if _video_player == null:
		is_rendering = _surface != null and _surface.material_override != null
	if not is_rendering:
		return
	_rendered_elapsed += delta
	if _rendered_elapsed < 15.0:
		return
	_rendered_elapsed = 0.0
	_manager.call("report_playback", screen_id, _active_campaign_id, 15.0)


func apply_media_payload(payload: Dictionary) -> bool:
	var serialized := JSON.stringify(payload)
	if serialized == _payload_cache:
		return true
	var campaign_id := str(payload.get("campaign_id", ""))
	var kind := str(payload.get("kind", "announcement"))
	var media_path := str(payload.get("media_path", ""))
	_clear_video()
	_active_campaign_id = ""
	_rendered_elapsed = 0.0

	if not campaign_id.is_empty():
		match kind:
			"image":
				var image := Image.load_from_file(media_path)
				if image == null or image.is_empty():
					return false
				var largest_dimension := maxi(image.get_width(), image.get_height())
				if largest_dimension > MAX_IMAGE_DIMENSION:
					var scale_factor := float(MAX_IMAGE_DIMENSION) / float(largest_dimension)
					image.resize(
						roundi(float(image.get_width()) * scale_factor),
						roundi(float(image.get_height()) * scale_factor),
						Image.INTERPOLATE_LANCZOS
					)
				var texture := ImageTexture.create_from_image(image)
				_set_screen_texture(texture)
			"video":
				if not _start_video(media_path):
					return false
			_:
				return false
		_active_campaign_id = campaign_id
		if _fallback_label != null:
			_fallback_label.visible = false
	else:
		if _surface != null:
			_surface.material_override = _base_material.duplicate()
		if _fallback_label != null:
			_fallback_label.text = (
				str(payload.get("title", "GCS UPDATE")) + "\n" + str(payload.get("body", ""))
			)
			_fallback_label.visible = true

	_payload_cache = serialized
	return true


func _set_screen_texture(texture: Texture2D) -> void:
	var material := _base_material.duplicate() as StandardMaterial3D
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color.WHITE
	material.albedo_texture = texture
	material.emission_enabled = true
	material.emission = Color.WHITE
	material.emission_texture = texture
	material.emission_energy_multiplier = 0.7
	_surface.material_override = material


func _start_video(media_path: String) -> bool:
	var stream := ResourceLoader.load(media_path) as VideoStream
	if stream == null:
		push_warning("GCS ad video is not a supported VideoStream: " + media_path)
		return false
	_video_viewport = SubViewport.new()
	_video_viewport.name = "AdVideoViewport"
	_video_viewport.size = Vector2i(256, 144)
	_video_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_video_viewport)
	_video_player = VideoStreamPlayer.new()
	_video_player.name = "AdVideoPlayer"
	_video_player.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_video_player.stream = stream
	_video_viewport.add_child(_video_player)
	_set_screen_texture(_video_viewport.get_texture())
	return true


func _clear_video() -> void:
	if is_instance_valid(_video_player):
		_video_player.stop()
	if is_instance_valid(_video_viewport):
		_video_viewport.queue_free()
	_video_player = null
	_video_viewport = null
