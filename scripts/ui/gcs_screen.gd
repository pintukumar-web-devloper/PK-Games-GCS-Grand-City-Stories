extends Control
## Shared responsive UI controller for the GCS opening flow.
## All screens are native Godot Controls and stay inside the 16:9 project viewport.

@export var screen_kind: String = "boot"

const BG_SUNRISE := "res://assets/ui/backgrounds/angel_valley_sunrise.svg"
const BG_CITY := "res://assets/ui/backgrounds/angel_valley_city_menu.svg"
const BG_DRIVE := "res://assets/ui/backgrounds/city_drive_loading.svg"
const PK_LOGO := "res://assets/ui/branding/pk_games_logo.svg"

var status_label: Label
var progress_bar: ProgressBar

func _ready() -> void:
	_build_screen()

func _add_background(path: String) -> void:
	var bg := TextureRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.texture = load(path)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

func _add_shade(alpha: float = 0.34) -> void:
	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.015, 0.025, 0.05, alpha)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)

func _label(text_value: String, font_size: int, centered: bool = true) -> Label:
	var label := Label.new()
	label.text = text_value
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color(1.0, 0.93, 0.82))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if centered else HORIZONTAL_ALIGNMENT_LEFT
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label

func _panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.025, 0.045, 0.075, 0.78)
	style.border_color = Color(0.78, 0.57, 0.30, 0.82)
	style.set_border_width_all(1)
	style.set_corner_radius_all(14)
	style.content_margin_left = 22
	style.content_margin_right = 22
	style.content_margin_top = 12
	style.content_margin_bottom = 12
	style.shadow_color = Color(0, 0, 0, 0.32)
	style.shadow_size = 12
	style.shadow_offset = Vector2(0, 5)
	return style

func _button_style(fill: Color, edge: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(2)
	style.set_corner_radius_all(12)
	style.content_margin_left = 24
	style.content_margin_right = 24
	style.content_margin_top = 14
	style.content_margin_bottom = 14
	style.shadow_color = Color(0, 0, 0, 0.42)
	style.shadow_size = 14
	style.shadow_offset = Vector2(0, 5)
	return style

func _button(text_value: String, callback: Callable, width: float = 360.0) -> Button:
	var button := Button.new()
	button.text = text_value
	button.custom_minimum_size = Vector2(width, 72)
	button.add_theme_font_size_override("font_size", 23)
	button.add_theme_color_override("font_color", Color(1.0, 0.96, 0.86))
	button.add_theme_color_override("font_hover_color", Color(1.0, 0.78, 0.40))
	button.add_theme_color_override("font_pressed_color", Color(1.0, 0.88, 0.64))
	button.add_theme_stylebox_override("normal", _button_style(Color(0.025, 0.045, 0.075, 0.82), Color(0.70, 0.48, 0.23, 0.88)))
	button.add_theme_stylebox_override("hover", _button_style(Color(0.12, 0.085, 0.045, 0.94), Color(1.0, 0.76, 0.36, 1.0)))
	button.add_theme_stylebox_override("pressed", _button_style(Color(0.20, 0.13, 0.06, 0.98), Color(1.0, 0.84, 0.52, 1.0)))
	button.add_theme_stylebox_override("focus", _button_style(Color(0.025, 0.045, 0.075, 0.82), Color(1.0, 0.82, 0.48, 1.0)))
	button.pressed.connect(callback)
	return button

func _center_stack() -> VBoxContainer:
	var stack := VBoxContainer.new()
	stack.set_anchors_preset(Control.PRESET_CENTER)
	stack.position = Vector2(-240, -230)
	stack.size = Vector2(480, 460)
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.add_theme_constant_override("separation", 18)
	add_child(stack)
	return stack

func _build_screen() -> void:
	match screen_kind:
		"boot": _build_boot()
		"intro_loading": _build_intro_loading()
		"menu": _build_menu()
		"missions": _build_missions()
		"settings": _build_settings()
		"city_loading": _build_city_loading()
		"world": _build_world()
		_: _build_boot()

func _build_boot() -> void:
	_add_background(BG_SUNRISE)
	_add_shade(0.42)
	var stack := _center_stack()
	var logo := TextureRect.new()
	logo.texture = load(PK_LOGO)
	logo.custom_minimum_size = Vector2(520, 245)
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	stack.add_child(logo)
	stack.add_child(_label("GRAND CITY STORIES", 34))
	stack.add_child(_label("CREATED BY PINTU KUMAR", 19))
	stack.add_child(_label("THE CITY NEVER SLEEPS", 17))
	await get_tree().create_timer(2.8).timeout
	SceneFlow.show_intro_loading()

func _build_intro_loading() -> void:
	_add_background(BG_SUNRISE)
	_add_shade(0.25)
	var stack := _center_stack()
	stack.add_child(_label("ANGEL VALLEY", 54))
	stack.add_child(_label("A NEW DAY • A NEW STORY", 22))
	stack.add_child(_label("INITIALIZING GRAND CITY STORIES", 18))
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(420, 18)
	bar.max_value = 100
	stack.add_child(bar)
	for i in range(1, 101):
		bar.value = i
		await get_tree().create_timer(0.025).timeout
	SceneFlow.go_to_menu()

func _build_menu() -> void:
	_add_background(BG_CITY)
	_add_shade(0.43)

	var title := _label("GRAND CITY STORIES", 52)
	title.set_anchors_preset(Control.PRESET_TOP_WIDE)
	title.offset_top = 38
	title.offset_bottom = 112
	add_child(title)

	var subtitle := _label("ANGEL VALLEY  •  THE CITY NEVER SLEEPS", 19)
	subtitle.set_anchors_preset(Control.PRESET_TOP_WIDE)
	subtitle.offset_top = 108
	subtitle.offset_bottom = 151
	add_child(subtitle)

	var menu_panel := PanelContainer.new()
	menu_panel.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	menu_panel.position = Vector2(76, -250)
	menu_panel.size = Vector2(510, 520)
	menu_panel.add_theme_stylebox_override("panel", _panel_style())
	menu_panel.modulate.a = 0.0
	add_child(menu_panel)

	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 16)
	menu_panel.add_child(stack)
	stack.add_child(_label("WELCOME TO ANGEL VALLEY", 25))
	stack.add_child(_label("YOUR CITY. YOUR STORY.", 16))
	var divider := HSeparator.new()
	stack.add_child(divider)
	stack.add_child(_button("PLAY", func(): SceneFlow.show_city_loading(), 420))
	stack.add_child(_button("MISSIONS", func(): SceneFlow.go_to_missions(), 420))
	stack.add_child(_button("SETTINGS", func(): SceneFlow.go_to_settings(), 420))
	stack.add_child(_label("PK GAMES  •  CREATED BY PINTU KUMAR", 14))

	var feature := PanelContainer.new()
	feature.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	feature.position = Vector2(-590, -105)
	feature.size = Vector2(490, 210)
	feature.add_theme_stylebox_override("panel", _panel_style())
	add_child(feature)
	var feature_stack := VBoxContainer.new()
	feature_stack.add_theme_constant_override("separation", 10)
	feature.add_child(feature_stack)
	feature_stack.add_child(_label("THE CITY NEVER SLEEPS", 25))
	feature_stack.add_child(_label("Explore the skyline, open roads and the wide blue bay.", 17))
	feature_stack.add_child(_label("A GRAND CITY STORIES EXPERIENCE", 14))

	var footer := _label("PK STUDIO  •  ANGEL VALLEY", 14)
	footer.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	footer.offset_top = -48
	footer.offset_bottom = -14
	add_child(footer)

	var entrance := create_tween()
	entrance.set_parallel(true)
	entrance.tween_property(menu_panel, "modulate:a", 1.0, 0.7)
	entrance.tween_property(feature, "modulate:a", 1.0, 0.9).from(0.0)

