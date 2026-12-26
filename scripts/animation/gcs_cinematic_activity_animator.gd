extends Node
class_name GCSCinematicActivityAnimator
## Reusable cinematic humanoid activity clips for GCS.
## Attach beneath a character controller; set visual_path to its rigged visual.
## Generates only uniquely prefixed clips and never overwrites imported animations.

@export var visual_path: NodePath = NodePath("../HeroVisual")
@export var blend_time := 0.22
@export var playback_speed := 1.0

const LIBRARY_NAME := "gcs_cinematic"
const CLIP_NAMES := [
	"Idle_Breathing", "Walk_Cinematic", "Run_Cinematic", "Talk_Gesture",
	"Salute", "Lookout", "Helm_Operate", "Pilot_Operate", "Deck_Work",
	"Swim_Cinematic", "Climb_Cinematic", "Hit_React", "Knockdown_Recovery",
	"Rescue_Assist", "March_Ceremonial", "Guard_Stand", "Radio_Communicate",
	"Signal_Flag", "Cabin_Crew", "Crouch_Idle", "Stand_From_Crouch",
	"Sit_Down", "Stand_Up", "Pick_Up", "Jump_Takeoff", "Jump_Land",
	"Turn_Left", "Turn_Right", "Start_Walk", "Stop_Walk", "Interact_Object",
	"Point_Direction", "Inspect_Object", "Wave_Greeting", "Phone_Call",
	"Text_On_Phone", "Handshake", "Open_Door", "Close_Door", "Knock_Door",
	"Carry_Box", "Push_Cart", "Pull_Object", "Drink_Cup", "Eat_Meal",
	"Sleep_Standing", "Wake_Up", "Kneel_Down", "Kneel_Idle", "Stand_From_Kneel",
	"Climb_Stairs", "Walk_Carrying", "Look_Around", "Greet_Customer",
	"Browse_Shelf", "Work_Console", "Applause", "Laugh_Gesture",
	"Think_Gesture", "Listen_Attentive", "Hands_On_Hips", "Stretch_Body",
	"Check_Wristwatch", "Cross_Arms", "Guide_Person", "Offer_Item",
	"Receive_Item", "Sweep_Floor", "Mop_Floor", "Water_Plants",
	"Take_Photo", "Use_Binoculars", "Read_Document", "Write_Clipboard"
]

var animation_player: AnimationPlayer
var _visual: Node3D
var _skeleton: Skeleton3D
var _library := AnimationLibrary.new()

func _ready() -> void:
	_visual = get_node_or_null(visual_path) as Node3D
	if _visual == null:
		push_warning("GCSCinematicActivityAnimator: visual not found: " + str(visual_path))
		return
	_skeleton = _find_skeleton(_visual)
	if _skeleton == null:
		push_warning("GCSCinematicActivityAnimator: no Skeleton3D found.")
		return
	animation_player = AnimationPlayer.new()
	animation_player.name = "GCSCinematicActivityPlayer"
	animation_player.root_node = NodePath("..")
	_visual.add_child(animation_player)
	_build_all_clips()
	var error := animation_player.add_animation_library(LIBRARY_NAME, _library)
	if error != OK:
		push_warning("GCSCinematicActivityAnimator: could not register library: %s" % error)
		animation_player.queue_free()
		animation_player = null

func play_activity(activity: String, blend: float = -1.0, speed: float = -1.0) -> bool:
	if animation_player == null:
		return false
	var clip := _canonical_name(activity)
	if clip.is_empty() or not animation_player.has_animation(LIBRARY_NAME + "/" + clip):
		return false
	animation_player.play(LIBRARY_NAME + "/" + clip,
		blend_time if blend < 0.0 else maxf(0.0, blend),
		playback_speed if speed < 0.0 else speed)
	return true

func stop_activity() -> void:
	if animation_player != null:
		animation_player.stop()

func has_activity(activity: String) -> bool:
	if animation_player == null:
		return false
	var clip := _canonical_name(activity)
	return not clip.is_empty() and animation_player.has_animation(LIBRARY_NAME + "/" + clip)

