class_name Updater
extends Node
## Looks for a newer Blackout on the download page and swaps it in. It only ever replaces the game file, never a character.
## Nothing here may stop anyone from playing: when anything goes wrong, the game you have stays as it is.
## Where to look is in res://updates.json. pack.ps1 adds the number of the build and writes the matching note for the page.

const MOST := 200_000_000  # bytes, far more than the game file will ever need

signal changed

enum State { QUIET, FOUND, LOADING, FAILED, DONE }

var state := State.QUIET
var news: Dictionary = {}  # what the download page says about the newest version
var trouble := ""
var _mine: Dictionary = {}
var _ask: HTTPRequest
var _load: HTTPRequest


func _ready() -> void:
	_mine = read(FileAccess.get_file_as_string("res://updates.json"))
	# Only the packaged game updates. The project itself has no number.
	if source() == "" or not _mine.has("number"):
		return
	_remove(_new_file())
	_ask = HTTPRequest.new()
	_ask.timeout = 15.0
	_ask.body_size_limit = 100_000
	add_child(_ask)
	_ask.request_completed.connect(_heard)
	_ask.request(source() + "update.json")


## The folder the files are in. A whole address instead of a name is for trying it out on one computer.
func source() -> String:
	var repo := str(_mine.get("repo", ""))
	if repo == "" or repo.begins_with("http"):
		return repo
	return "https://github.com/%s/releases/latest/download/" % repo


func page() -> String:
	var repo := str(_mine.get("repo", ""))
	return repo if repo.begins_with("http") else "https://github.com/%s/releases/latest" % repo


static func read(text: String) -> Dictionary:
	var json := JSON.new()
	return json.data if json.parse(text) == OK and json.data is Dictionary else {}


## Whether the page's note makes sense and is about something newer than what we have.
static func is_newer(theirs: Dictionary, mine: Dictionary) -> bool:
	for key: String in ["number", "bytes"]:
		if not theirs.get(key) is float:
			return false
	for key: String in ["sha256", "program", "day"]:
		if not theirs.get(key) is String:
			return false
	return theirs.number > float(mine.get("number", 0)) and theirs.bytes > 0 and theirs.bytes < MOST and (theirs.sha256 as String).length() == 64


## The engine or Steam's files changed too, so the game file alone is not enough.
func needs_all() -> bool:
	return news.get("program", "") != _mine.get("program", "")


## The releases a file tells about, newest first, without anything that makes no sense.
static func releases(from: Dictionary) -> Array:
	var list: Variant = from.get("releases")
	if not list is Array:
		return []
	var good := (list as Array).filter(func(r: Variant) -> bool: return r is Dictionary and r.get("number") is float and r.get("day") is String and r.get("notes") is String)
	good.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.number > b.number)
	return good


## What the new version brings. Someone who skipped a few reads about all of them.
func notes() -> String:
	var missed := releases(news).filter(func(r: Dictionary) -> bool: return r.number > float(_mine.get("number", 0)))
	if missed.is_empty():
		return str(news.get("notes", "")).left(4000)
	if missed.size() == 1:  # the newest one may have come without notes
		return (missed[0].notes as String).left(4000)
	return "\n\n".join(missed.map(func(r: Dictionary) -> String: return PatchNotes.day_name(r.day) + "\n" + r.notes)).left(12000)


func size_text() -> String:
	return "%.0f MB" % maxf(1.0, float(news.get("bytes", 0)) / 1_000_000.0)


func _heard(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		return  # offline, or nothing there yet
	var theirs := read(body.get_string_from_utf8())
	if is_newer(theirs, _mine):
		news = theirs
		_set_state(State.FOUND)


func fetch() -> void:
	if state != State.FOUND and state != State.FAILED:
		return
	var test := FileAccess.open(_new_file(), FileAccess.WRITE)
	if test == null:
		_fail("Windows won't let the game change its own folder. Move the Blackout folder somewhere else, like your desktop, and try again.")
		return
	test.close()
	_load = HTTPRequest.new()
	_load.use_threads = true
	_load.download_file = _new_file()
	_load.body_size_limit = MOST
	add_child(_load)
	_load.request_completed.connect(_loaded)
	_set_state(State.LOADING)
	if _load.request(source() + "Blackout.pck") != OK:
		_fail("The download didn't start. Try again in a moment.")


func progress() -> float:
	return clampf(_load.get_downloaded_bytes() / maxf(1.0, float(news.bytes)), 0.0, 1.0) if _load else 0.0


func cancel() -> void:
	if state == State.LOADING:
		_stop_loading()
		_remove(_new_file())
		state = State.FOUND
	elif state == State.FAILED:
		state = State.FOUND


func _loaded(result: int, code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	_stop_loading()
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		_fail("The download stopped halfway. Check your internet and try again.")
	elif FileAccess.get_sha256(_new_file()) != (news.sha256 as String).to_lower():
		_fail("The download arrived damaged, so it was thrown away. Try again in a moment.")
	else:
		_swap()


## The old game file stays beside the new one as Blackout.pck.old, in case you ever want it back.
func _swap() -> void:
	var now := _game_file()
	if DirAccess.rename_absolute(now, now + ".old") != OK:
		_fail("Windows is still using the game file. Close any other Blackout windows and try again.")
		return
	if DirAccess.rename_absolute(_new_file(), now) != OK:
		DirAccess.rename_absolute(now + ".old", now)
		_fail("Windows wouldn't put the new file in place. Try again in a moment.")
		return
	# From here on the running game's own file is gone, so it has to end at once.
	_set_state(State.DONE)
	OS.set_restart_on_exit(true, PackedStringArray(["--headless"]) if DisplayServer.get_name() == "headless" else PackedStringArray())
	get_tree().quit()


func _fail(why: String) -> void:
	_stop_loading()
	_remove(_new_file())
	trouble = why
	_set_state(State.FAILED)


func _stop_loading() -> void:
	if _load:
		_load.cancel_request()
		_load.queue_free()
		_load = null


func _set_state(to: State) -> void:
	state = to
	changed.emit()


func _game_file() -> String:
	return OS.get_executable_path().get_basename() + ".pck"


func _new_file() -> String:
	return _game_file() + ".new"


func _remove(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)