func _build_missions() -> void:
	_add_background(BG_CITY)
	_add_shade(0.72)
	var stack := _center_stack()
	stack.position = Vector2(-430, -285)
	stack.size = Vector2(860, 570)
	stack.add_child(_label("ANGEL VALLEY — MISSIONS", 42))
	stack.add_child(_label("STORY CHAPTER PREVIEW", 18))
	var missions := [
		["01  FIRST LIGHT", "Explore your new home in Angel Valley."],
		["02  CITY CONNECTIONS", "Meet the people who shape the city."],
		["03  THE LONG ROAD", "Discover the districts beyond downtown."],
		["04  NIGHT SHIFT", "See Angel Valley after sunset."]
	]
	for mission in missions:
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(760, 78)
		card.add_theme_stylebox_override("panel", _panel_style())
		var row := VBoxContainer.new()
		row.add_child(_label(mission[0], 21))
		row.add_child(_label(mission[1], 15))
		card.add_child(row)
		stack.add_child(card)
	stack.add_child(_label("Mission gameplay will be connected in a later milestone.", 15))
	stack.add_child(_button("BACK TO MENU", func(): SceneFlow.go_to_menu(), 320))

func _build_settings() -> void:
	_add_background(BG_CITY)
	_add_shade(0.76)
	var stack := _center_stack()
	stack.position = Vector2(-440, -460)
	stack.size = Vector2(880, 920)
	stack.add_theme_constant_override("separation", 8)
	stack.add_child(_label("SETTINGS", 46))
	stack.add_child(_label("CONTROL LAYOUT", 20))
	var joystick_label := _label("Movement control", 18, false)
	stack.add_child(joystick_label)
	var joystick := OptionButton.new()
	joystick.custom_minimum_size = Vector2(520, 54)
	joystick.add_item("Virtual Joystick")
	joystick.add_item("Floating Joystick")
	joystick.add_item("Fixed Joystick")
	joystick.select(GameState.joystick_style)
	joystick.item_selected.connect(func(index: int): GameState.set_joystick_style(index))
	stack.add_child(joystick)
	var steering_label := _label("Vehicle steering", 18, false)
	stack.add_child(steering_label)
	var steering := OptionButton.new()
	steering.custom_minimum_size = Vector2(520, 54)
	steering.add_item("Steering Wheel")
	steering.add_item("Arrow Buttons")
	steering.add_item("Tilt Steering")
	steering.select(GameState.steering_style)
	steering.item_selected.connect(func(index: int): GameState.set_steering_style(index))
	stack.add_child(steering)
	var graphics_label := _label("Graphics preset", 18, false)
	stack.add_child(graphics_label)
	var graphics := OptionButton.new()
	graphics.custom_minimum_size = Vector2(520, 54)
	graphics.add_item("Performance")
	graphics.add_item("Balanced")
	graphics.add_item("High Quality")
	graphics.select(GameState.graphics_preset)
	graphics.item_selected.connect(func(index: int): GameState.set_graphics_preset(index))
	stack.add_child(graphics)
	var proposal := PanelContainer.new()
	proposal.custom_minimum_size = Vector2(820, 250)
	proposal.add_theme_stylebox_override("panel", _panel_style())
	var proposal_text := _label(
		"UPDATE 2 COMMUNITY PROPOSAL — OFFLINE NPC VOICE\n\n" +
		"इस फीचर से खिलाड़ी पास के NPC से माइक में हिंदी/Hinglish बोलकर बातचीत कर सकेगा। NPC स्थानीय AI से जवाब बनाएगा और उपलब्ध offline Hindi voice में बोलेगा। पहली बार लगभग 650 MB मॉडल डाउनलोड होंगे; उसके बाद AI जवाब offline बनेंगे।\n\n" +
		"विकल्प 1: हाँ — इस फीचर को अगले अपडेट में लाएँ।\n" +
		"विकल्प 2: नहीं — इस फीचर को अगले अपडेट में न लाएँ।\n\n" +
		"अभी यह केवल प्रस्ताव है। वोटिंग अगले अपडेट में खुलेगी; तभी सभी खिलाड़ियों को कुल वोट और हाँ/नहीं के प्रतिशत दिखेंगे। अभी कोई वोट दर्ज नहीं हो रहा है।",
		16
	)
	proposal_text.custom_minimum_size = Vector2(800, 230)
	proposal.add_child(proposal_text)
	stack.add_child(proposal)
	var yes_option := _button("YES — INCLUDE IN UPDATE 2", func(): pass, 390)
	yes_option.disabled = true
	stack.add_child(yes_option)
	var no_option := _button("NO — DO NOT INCLUDE", func(): pass, 390)
	no_option.disabled = true
	stack.add_child(no_option)
	stack.add_child(_label("Voting opens in Update 2. These options are not accepting votes yet.", 14))
	stack.add_child(_button("BACK TO MENU", func(): SceneFlow.go_to_menu(), 320))