func get_available_activities() -> PackedStringArray:
	return PackedStringArray(CLIP_NAMES)

func _canonical_name(value: String) -> String:
	var wanted := value.to_lower().replace("-", "_").replace(" ", "_")
	for clip in CLIP_NAMES:
		if clip.to_lower() == wanted:
			return clip
	return ""

func _build_all_clips() -> void:
	_add_cycle("Idle_Breathing", 2.8, {
		"spine": [Vector3.RIGHT, 0.018],
		"chest": [Vector3.RIGHT, 0.026],
		"neck": [Vector3.UP, 0.012]
	})
	_add_cycle("Walk_Cinematic", 1.05, {
		"left_leg": [Vector3.RIGHT, 0.48], "right_leg": [Vector3.RIGHT, -0.48],
		"left_arm": [Vector3.RIGHT, -0.38], "right_arm": [Vector3.RIGHT, 0.38],
		"spine": [Vector3.FORWARD, 0.035]
	})
	_add_cycle("Run_Cinematic", 0.72, {
		"left_leg": [Vector3.RIGHT, 0.78], "right_leg": [Vector3.RIGHT, -0.78],
		"left_arm": [Vector3.RIGHT, -0.68], "right_arm": [Vector3.RIGHT, 0.68],
		"spine": [Vector3.RIGHT, -0.07], "chest": [Vector3.RIGHT, 0.045]
	})
	_add_cycle("Talk_Gesture", 2.0, {
		"neck": [Vector3.UP, 0.045], "chest": [Vector3.FORWARD, 0.035],
		"right_arm": [Vector3.RIGHT, 0.18], "right_forearm": [Vector3.UP, 0.22]
	})
	_add_action("Salute", 1.15, {
		"right_arm": [Vector3.FORWARD, -0.95], "right_forearm": [Vector3.RIGHT, -1.05],
		"neck": [Vector3.RIGHT, -0.08], "chest": [Vector3.RIGHT, 0.035]
	})
	_add_cycle("Lookout", 2.6, {
		"neck": [Vector3.UP, 0.12], "chest": [Vector3.UP, 0.025],
		"left_arm": [Vector3.RIGHT, -0.08]
	})
	_add_cycle("Helm_Operate", 1.8, {
		"left_arm": [Vector3.RIGHT, -0.62], "right_arm": [Vector3.RIGHT, -0.62],
		"left_forearm": [Vector3.UP, 0.18], "right_forearm": [Vector3.UP, -0.18],
		"chest": [Vector3.RIGHT, 0.018]
	})
	_add_cycle("Pilot_Operate", 1.5, {
		"left_arm": [Vector3.RIGHT, -0.58], "right_arm": [Vector3.RIGHT, -0.58],
		"left_forearm": [Vector3.UP, 0.12], "right_forearm": [Vector3.UP, -0.12],
		"neck": [Vector3.UP, 0.035]
	})
	_add_cycle("Deck_Work", 1.35, {
		"left_arm": [Vector3.RIGHT, -0.42], "right_arm": [Vector3.RIGHT, 0.38],
		"spine": [Vector3.RIGHT, 0.10], "left_leg": [Vector3.RIGHT, 0.12]
	})
	_add_cycle("Swim_Cinematic", 1.25, {
		"left_arm": [Vector3.RIGHT, 0.72], "right_arm": [Vector3.RIGHT, -0.72],
		"left_leg": [Vector3.RIGHT, 0.22], "right_leg": [Vector3.RIGHT, -0.22],
		"chest": [Vector3.RIGHT, 0.06]
	})
	_add_cycle("Climb_Cinematic", 1.1, {
		"left_arm": [Vector3.RIGHT, -0.82], "right_arm": [Vector3.RIGHT, 0.82],
		"left_leg": [Vector3.RIGHT, 0.45], "right_leg": [Vector3.RIGHT, -0.45],
		"spine": [Vector3.RIGHT, -0.08]
	})
	_add_action("Hit_React", 0.62, {
		"chest": [Vector3.RIGHT, -0.20], "neck": [Vector3.RIGHT, 0.10],
		"left_arm": [Vector3.RIGHT, -0.32], "right_arm": [Vector3.RIGHT, -0.32]
	})
	_add_action("Knockdown_Recovery", 1.6, {
		"spine": [Vector3.RIGHT, -0.48], "left_leg": [Vector3.RIGHT, 0.32],
		"right_leg": [Vector3.RIGHT, 0.32], "left_arm": [Vector3.RIGHT, -0.28],
		"right_arm": [Vector3.RIGHT, -0.28]
	})
	_add_action("Rescue_Assist", 1.4, {
		"spine": [Vector3.RIGHT, 0.24], "left_arm": [Vector3.RIGHT, -0.52],
		"right_arm": [Vector3.RIGHT, -0.52], "neck": [Vector3.RIGHT, 0.08]
	})
	_add_cycle("March_Ceremonial", 1.0, {
		"left_leg": [Vector3.RIGHT, 0.62], "right_leg": [Vector3.RIGHT, -0.62],
		"left_arm": [Vector3.RIGHT, -0.48], "right_arm": [Vector3.RIGHT, 0.48],
		"chest": [Vector3.RIGHT, 0.025]
	})
	_add_cycle("Guard_Stand", 3.0, {
		"spine": [Vector3.RIGHT, 0.012], "chest": [Vector3.RIGHT, 0.018],
		"neck": [Vector3.UP, 0.018]
	})
	_add_cycle("Radio_Communicate", 2.1, {
		"right_arm": [Vector3.RIGHT, -0.48], "right_forearm": [Vector3.UP, 0.58],
		"neck": [Vector3.UP, 0.04], "chest": [Vector3.FORWARD, 0.025]
	})
	_add_cycle("Signal_Flag", 1.5, {
		"right_arm": [Vector3.RIGHT, -0.82], "right_forearm": [Vector3.FORWARD, 0.45],
		"left_arm": [Vector3.RIGHT, -0.25], "chest": [Vector3.UP, 0.04]
	})
	_add_cycle("Cabin_Crew", 2.0, {
		"left_arm": [Vector3.RIGHT, -0.18], "right_arm": [Vector3.RIGHT, -0.18],
		"right_forearm": [Vector3.UP, 0.16], "neck": [Vector3.UP, 0.035]
	})


	# Additional gameplay transitions and grounded cinematic interactions.
	# These are skeleton-relative procedural clips; final quality depends on rig bone mapping.
	_add_cycle("Crouch_Idle", 2.0, {
		"spine": [Vector3.RIGHT, -0.22], "left_leg": [Vector3.RIGHT, 0.42],
		"right_leg": [Vector3.RIGHT, 0.42], "left_arm": [Vector3.RIGHT, -0.16],
		"right_arm": [Vector3.RIGHT, -0.16], "neck": [Vector3.UP, 0.025]
	})
	_add_action("Stand_From_Crouch", 0.95, {
		"spine": [Vector3.RIGHT, 0.20], "left_leg": [Vector3.RIGHT, -0.38],
		"right_leg": [Vector3.RIGHT, -0.38], "left_arm": [Vector3.RIGHT, 0.10],
		"right_arm": [Vector3.RIGHT, 0.10]
	})
	_add_action("Sit_Down", 1.0, {
		"spine": [Vector3.RIGHT, -0.12], "left_leg": [Vector3.RIGHT, 0.72],
		"right_leg": [Vector3.RIGHT, 0.72], "left_arm": [Vector3.RIGHT, -0.12],
		"right_arm": [Vector3.RIGHT, -0.12]
	})
	_add_action("Stand_Up", 0.9, {
		"spine": [Vector3.RIGHT, 0.16], "left_leg": [Vector3.RIGHT, -0.62],
		"right_leg": [Vector3.RIGHT, -0.62], "left_arm": [Vector3.RIGHT, 0.08],
		"right_arm": [Vector3.RIGHT, 0.08]
	})
	_add_action("Pick_Up", 0.85, {
		"spine": [Vector3.RIGHT, 0.34], "left_arm": [Vector3.RIGHT, -0.30],
		"right_arm": [Vector3.RIGHT, -0.42], "right_forearm": [Vector3.RIGHT, -0.35],
		"neck": [Vector3.RIGHT, 0.12]
	})
	_add_action("Jump_Takeoff", 0.42, {
		"spine": [Vector3.RIGHT, -0.12], "left_leg": [Vector3.RIGHT, -0.42],
		"right_leg": [Vector3.RIGHT, -0.42], "left_arm": [Vector3.RIGHT, -0.42],
		"right_arm": [Vector3.RIGHT, -0.42]
	})
	_add_action("Jump_Land", 0.58, {
		"spine": [Vector3.RIGHT, -0.30], "left_leg": [Vector3.RIGHT, 0.48],
		"right_leg": [Vector3.RIGHT, 0.48], "left_arm": [Vector3.RIGHT, -0.24],
		"right_arm": [Vector3.RIGHT, -0.24]
	})
	_add_action("Turn_Left", 0.48, {
		"spine": [Vector3.UP, -0.48], "chest": [Vector3.UP, -0.30],
		"neck": [Vector3.UP, -0.22], "left_arm": [Vector3.RIGHT, -0.10],
		"right_arm": [Vector3.RIGHT, 0.10]
	})
	_add_action("Turn_Right", 0.48, {
		"spine": [Vector3.UP, 0.48], "chest": [Vector3.UP, 0.30],
		"neck": [Vector3.UP, 0.22], "left_arm": [Vector3.RIGHT, 0.10],
		"right_arm": [Vector3.RIGHT, -0.10]
	})
	_add_action("Start_Walk", 0.34, {
		"spine": [Vector3.RIGHT, 0.07], "left_leg": [Vector3.RIGHT, 0.28],
		"right_leg": [Vector3.RIGHT, -0.28], "left_arm": [Vector3.RIGHT, -0.24],
		"right_arm": [Vector3.RIGHT, 0.24]
	})
	_add_action("Stop_Walk", 0.30, {
		"spine": [Vector3.RIGHT, -0.025], "left_leg": [Vector3.RIGHT, 0.08],
		"right_leg": [Vector3.RIGHT, -0.08], "left_arm": [Vector3.RIGHT, -0.05],
		"right_arm": [Vector3.RIGHT, 0.05]
	})
	_add_action("Interact_Object", 0.9, {
		"spine": [Vector3.RIGHT, 0.12], "right_arm": [Vector3.RIGHT, -0.46],
		"right_forearm": [Vector3.RIGHT, -0.38], "neck": [Vector3.RIGHT, 0.06]
	})
	_add_action("Point_Direction", 0.72, {
		"spine": [Vector3.UP, 0.08], "right_arm": [Vector3.RIGHT, -1.05],
		"right_forearm": [Vector3.RIGHT, -0.12], "neck": [Vector3.UP, 0.08]
	})
	_add_cycle("Inspect_Object", 1.8, {
		"spine": [Vector3.RIGHT, 0.12], "neck": [Vector3.RIGHT, 0.14],
		"right_arm": [Vector3.RIGHT, -0.30], "right_forearm": [Vector3.RIGHT, -0.22]
	})

	# Everyday civilian, shop, service, travel and cinematic background actions.
	_add_action("Wave_Greeting", 0.85, {
		"right_arm": [Vector3.RIGHT, -1.05], "right_forearm": [Vector3.FORWARD, 0.35],
		"neck": [Vector3.UP, 0.05], "chest": [Vector3.RIGHT, 0.025]
	})
	_add_cycle("Phone_Call", 3.0, {
		"right_arm": [Vector3.RIGHT, -0.72], "right_forearm": [Vector3.UP, 0.62],
		"neck": [Vector3.RIGHT, 0.12], "chest": [Vector3.FORWARD, 0.025]
	})
	_add_cycle("Text_On_Phone", 2.2, {
		"left_arm": [Vector3.RIGHT, -0.42], "right_arm": [Vector3.RIGHT, -0.42],
		"left_forearm": [Vector3.UP, 0.30], "right_forearm": [Vector3.UP, 0.30],
		"neck": [Vector3.RIGHT, 0.18]
	})
	_add_action("Handshake", 0.95, {
		"right_arm": [Vector3.RIGHT, -0.48], "right_forearm": [Vector3.UP, 0.18],
		"chest": [Vector3.FORWARD, 0.06]
	})
	_add_action("Open_Door", 0.82, {
		"right_arm": [Vector3.RIGHT, -0.58], "right_forearm": [Vector3.UP, 0.22],
		"spine": [Vector3.UP, 0.12], "neck": [Vector3.UP, 0.05]
	})
	_add_action("Close_Door", 0.72, {
		"right_arm": [Vector3.RIGHT, -0.42], "right_forearm": [Vector3.UP, -0.18],
		"spine": [Vector3.UP, -0.08]
	})
	_add_action("Knock_Door", 0.75, {
		"right_arm": [Vector3.RIGHT, -0.70], "right_forearm": [Vector3.UP, 0.48],
		"neck": [Vector3.UP, 0.08]
	})
	_add_cycle("Carry_Box", 1.7, {
		"left_arm": [Vector3.RIGHT, -0.52], "right_arm": [Vector3.RIGHT, -0.52],
		"left_forearm": [Vector3.UP, 0.22], "right_forearm": [Vector3.UP, 0.22],
		"spine": [Vector3.RIGHT, -0.035]
	})
	_add_cycle("Push_Cart", 1.4, {
		"left_arm": [Vector3.RIGHT, -0.72], "right_arm": [Vector3.RIGHT, -0.72],
		"left_forearm": [Vector3.UP, 0.18], "right_forearm": [Vector3.UP, 0.18],
		"spine": [Vector3.RIGHT, 0.06]
	})
	_add_cycle("Pull_Object", 1.5, {
		"left_arm": [Vector3.RIGHT, -0.42], "right_arm": [Vector3.RIGHT, -0.42],
		"left_forearm": [Vector3.UP, -0.28], "right_forearm": [Vector3.UP, -0.28],
		"spine": [Vector3.RIGHT, -0.12]
	})
	_add_cycle("Drink_Cup", 2.0, {
		"right_arm": [Vector3.RIGHT, -0.32], "right_forearm": [Vector3.UP, 0.72],
		"neck": [Vector3.RIGHT, 0.12]
	})
	_add_cycle("Eat_Meal", 1.8, {
		"right_arm": [Vector3.RIGHT, -0.28], "right_forearm": [Vector3.UP, 0.62],
		"neck": [Vector3.RIGHT, 0.08]
	})
	_add_cycle("Sleep_Standing", 3.5, {
		"spine": [Vector3.RIGHT, -0.10], "neck": [Vector3.RIGHT, 0.22],
		"left_arm": [Vector3.RIGHT, 0.12], "right_arm": [Vector3.RIGHT, 0.12]
	})
	_add_action("Wake_Up", 1.15, {
		"spine": [Vector3.RIGHT, 0.20], "neck": [Vector3.RIGHT, -0.12],
		"left_arm": [Vector3.RIGHT, -0.18], "right_arm": [Vector3.RIGHT, -0.18]
	})
	_add_action("Kneel_Down", 0.85, {
		"spine": [Vector3.RIGHT, 0.14], "left_leg": [Vector3.RIGHT, 0.88],
		"right_leg": [Vector3.RIGHT, 0.88], "left_arm": [Vector3.RIGHT, -0.10],
		"right_arm": [Vector3.RIGHT, -0.10]
	})
	_add_cycle("Kneel_Idle", 2.4, {
		"spine": [Vector3.RIGHT, 0.08], "left_leg": [Vector3.RIGHT, 0.78],
		"right_leg": [Vector3.RIGHT, 0.78], "neck": [Vector3.UP, 0.025]
	})
	_add_action("Stand_From_Kneel", 0.95, {
		"spine": [Vector3.RIGHT, -0.10], "left_leg": [Vector3.RIGHT, -0.70],
		"right_leg": [Vector3.RIGHT, -0.70], "left_arm": [Vector3.RIGHT, 0.12],
		"right_arm": [Vector3.RIGHT, 0.12]
	})
	_add_cycle("Climb_Stairs", 0.92, {
		"left_leg": [Vector3.RIGHT, 0.62], "right_leg": [Vector3.RIGHT, -0.62],
		"left_arm": [Vector3.RIGHT, -0.34], "right_arm": [Vector3.RIGHT, 0.34],
		"spine": [Vector3.RIGHT, 0.07]
	})
	_add_cycle("Walk_Carrying", 1.12, {
		"left_leg": [Vector3.RIGHT, 0.42], "right_leg": [Vector3.RIGHT, -0.42],
		"left_arm": [Vector3.RIGHT, -0.52], "right_arm": [Vector3.RIGHT, -0.52],
		"left_forearm": [Vector3.UP, 0.18], "right_forearm": [Vector3.UP, 0.18]
	})
	_add_cycle("Look_Around", 2.8, {
		"neck": [Vector3.UP, 0.22], "chest": [Vector3.UP, 0.07],
		"spine": [Vector3.UP, -0.04]
	})
	_add_action("Greet_Customer", 0.9, {
		"right_arm": [Vector3.RIGHT, -0.68], "right_forearm": [Vector3.UP, 0.18],
		"chest": [Vector3.FORWARD, 0.06]
	})
	_add_cycle("Browse_Shelf", 2.3, {
		"right_arm": [Vector3.RIGHT, -0.54], "right_forearm": [Vector3.UP, 0.24],
		"neck": [Vector3.RIGHT, 0.14], "spine": [Vector3.RIGHT, 0.08]
	})
	_add_cycle("Work_Console", 1.8, {
		"left_arm": [Vector3.RIGHT, -0.38], "right_arm": [Vector3.RIGHT, -0.38],
		"left_forearm": [Vector3.UP, 0.20], "right_forearm": [Vector3.UP, 0.20],
		"neck": [Vector3.RIGHT, 0.08]
	})
	_add_cycle("Applause", 0.72, {
		"left_arm": [Vector3.RIGHT, -0.72], "right_arm": [Vector3.RIGHT, -0.72],
		"left_forearm": [Vector3.UP, 0.52], "right_forearm": [Vector3.UP, 0.52],
		"chest": [Vector3.RIGHT, 0.025]
	})
	_add_cycle("Laugh_Gesture", 2.0, {
		"spine": [Vector3.RIGHT, -0.12], "chest": [Vector3.RIGHT, -0.10],
		"neck": [Vector3.RIGHT, 0.08], "right_arm": [Vector3.RIGHT, -0.24]
	})
	_add_cycle("Think_Gesture", 2.8, {
		"right_arm": [Vector3.RIGHT, -0.58], "right_forearm": [Vector3.UP, 0.72],
		"neck": [Vector3.RIGHT, 0.12], "spine": [Vector3.RIGHT, 0.04]
	})
	_add_cycle("Listen_Attentive", 2.5, {
		"neck": [Vector3.UP, 0.12], "chest": [Vector3.FORWARD, 0.04],
		"spine": [Vector3.RIGHT, 0.02]
	})
	_add_cycle("Hands_On_Hips", 2.6, {
		"left_arm": [Vector3.RIGHT, 0.28], "right_arm": [Vector3.RIGHT, 0.28],
		"left_forearm": [Vector3.UP, 0.42], "right_forearm": [Vector3.UP, -0.42]
	})
	_add_action("Stretch_Body", 1.25, {
		"left_arm": [Vector3.RIGHT, -1.05], "right_arm": [Vector3.RIGHT, -1.05],
		"chest": [Vector3.RIGHT, 0.12], "spine": [Vector3.RIGHT, -0.08]
	})
	_add_action("Check_Wristwatch", 0.9, {
		"left_arm": [Vector3.RIGHT, -0.38], "left_forearm": [Vector3.UP, 0.50],
		"neck": [Vector3.RIGHT, 0.18]
	})
	_add_cycle("Cross_Arms", 2.8, {
		"left_arm": [Vector3.RIGHT, -0.28], "right_arm": [Vector3.RIGHT, -0.28],
		"left_forearm": [Vector3.UP, 0.72], "right_forearm": [Vector3.UP, -0.72]
	})
	_add_action("Guide_Person", 0.85, {
		"right_arm": [Vector3.RIGHT, -0.95], "right_forearm": [Vector3.UP, 0.12],
		"neck": [Vector3.UP, 0.05]
	})
	_add_action("Offer_Item", 0.95, {
		"right_arm": [Vector3.RIGHT, -0.48], "right_forearm": [Vector3.UP, -0.18],
		"spine": [Vector3.FORWARD, 0.08]
	})
	_add_action("Receive_Item", 0.82, {
		"left_arm": [Vector3.RIGHT, -0.48], "right_arm": [Vector3.RIGHT, -0.48],
		"left_forearm": [Vector3.UP, 0.18], "right_forearm": [Vector3.UP, 0.18]
	})
	_add_cycle("Sweep_Floor", 1.6, {
		"spine": [Vector3.RIGHT, 0.18], "left_arm": [Vector3.RIGHT, -0.32],
		"right_arm": [Vector3.RIGHT, -0.58], "right_forearm": [Vector3.UP, 0.18]
	})
	_add_cycle("Mop_Floor", 1.8, {
		"spine": [Vector3.RIGHT, 0.20], "left_arm": [Vector3.RIGHT, -0.30],
		"right_arm": [Vector3.RIGHT, -0.52], "right_forearm": [Vector3.UP, 0.12]
	})
	_add_cycle("Water_Plants", 2.0, {
		"spine": [Vector3.RIGHT, 0.12], "right_arm": [Vector3.RIGHT, -0.58],
		"right_forearm": [Vector3.UP, 0.38], "neck": [Vector3.RIGHT, 0.10]
	})
	_add_action("Take_Photo", 0.9, {
		"left_arm": [Vector3.RIGHT, -0.52], "right_arm": [Vector3.RIGHT, -0.52],
		"left_forearm": [Vector3.UP, 0.32], "right_forearm": [Vector3.UP, 0.32],
		"neck": [Vector3.UP, 0.08]
	})
	_add_cycle("Use_Binoculars", 2.4, {
		"left_arm": [Vector3.RIGHT, -0.48], "right_arm": [Vector3.RIGHT, -0.48],
		"left_forearm": [Vector3.UP, 0.52], "right_forearm": [Vector3.UP, 0.52],
		"neck": [Vector3.UP, 0.10]
	})
	_add_cycle("Read_Document", 2.8, {
		"left_arm": [Vector3.RIGHT, -0.34], "right_arm": [Vector3.RIGHT, -0.34],
		"left_forearm": [Vector3.UP, 0.22], "right_forearm": [Vector3.UP, 0.22],
		"neck": [Vector3.RIGHT, 0.15]
	})
	_add_cycle("Write_Clipboard", 2.2, {
		"left_arm": [Vector3.RIGHT, -0.30], "right_arm": [Vector3.RIGHT, -0.40],
		"left_forearm": [Vector3.UP, 0.18], "right_forearm": [Vector3.UP, 0.38],
		"neck": [Vector3.RIGHT, 0.12]
	})

