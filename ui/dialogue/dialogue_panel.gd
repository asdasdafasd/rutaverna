class_name DialoguePanel
extends CanvasLayer
## Paged conversation panel for story characters.
##
## Shows one page at a time with a letter-by-letter typewriter reveal and
## optional recorded voice-over (see [DialogueVoice]); when a line is voiced
## and voice playback is enabled, the reveal is paced to the actual line
## length so text never runs ahead of what is being said — later words wait
## for their turn instead of dumping the whole sentence early. First
## interact/click press while a page is still typing snaps it to full text;
## a second press advances. Supports a two-way choice page (the Accord
## decision). Pauses the world while open and reports the finished
## conversation to the EventBus so quests advance. A single instance lives
## in the main scene and is reached through [member _instance].

const PANEL_COLOR: Color = Color(0.09, 0.065, 0.045, 0.97)
const NAME_COLOR: Color = Color(0.92, 0.78, 0.42)
const TEXT_COLOR: Color = Color(0.94, 0.9, 0.82)
const HINT_COLOR: Color = Color(0.62, 0.56, 0.48)

## Seconds allotted per word when a page has no recorded voice line, so the
## silent typewriter still paces itself word-by-word like a voiced one.
const FALLBACK_SECONDS_PER_WORD: float = 0.18

## Floor on a word's reveal window so a pathological one-word line (or a
## very short recording) never divides by a near-zero duration.
const MIN_WORD_SECONDS: float = 0.05

static var _instance: DialoguePanel = null

var is_open: bool = false

var _character: StoryCharacterNPC = null
var _stage_index: int = -1
var _pages: Array[String] = []
var _voice_streams: Array[AudioStream] = []
var _page_index: int = 0
var _choice: Dictionary = {}
var _in_choice: bool = false

## Typewriter reveal state for the page currently on screen.
var _reveal_active: bool = false
var _reveal_elapsed: float = 0.0
var _reveal_word_char_ends: Array[int] = []
var _reveal_word_time_ends: Array[float] = []

var _root: Control = null
var _name_label: Label = null
var _text_label: Label = null
var _hint_label: Label = null
var _choice_row: HBoxContainer = null
var _renew_button: Button = null
var _fade_button: Button = null


## Opens the panel for [param character] (called from the character).
static func instance_open(character: StoryCharacterNPC) -> void:
	if _instance != null:
		_instance.open_for(character)


func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	_instance = self
	_build_interface()
	_root.visible = false


func _exit_tree() -> void:
	if _instance == self:
		_instance = null


func _process(delta: float) -> void:
	if not _reveal_active:
		return
	_reveal_elapsed += delta
	var elapsed: float = _reveal_elapsed
	if AudioManager.is_voice_playing():
		# The audio engine's real playback clock is authoritative whenever a
		# line is actually speaking, so the text can never sprint ahead of
		# it even under frame hitches.
		elapsed = maxf(elapsed, AudioManager.voice_playback_position())
	_apply_reveal_progress(elapsed)


func _unhandled_input(event: InputEvent) -> void:
	if not is_open or _in_choice:
		return
	var advance: bool = event.is_action_pressed("interact")
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		advance = true
	if not advance:
		return
	if _reveal_active:
		_complete_reveal_instantly()
	else:
		_advance_page()
	get_viewport().set_input_as_handled()


## Builds the page list from the character's current stage and shows it.
func open_for(character: StoryCharacterNPC) -> void:
	if is_open or GameManager.state != GameManager.State.PLAYING:
		return
	# A dialogue (or other system) may pause the tree while state stays
	# PLAYING; never open a second conversation on top of that.
	if get_tree().paused:
		return
	var lookup: Dictionary = StoryDialogue.stage_lookup_for(character.character_id)
	var stage: Dictionary = lookup.get("stage", {})
	if stage.is_empty():
		return
	_character = character
	_stage_index = int(lookup.get("index", -1))
	_pages.clear()
	_voice_streams.clear()
	var pages_source: Array = stage.get("pages", [])
	for page_index: int in pages_source.size():
		_pages.append(str(pages_source[page_index]))
		_voice_streams.append(
			DialogueVoice.stream_for_page(character.character_id, _stage_index, page_index)
		)
	_choice = stage.get("choice", {})
	if _pages.is_empty() and _choice.is_empty():
		return
	is_open = true
	get_tree().paused = true
	TimeManager.clock_paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_root.visible = true
	_name_label.text = StringUtils.secret_translate(character.npc_name)
	_page_index = -1
	if _pages.is_empty():
		_show_choice()
	else:
		_advance_page()


