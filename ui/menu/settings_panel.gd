class_name SettingsPanel
extends PanelContainer
## Reusable settings form (mouse, camera, audio) built in code.
##
## Binds directly to [code]SettingsManager[/code], which persists values on
## change, so the panel works identically from the main menu and the pause
## menu. Emits [signal closed] when the player is done.
## Upgraded with the secret "Secret Languages" menu (3x Shift in settings).

## Emitted when the back button is pressed.
signal closed

const PANEL_COLOR: Color = Color(0.09, 0.065, 0.045, 0.97)
const HEADER_COLOR: Color = Color(0.96, 0.9, 0.78)
const ACCENT_COLOR: Color = Color(0.92, 0.78, 0.42)
const MUTED_COLOR: Color = Color(0.72, 0.66, 0.58)

var _column: VBoxContainer = null
var _shift_press_count: int = 0
var _showing_secret_menu: bool = false


func _ready() -> void:
	custom_minimum_size = Vector2(520, 0)
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = PANEL_COLOR
	style.corner_radius_top_left = 10
	style.corner_radius_top_right = 10
	style.corner_radius_bottom_left = 10
	style.corner_radius_bottom_right = 10
	style.content_margin_left = 24.0
	style.content_margin_right = 24.0
	style.content_margin_top = 18.0
	style.content_margin_bottom = 18.0
	add_theme_stylebox_override("panel", style)

	_column = VBoxContainer.new()
	_column.name = "Column"
	_column.add_theme_constant_override("separation", 8)
	add_child(_column)

	_build_controls()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed:
		var key_event: InputEventKey = event as InputEventKey
		if key_event.keycode == KEY_SHIFT:
			_shift_press_count += 1
			if _shift_press_count >= 3:
				_shift_press_count = 0
				_toggle_secret_language()


func _toggle_secret_language() -> void:
	_showing_secret_menu = true

	# Play high-impact dramatic tension cue
	AudioManager.play_cue(&"tension_sting", -2.0)

	# Rebuild controls dynamically to show the secret language menu
	_build_controls()


func _build_controls() -> void:
	# Clear old children
	for child in _column.get_children():
		child.queue_free()

	if _showing_secret_menu:
		_build_secret_menu()
		return

	_add_title(StringUtils.secret_translate("Настройки"))
	_add_section(StringUtils.secret_translate("Мышь и камера"))
	_add_slider(
		StringUtils.secret_translate("Чувствительность"),
		SettingsManager.MIN_MOUSE_SENSITIVITY,
		SettingsManager.MAX_MOUSE_SENSITIVITY,
		0.005,
		SettingsManager.mouse_sensitivity,
		func(value: float) -> void: SettingsManager.mouse_sensitivity = value
	)
	_add_slider(
		StringUtils.secret_translate("Поле зрения"),
		SettingsManager.MIN_FIELD_OF_VIEW,
		SettingsManager.MAX_FIELD_OF_VIEW,
		1.0,
		SettingsManager.field_of_view,
		func(value: float) -> void: SettingsManager.field_of_view = value
	)
	_add_toggle(
		StringUtils.secret_translate("Инверсия оси Y"),
		SettingsManager.invert_y,
		func(pressed: bool) -> void: SettingsManager.invert_y = pressed
	)
	_add_toggle(
		StringUtils.secret_translate("Покачивание камеры"),
		SettingsManager.view_bob_enabled,
		func(pressed: bool) -> void: SettingsManager.view_bob_enabled = pressed
	)
	_add_section(StringUtils.secret_translate("Звук"))
	_add_slider(
		StringUtils.secret_translate("Общая громкость"),
		0.0,
		1.0,
		0.05,
		SettingsManager.master_volume,
		func(value: float) -> void: SettingsManager.master_volume = value
	)
	_add_slider(
		StringUtils.secret_translate("Музыка"),
		0.0,
		1.0,
		0.05,
		SettingsManager.music_volume,
		func(value: float) -> void: SettingsManager.music_volume = value
	)
	_add_slider(
		StringUtils.secret_translate("Атмосфера"),
		0.0,
		1.0,
		0.05,
		SettingsManager.ambient_volume,
		func(value: float) -> void: SettingsManager.ambient_volume = value
	)
	_add_slider(
		StringUtils.secret_translate("Эффекты"),
		0.0,
		1.0,
		0.05,
		SettingsManager.sfx_volume,
		func(value: float) -> void: SettingsManager.sfx_volume = value
	)
	_add_slider(
		StringUtils.secret_translate("Озвучка диалогов"),
		0.0,
		1.0,
		0.05,
		SettingsManager.voice_volume,
		func(value: float) -> void: SettingsManager.voice_volume = value
	)
	_add_toggle(
		StringUtils.secret_translate("Голос в диалогах"),
		SettingsManager.voice_enabled,
		func(pressed: bool) -> void: SettingsManager.voice_enabled = pressed
	)

	var back: Button = Button.new()
	back.name = "BackButton"
	back.text = StringUtils.secret_translate("Назад")
	back.custom_minimum_size = Vector2(0, 42)
	back.pressed.connect(_on_back_pressed)

	# Premium visual/audio hover effects (Requirement 5)
	back.pivot_offset = Vector2(236, 21)
	back.mouse_entered.connect(
		func() -> void:
			AudioManager.play_cue(&"ui_hover", -10.0)
			var tween: Tween = back.create_tween()
			tween.tween_property(back, "scale", Vector2(1.05, 1.05), 0.1)
	)
	back.mouse_exited.connect(
		func() -> void:
			var tween: Tween = back.create_tween()
			tween.tween_property(back, "scale", Vector2(1.0, 1.0), 0.12)
	)

	_column.add_child(back)