func _add_cycle(label: String, duration: float, roles: Dictionary) -> void:
	var clip := Animation.new()
	clip.resource_name = label
	clip.length = duration
	clip.loop_mode = Animation.LOOP_LINEAR
	for role in roles:
		var spec: Array = roles[role]
		_add_role_track(clip, str(role), spec[0], float(spec[1]), true)
	_library.add_animation(label, clip)

func _add_action(label: String, duration: float, roles: Dictionary) -> void:
	var clip := Animation.new()
	clip.resource_name = label
	clip.length = duration
	clip.loop_mode = Animation.LOOP_NONE
	for role in roles:
		var spec: Array = roles[role]
		_add_role_track(clip, str(role), spec[0], float(spec[1]), false)
	_library.add_animation(label, clip)

func _add_role_track(clip: Animation, role: String, axis: Vector3, amplitude: float, looping: bool) -> void:
	for bone_index in range(_skeleton.get_bone_count()):
		if _bone_role(_skeleton.get_bone_name(bone_index)) != role:
			continue
		var bone_name := _skeleton.get_bone_name(bone_index)
		var rest := _skeleton.get_bone_rest(bone_index).basis.get_rotation_quaternion()
		var track := clip.add_track(Animation.TYPE_ROTATION_3D)
		clip.track_set_path(track, NodePath(str(_visual.get_path_to(_skeleton)) + ":" + bone_name))
		var offset := Quaternion(axis.normalized(), amplitude)
		if looping:
			var times := [0.0, clip.length * 0.25, clip.length * 0.5, clip.length * 0.75, clip.length]
			var angles := [0.0, amplitude, 0.0, -amplitude, 0.0]
			for index in range(times.size()):
				clip.track_insert_key(track, times[index], rest * Quaternion(axis.normalized(), angles[index]))
		else:
			clip.track_insert_key(track, 0.0, rest)
			clip.track_insert_key(track, clip.length * 0.22, rest * offset)
			clip.track_insert_key(track, clip.length * 0.72, rest * offset)
			clip.track_insert_key(track, clip.length, rest)