func _advance_page() -> void:
	_page_index += 1
	if _page_index < _pages.size():
		var stream: AudioStream = _voice_streams[_page_index]
		_reveal_text(StringUtils.secret_translate(_pages[_page_index]), stream)
		var last_page: bool = _page_index == _pages.size() - 1
		if last_page and not _choice.is_empty():
			_hint_label.text = StringUtils.secret_translate("E / клик — дальше")
		elif last_page:
			_hint_label.text = StringUtils.secret_translate("E / клик — закончить разговор")
		else:
			_hint_label.text = StringUtils.secret_translate("E / клик — дальше")
		return
	if not _choice.is_empty():
		_show_choice()
	else:
		_close()


func _show_choice() -> void:
	_in_choice = true
	var prompt_stream: AudioStream = DialogueVoice.stream_for_choice_prompt(
		_character.character_id, _stage_index
	)
	_reveal_text(StringUtils.secret_translate(str(_choice.get("prompt", ""))), prompt_stream)
	_hint_label.text = StringUtils.secret_translate("Выберите.")
	_choice_row.visible = true
	_renew_button.text = StringUtils.secret_translate(str(_choice.get("renew_label", "Согласиться")))
	_fade_button.text = StringUtils.secret_translate(str(_choice.get("fade_label", "Отказать")))
	_renew_button.grab_focus()


func _on_choice(renewed: bool) -> void:
	_in_choice = false
	_choice_row.visible = false
	StoryManager.make_accord_choice(renewed)
	var branch: String = "renew" if renewed else "fade"
	var pages_key: String = "renew_pages" if renewed else "fade_pages"
	_pages.clear()
	_voice_streams.clear()
	var pages_source: Array = _choice.get(pages_key, [])
	for page_index: int in pages_source.size():
		_pages.append(str(pages_source[page_index]))
		_voice_streams.append(
			DialogueVoice.stream_for_choice_branch(
				_character.character_id, _stage_index, branch, page_index
			)
		)
	_choice = {}
	_page_index = -1
	if _pages.is_empty():
		_close()
	else:
		_advance_page()


func _close() -> void:
	is_open = false
	_root.visible = false
	get_tree().paused = false
	TimeManager.clock_paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	AudioManager.stop_voice_line()
	_reveal_active = false
	var talked_to: StringName = _character.character_id
	_character = null
	EventBus.story_character_talked.emit(talked_to)


# --- Typewriter reveal -------------------------------------------------------------


## Starts speaking [param stream] (if any and voice is enabled) and reveals
## [param text] letter by letter, paced word-by-word against the line's
## actual duration (or a synthetic reading pace when unvoiced).
func _reveal_text(text: String, stream: AudioStream) -> void:
	_text_label.text = text
	if text.is_empty():
		_text_label.visible_characters = -1
		_reveal_active = false
		AudioManager.stop_voice_line()
		return
	var duration: float = AudioManager.play_voice_line(stream)
	_build_reveal_timeline(text, duration)


func _build_reveal_timeline(text: String, audio_duration: float) -> void:
	_reveal_word_char_ends.clear()
	_reveal_word_time_ends.clear()
	# Scan for actual word-end character offsets rather than assuming a
	# single space between words, so the reveal stays exact even if a page
	# ever contains double spaces, tabs, or other whitespace runs.
	var in_word: bool = false
	for index: int in text.length():
		var code: int = text.unicode_at(index)
		var is_space: bool = code == 32 or code == 9
		if not is_space:
			in_word = true
		elif in_word:
			_reveal_word_char_ends.append(index)
			in_word = false
	if in_word:
		_reveal_word_char_ends.append(text.length())
	if _reveal_word_char_ends.is_empty():
		_text_label.visible_characters = -1
		_reveal_active = false
		return
	var total_words: int = _reveal_word_char_ends.size()
	var duration: float = (
		audio_duration if audio_duration > 0.0
		else float(total_words) * FALLBACK_SECONDS_PER_WORD
	)
	duration = maxf(duration, float(total_words) * MIN_WORD_SECONDS)
	for word_index: int in total_words:
		_reveal_word_time_ends.append(duration * float(word_index + 1) / float(total_words))
	_reveal_elapsed = 0.0
	_reveal_active = true
	_text_label.visible_characters = 0
	_apply_reveal_progress(0.0)