func _build_secret_menu() -> void:
	_add_title(StringUtils.secret_translate("Шифровальный отсек"))
	_add_section(StringUtils.secret_translate("Выберите секретный язык:"))

	_add_language_button("Оригинальный язык (изначальный)", SettingsManager.SecretLanguage.ORIGINAL)
	_add_language_button("Русский 18+ (аморальный)", SettingsManager.SecretLanguage.RU_18)
	_add_language_button("Муринский (мелстройность)", SettingsManager.SecretLanguage.MURINSKY)
	_add_language_button("Еврейский (масонский)", SettingsManager.SecretLanguage.JEWISH)
	_add_language_button("Ровный (пацанский)", SettingsManager.SecretLanguage.ROVNY)

	var back: Button = Button.new()
	back.name = "BackToSettingsButton"
	back.text = StringUtils.secret_translate("Назад в настройки")
	back.custom_minimum_size = Vector2(0, 42)
	back.pressed.connect(
		func() -> void:
			_showing_secret_menu = false
			_build_controls()
	)

	# Premium hover effects for Back
	back.pivot_offset = Vector2(236, 21)
	back.mouse_entered.connect(
		func() -> void:
			AudioManager.play_cue(&"ui_hover", -10.0)
			var tween: Tween = back.create_tween()
			tween.tween_property(back, "scale", Vector2(1.05, 1.05), 0.1)
	)
	back.mouse_exited.connect(
		func() -> void:
			var tween: Tween = back.create_tween()
			tween.tween_property(back, "scale", Vector2(1.0, 1.0), 0.12)
	)
	_column.add_child(back)


func _add_language_button(label_text: String, lang_id: int) -> void:
	var button: Button = Button.new()
	button.text = label_text
	button.custom_minimum_size = Vector2(0, 40)
	button.add_theme_font_size_override("font_size", 16)

	# Highlight active language
	if SettingsManager.secret_language == lang_id:
		button.add_theme_color_override("font_color", ACCENT_COLOR)
		button.text = "★ " + label_text

	button.pressed.connect(
		func() -> void:
			AudioManager.play_cue(&"ui_click", -8.0)
			SettingsManager.secret_language = lang_id

			# Post funny notification depending on chosen language
			var notification_text: String = ""
			match lang_id:
				SettingsManager.SecretLanguage.ORIGINAL:
					notification_text = "Язык изменен на Оригинальный."
				SettingsManager.SecretLanguage.RU_18:
					notification_text = "Секретный режим активирован: Русский 18+! Готовься к пи***цу."
				SettingsManager.SecretLanguage.MURINSKY:
					notification_text = "начинаем наше лудо-приключение ч: кочность зашкаливает!"
				SettingsManager.SecretLanguage.JEWISH:
					notification_text = "Ой вей! Масонский гешефт одобрен Синедрионом."
				SettingsManager.SecretLanguage.ROVNY:
					notification_text = "Внатуре, коч братан, теперь базарим по-ровному, без х**ни."

			EventBus.post_notification(notification_text)

			# Rebuild menu to show current selection
			_build_controls()
	)

	# Premium visual/audio hover effects
	button.pivot_offset = Vector2(236, 20)
	button.mouse_entered.connect(
		func() -> void:
			AudioManager.play_cue(&"ui_hover", -10.0)
			var tween: Tween = button.create_tween()
			tween.tween_property(button, "scale", Vector2(1.05, 1.05), 0.1)
	)
	button.mouse_exited.connect(
		func() -> void:
			var tween: Tween = button.create_tween()
			tween.tween_property(button, "scale", Vector2(1.0, 1.0), 0.12)
	)

	_column.add_child(button)


func _on_back_pressed() -> void:
	AudioManager.play_cue(&"ui_click", -8.0)
	closed.emit()


func _add_title(text: String) -> void:
	var label: Label = Label.new()
	label.text = text
	label.add_theme_color_override("font_color", HEADER_COLOR)
	label.add_theme_font_size_override("font_size", 24)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_column.add_child(label)


func _add_section(text: String) -> void:
	var label: Label = Label.new()
	label.text = text
	label.add_theme_color_override("font_color", ACCENT_COLOR)
	label.add_theme_font_size_override("font_size", 16)
	_column.add_child(label)


func _add_slider(
	label_text: String,
	min_value: float,
	max_value: float,
	step: float,
	initial: float,
	on_change: Callable
) -> void:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var label: Label = Label.new()
	label.text = label_text
	label.custom_minimum_size = Vector2(170, 0)
	label.add_theme_color_override("font_color", MUTED_COLOR)
	row.add_child(label)
	var slider: HSlider = HSlider.new()
	slider.min_value = min_value
	slider.max_value = max_value
	slider.step = step
	slider.value = initial
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.custom_minimum_size = Vector2(0, 24)
	slider.value_changed.connect(on_change)
	row.add_child(slider)
	_column.add_child(row)


func _add_toggle(label_text: String, initial: bool, on_change: Callable) -> void:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var label: Label = Label.new()
	label.text = label_text
	label.custom_minimum_size = Vector2(170, 0)
	label.add_theme_color_override("font_color", MUTED_COLOR)
	row.add_child(label)
	var check: CheckButton = CheckButton.new()
	check.button_pressed = initial
	check.toggled.connect(func(pressed: bool) -> void:
		AudioManager.play_cue(&"ui_toggle", -8.0)
		on_change.call(pressed)
	)
	row.add_child(check)
	_column.add_child(row)
