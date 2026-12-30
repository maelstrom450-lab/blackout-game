class_name Mailbox
extends Node
## Puts waiting feedback notes into the online mailbox (data/mailbox.json), one after another. Without internet they simply stay waiting.
## The mailbox asks for a small puzzle with each note, so that nobody can flood it. A second thread solves it.

const ZEROS := 18  # bits, as the mailbox wants them
const AGAIN := 300.0  # seconds until the next try when nobody answered
const FULL := 3600.0  # and when it takes no more for now

static var place := ""  # another address, for tests

signal arrived

var _next := 3.0  # the game loads first
var _id := ""  # the note under way
var _body: PackedByteArray
var _refused: Array[String] = []  # they stay waiting, but are not tried again until the next start
var _ask: HTTPRequest
var _task := -1
var _answer := {"n": -1, "stop": false}
var _time := 0


## Empty when there is no mailbox. A test that keeps its notes elsewhere never sends them.
static func address() -> String:
	if place != "":
		return place
	return str(GameData.read("mailbox").get("address", "")) if Feedback.folder == "user://feedback" else ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ask = HTTPRequest.new()
	_ask.timeout = 60.0
	_ask.body_size_limit = 10_000
	_ask.max_redirects = 0
	add_child(_ask)
	_ask.request_completed.connect(_heard)


func _exit_tree() -> void:
	if _task != -1:
		_answer.stop = true
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1


func look_again() -> void:
	_next = minf(_next, 0.0)


func _process(delta: float) -> void:
	if _task != -1:
		if WorkerThreadPool.is_task_completed(_task):
			WorkerThreadPool.wait_for_task_completion(_task)
			_task = -1
			var url := "%s/note/%s?t=%d&n=%d" % [address(), _id, _time, _answer.n]
			if _ask.request_raw(url, ["Content-Type: application/octet-stream"], HTTPClient.METHOD_POST, _body) != OK:
				_rest(AGAIN)
		return
	if _id != "":
		return
	_next -= delta
	if _next > 0.0:
		return
	_next = AGAIN
	if address() == "" or Feedback.collects():
		return
	for id in Feedback.waiting():
		if id in _refused:
			continue
		var note: Variant = Feedback.waits(id)
		if note == null:
			_refused.append(id)
			continue
		_id = id
		_body = pack(note)
		_time = int(Time.get_unix_time_from_system())
		_answer = {"n": -1, "stop": false}
		_task = WorkerThreadPool.add_task(solve.bind(puzzle(id, _time, _body), ZEROS, _answer))
		return


## Four bytes with the length of the text, the text, then the picture.
static func pack(note: Dictionary) -> PackedByteArray:
	var text := JSON.stringify({"name": note.name, "words": note.words, "facts": note.facts}).to_utf8_buffer()
	var out := PackedByteArray()
	out.resize(4)
	out.encode_u32(0, text.size())
	out.append_array(text)
	out.append_array(note.picture)
	return out


static func puzzle(id: String, time: int, body: PackedByteArray) -> String:
	var sum := HashingContext.new()
	sum.start(HashingContext.HASH_SHA256)
	sum.update(body)
	return "%s:%d:%s:" % [id, time, sum.finish().hex_encode()]


static func solve(start: String, zeros: int, answer: Dictionary) -> void:
	var n := 0
	while not answer.stop:
		var h := (start + str(n)).sha256_buffer()
		if (h[0] << 24 | h[1] << 16 | h[2] << 8 | h[3]) >> (32 - zeros) == 0:
			answer.n = n
			return
		n += 1


func _rest(seconds: float) -> void:
	_id = ""
	_body = PackedByteArray()
	_next = seconds


func _heard(result: int, code: int, _headers: PackedStringArray, _text: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS or code >= 500:
		_rest(AGAIN)
	elif code == 200:
		Feedback.drop(_id)
		_rest(0.0)
		arrived.emit()
	elif code == 429:
		_rest(FULL)
	else:
		_refused.append(_id)
		_rest(0.0)
