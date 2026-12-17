extends Control

@onready var overlay: ColorRect = $Overlay
@onready var overlay_title: Label = $Overlay/Panel/Content/OverlayTitle
@onready var overlay_body: Label = $Overlay/Panel/Content/OverlayBody
@onready var quality_option: OptionButton = $Overlay/Panel/Content/QualityOption

func _ready() -> void:
	overlay.visible = false
	quality_option.clear()
	quality_option.add_item("Performance")
	quality_option.add_item("Balanced")
	quality_option.add_item("Quality")
	quality_option.select(1)

func _on_play_pressed() -> void:
	SceneFlow.start_new_game()

func _on_missions_pressed() -> void:
	_show_overlay(
		"MISSIONS",
		"ANGEL VALLEY\n\nStory missions are being built.\nMission selection will appear here when the first playable mission is ready."
	)
	quality_option.visible = false

func _on_settings_pressed() -> void:
	_show_overlay(
		"SETTINGS",
		"GRAPHICS PRESET\nChoose a preset below. Performance is intended for smoother play on mobile; Quality uses more device resources."
	)
	quality_option.visible = true

func _show_overlay(title_text: String, body_text: String) -> void:
	overlay_title.text = title_text
	overlay_body.text = body_text
	overlay.visible = true

func _on_close_overlay_pressed() -> void:
	overlay.visible = false

func _on_quality_option_item_selected(index: int) -> void:
	GameState.set_graphics_preset(index)