func get_rig_diagnostics() -> Dictionary:
	var role_counts := {
		"spine": 0, "chest": 0, "neck": 0,
		"left_arm": 0, "right_arm": 0,
		"left_forearm": 0, "right_forearm": 0,
		"left_leg": 0, "right_leg": 0
	}
	if _skeleton == null:
		return {"skeleton_found": false, "bone_count": 0, "mapped_roles": role_counts, "missing_roles": role_counts.keys()}
	for bone_index in range(_skeleton.get_bone_count()):
		var role := _bone_role(_skeleton.get_bone_name(bone_index))
		if role_counts.has(role):
			role_counts[role] += 1
	var missing: Array[String] = []
	for role in role_counts:
		if role_counts[role] == 0:
			missing.append(role)
	return {
		"skeleton_found": true,
		"bone_count": _skeleton.get_bone_count(),
		"mapped_roles": role_counts,
		"missing_roles": missing,
		"ready_for_full_body_activity": missing.is_empty()
	}

func _bone_role(bone_name: String) -> String:
	var name := bone_name.to_lower().replace("mixamorig:", "").replace("mixamorig", "")
	name = name.replace("_", "").replace(".", "").replace("-", "").replace(" ", "")
	var is_left := name.contains("left") or name.contains("bip01l") or name.begins_with("lupperarm") or name.begins_with("lforearm") or name.begins_with("lthigh") or name.begins_with("lshoulder") or name.ends_with("arml") or name.ends_with("forearml") or name.ends_with("thighl")
	var is_right := name.contains("right") or name.contains("bip01r") or name.begins_with("rupperarm") or name.begins_with("rforearm") or name.begins_with("rthigh") or name.begins_with("rshoulder") or name.ends_with("armr") or name.ends_with("forearmr") or name.ends_with("thighr")
	if name.contains("forearm") or name.contains("lowerarm"):
		if is_left:
			return "left_forearm"
		if is_right:
			return "right_forearm"
	if name.contains("upperarm") or name.contains("shoulder") or name.contains("clavicle"):
		if is_left:
			return "left_arm"
		if is_right:
			return "right_arm"
	if name.contains("thigh") or name.contains("upleg") or name.contains("upperleg"):
		if is_left:
			return "left_leg"
		if is_right:
			return "right_leg"
	if name.contains("spine"):
		if name.contains("2") or name.contains("3") or name.contains("chest"):
			return "chest"
		return "spine"
	if name.contains("neck") or name.contains("head"):
		return "neck"
	return ""

func _find_skeleton(node: Node) -> Skeleton3D:
	if node is Skeleton3D:
		return node as Skeleton3D
	for child in node.get_children():
		var found := _find_skeleton(child)
		if found != null:
			return found
	return null
