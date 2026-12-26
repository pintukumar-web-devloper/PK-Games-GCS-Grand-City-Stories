extends Node
## One shared vote interaction for every temporary city update tower.
## The record is saved locally on this device; it is not a global online poll.

var _active_terminal: Area3D
var _layer: CanvasLayer
var _panel: PanelContainer
var _status: Label
var _yes_button: Button
var _no_button: Button
var _has_voted := false
var _choice := ""

func _ready() -> void:
	_load_vote()
	_build_vote_ui()

func register_terminal(area: Area3D) -> void:
	if not area.body_entered.is_connected(_on_terminal_entered):
		area.body_entered.connect(_on_terminal_entered.bind(area))
	if not area.body_exited.is_connected(_on_terminal_exited):
		area.body_exited.connect(_on_terminal_exited.bind(area))

func _load_vote() -> void:
	var config := ConfigFile.new()
	if config.load("user://gcs_update_vote.cfg") == OK:
		_has_voted = bool(config.get_value("vote", "submitted", false))
		_choice = str(config.get_value("vote", "choice", ""))

func _build_vote_ui() -> void:
	_layer = CanvasLayer.new()
	_layer.name = "GCSUpdateVoteLayer"
	add_child(_layer)
	_panel = PanelContainer.new()
	_panel.name = "GCSUpdateVotePanel"
	_panel.anchor_left = 0.5
	_panel.anchor_top = 0.5
	_panel.anchor_right = 0.5
	_panel.anchor_bottom = 0.5
	_panel.offset_left = -230.0
	_panel.offset_top = -115.0
	_panel.offset_right = 230.0
	_panel.offset_bottom = 115.0
	_panel.visible = false
	_layer.add_child(_panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	_panel.add_child(column)
	var heading := Label.new()
	heading.text = "GCS UPDATE 2 — COMMUNITY VOTE"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(heading)
	_status = Label.new()
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_status)
	_yes_button = Button.new()
	_yes_button.text = "YES — Bring it in Update 2"
	_yes_button.pressed.connect(_submit_vote.bind("yes"))
	column.add_child(_yes_button)
	_no_button = Button.new()
	_no_button.text = "NO — Do not add it"
	_no_button.pressed.connect(_submit_vote.bind("no"))
	column.add_child(_no_button)
	var close_button := Button.new()
	close_button.text = "CLOSE"
	close_button.pressed.connect(func() -> void: _panel.visible = false)
	column.add_child(close_button)

func _on_terminal_entered(body: Node3D, area: Area3D) -> void:
	if not body.is_in_group("player"):
		return
	_active_terminal = area
	_panel.visible = true
	_refresh_vote_ui()

func _on_terminal_exited(body: Node3D, area: Area3D) -> void:
	if not body.is_in_group("player"):
		return
	if _active_terminal == area:
		_active_terminal = null
		_panel.visible = false

func _refresh_vote_ui() -> void:
	if _has_voted:
		_status.text = "Your vote is already saved on this device: " + _choice.to_upper()
		_yes_button.disabled = true
		_no_button.disabled = true
	else:
		_status.text = "Choose once. The same vote applies at every update tower on this device."
		_yes_button.disabled = false
		_no_button.disabled = false

func _submit_vote(choice: String) -> void:
	if _has_voted or _active_terminal == null:
		return
	_has_voted = true
	_choice = choice
	var config := ConfigFile.new()
	config.set_value("vote", "submitted", true)
	config.set_value("vote", "choice", choice)
	var error := config.save("user://gcs_update_vote.cfg")
	if error != OK:
		_has_voted = false
		_choice = ""
		_status.text = "Could not save vote on this device. Please try again."
		return
	_refresh_vote_ui()
	_status.text += "\nSaved locally. Community-wide percentages need an online voting service."
