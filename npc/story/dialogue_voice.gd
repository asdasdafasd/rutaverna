class_name DialogueVoice
extends RefCounted
## Resolves recorded voice-over clips for staged story dialogue lines.
##
## Recordings are optional per line: any page without a matching file simply
## falls back to the silent typewriter reveal in [DialoguePanel]. File keys
## mirror the JSON structure in [code]data/dialogue/story_dialogue.json[/code]
## so adding a new recording never requires touching code, only dropping a
## file named [code]<character>_s<stage_index>_p<page_index>.mp3[/code] (or
## [code]_choice_prompt[/code] / [code]_renew_p<n>[/code] / [code]_fade_p<n>[/code]
## for the Accord choice branch) into [code]res://assets/audio/voice/[/code].

const VOICE_DIRECTORY: String = "res://assets/audio/voice/"
const VOICE_EXTENSION: String = ".mp3"

static var _cache: Dictionary[String, AudioStream] = {}
static var _missing: Dictionary[String, bool] = {}


## Voice clip for a numbered page within a character's main stage flow.
static func stream_for_page(
	character_id: StringName, stage_index: int, page_index: int
) -> AudioStream:
	if stage_index < 0:
		return null
	return _load_if_exists("%s_s%d_p%d" % [character_id, stage_index, page_index])


## Voice clip for the Accord-style choice prompt line itself.
static func stream_for_choice_prompt(
	character_id: StringName, stage_index: int
) -> AudioStream:
	if stage_index < 0:
		return null
	return _load_if_exists("%s_s%d_choice_prompt" % [character_id, stage_index])


## Voice clip for a page inside the "renew" or "fade" choice branch.
static func stream_for_choice_branch(
	character_id: StringName, stage_index: int, branch: String, page_index: int
) -> AudioStream:
	if stage_index < 0:
		return null
	return _load_if_exists(
		"%s_s%d_%s_p%d" % [character_id, stage_index, branch, page_index]
	)


static func _load_if_exists(key: String) -> AudioStream:
	if _cache.has(key):
		return _cache[key]
	if _missing.has(key):
		return null
	var path: String = VOICE_DIRECTORY + key + VOICE_EXTENSION
	if not ResourceLoader.exists(path):
		_missing[key] = true
		return null
	var stream: AudioStream = load(path)
	if stream == null:
		_missing[key] = true
		return null
	_cache[key] = stream
	return stream