## Maps [param elapsed] seconds into a character count and applies it,
## interpolating smoothly within the current word's time slot so letters
## still trickle in rather than jumping a whole word at once.
func _apply_reveal_progress(elapsed: float) -> void:
	if _reveal_word_time_ends.is_empty():
		return
	var word_index: int = 0
	while (
		word_index < _reveal_word_time_ends.size()
		and _reveal_word_time_ends[word_index] <= elapsed
	):
		word_index += 1
	var revealed_chars: float
	if word_index >= _reveal_word_time_ends.size():
		revealed_chars = float(_reveal_word_char_ends[-1])
		_reveal_active = false
	else:
		var slot_start_time: float = (
			_reveal_word_time_ends[word_index - 1] if word_index > 0 else 0.0
		)
		var slot_end_time: float = _reveal_word_time_ends[word_index]
		var slot_start_chars: float = (
			float(_reveal_word_char_ends[word_index - 1]) if word_index > 0 else 0.0
		)
		var slot_end_chars: float = float(_reveal_word_char_ends[word_index])
		var slot_fraction: float = clampf(
			(elapsed - slot_start_time) / maxf(slot_end_time - slot_start_time, 0.0001),
			0.0,
			1.0
		)
		revealed_chars = lerpf(slot_start_chars, slot_end_chars, slot_fraction)
	_text_label.visible_characters = int(revealed_chars)


## Snaps the current page to fully visible (first interact press).
func _complete_reveal_instantly() -> void:
	if not _reveal_active:
		return
	_reveal_active = false
	_text_label.visible_characters = -1


# --- Construction -------------------------------------------------------------


func _build_interface() -> void:
	_root = Control.new()
	_root.name = "Root"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)

	var dim: ColorRect = ColorRect.new()
	dim.name = "Dim"
	dim.color = Color(0.0, 0.0, 0.0, 0.45)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dim)

	var panel: PanelContainer = PanelContainer.new()
	panel.name = "Panel"
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = PANEL_COLOR
	style.corner_radius_top_left = 10
	style.corner_radius_top_right = 10
	style.corner_radius_bottom_left = 10
	style.corner_radius_bottom_right = 10
	style.content_margin_left = 26.0
	style.content_margin_right = 26.0
	style.content_margin_top = 18.0
	style.content_margin_bottom = 16.0
	panel.add_theme_stylebox_override("panel", style)
	panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	panel.custom_minimum_size = Vector2(760, 220)
	panel.position = Vector2(-380, -270)
	_root.add_child(panel)

	var column: VBoxContainer = VBoxContainer.new()
	column.name = "Column"
	column.add_theme_constant_override("separation", 8)
	panel.add_child(column)

	_name_label = Label.new()
	_name_label.name = "NameLabel"
	_name_label.add_theme_color_override("font_color", NAME_COLOR)
	_name_label.add_theme_font_size_override("font_size", 20)
	column.add_child(_name_label)

	_text_label = Label.new()
	_text_label.name = "TextLabel"
	_text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text_label.add_theme_color_override("font_color", TEXT_COLOR)
	_text_label.add_theme_font_size_override("font_size", 17)
	_text_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_text_label.custom_minimum_size = Vector2(0, 100)
	column.add_child(_text_label)

	_choice_row = HBoxContainer.new()
	_choice_row.name = "ChoiceRow"
	_choice_row.add_theme_constant_override("separation", 16)
	_choice_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_choice_row.visible = false
	_renew_button = Button.new()
	_renew_button.name = "RenewButton"
	_renew_button.custom_minimum_size = Vector2(220, 40)
	_renew_button.pressed.connect(_on_choice.bind(true))
	_choice_row.add_child(_renew_button)
	_fade_button = Button.new()
	_fade_button.name = "FadeButton"
	_fade_button.custom_minimum_size = Vector2(220, 40)
	_fade_button.pressed.connect(_on_choice.bind(false))
	_choice_row.add_child(_fade_button)
	column.add_child(_choice_row)

	_hint_label = Label.new()
	_hint_label.name = "HintLabel"
	_hint_label.add_theme_color_override("font_color", HINT_COLOR)
	_hint_label.add_theme_font_size_override("font_size", 13)
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	column.add_child(_hint_label)