func _build_city_loading() -> void:
	_add_background(BG_DRIVE)
	_add_shade(0.48)

	var loading_panel := PanelContainer.new()
	loading_panel.set_anchors_preset(Control.PRESET_CENTER)
	loading_panel.position = Vector2(-350, -205)
	loading_panel.size = Vector2(700, 410)
	loading_panel.add_theme_stylebox_override("panel", _panel_style())
	loading_panel.modulate.a = 0.0
	add_child(loading_panel)

	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 18)
	loading_panel.add_child(stack)
	stack.add_child(_label("ANGEL VALLEY", 44))
	stack.add_child(_label("ENTERING GRAND CITY STORIES", 20))
	var divider := HSeparator.new()
	stack.add_child(divider)

	status_label = _label("Preparing the city...", 17)
	stack.add_child(status_label)

	progress_bar = ProgressBar.new()
	progress_bar.custom_minimum_size = Vector2(620, 24)
	progress_bar.max_value = 100
	progress_bar.show_percentage = false
	stack.add_child(progress_bar)

	var percent_label := _label("0%", 16)
	stack.add_child(percent_label)
	stack.add_child(_label("LOADING WORLD • PLEASE WAIT", 13))

	var entrance := create_tween()
	entrance.tween_property(loading_panel, "modulate:a", 1.0, 0.55)

	var loading_stages := [
		"Preparing Angel Valley...",
		"Setting the skyline and ocean...",
		"Preparing vehicles and traffic...",
		"Getting the world ready..."
	]
	for i in range(1, 101):
		progress_bar.value = i
		percent_label.text = "%d%%" % i
		if i < 26:
			status_label.text = loading_stages[0]
		elif i < 51:
			status_label.text = loading_stages[1]
		elif i < 76:
			status_label.text = loading_stages[2]
		else:
			status_label.text = loading_stages[3]
		await get_tree().create_timer(0.025).timeout
	SceneFlow.enter_world()

func _build_world() -> void:
	_add_background(BG_CITY)
	_add_shade(0.55)
	var stack := _center_stack()
	stack.add_child(_label("WELCOME TO ANGEL VALLEY", 42))
	stack.add_child(_label("WORLD FOUNDATION — CITY ASSETS WILL BE ADDED NEXT", 18))
	stack.add_child(_label("This is a presentation placeholder, not the finished 3D city.", 16))
	stack.add_child(_button("RETURN TO MAIN MENU", func(): SceneFlow.go_to_menu(), 390))
