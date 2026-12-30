class_name Feedback
extends RefCounted
## Notes players write about the game. Each is kept as a text and a picture on the writer's computer, and a copy waits there
## until the online mailbox takes it (mailbox.gd) or they play with whoever collects them. That way it goes in small pieces, so nobody's game stutters.

const LONGEST := 2000  # letters
const WIDE := 1600  # pixels of the picture
const LINES := 60  # of the log
const BIGGEST := 1000000  # bytes of a whole note
const PIECE := 12000
const EVERY := 0.1  # seconds between two pieces
const MOST := 200  # notes taken from others in one session

static var folder := "user://feedback"

var net: Net
var _asked: Array[int] = []  # connections that know we collect
var _to := 0  # who collects, if somebody does
var _look := false  # there may be something to hand over
var _out: Array = []  # the pieces of the note under way
var _out_id := ""
var _next := 0.0
var _in: Dictionary = {}  # connection to what has arrived of a note
var _taken := 0


# --- On this computer -------------------------------------------------------------

static func collects() -> bool:
	var file := ConfigFile.new()
	file.load(Sounds.settings)
	return file.get_value("feedback", "collects", false) == true


static func set_collects(on: bool) -> void:
	var file := ConfigFile.new()
	file.load(Sounds.settings)
	file.set_value("feedback", "collects", on)
	file.save(Sounds.settings)


static func waiting() -> Array[String]:
	var out: Array[String] = []
	for file in DirAccess.get_files_at(folder + "/waiting") if DirAccess.dir_exists_absolute(folder + "/waiting") else PackedStringArray():
		if file.get_extension() == "note" and _is_id(file.get_basename()):
			out.append(file.get_basename())
	out.sort()
	return out


static func new_id() -> String:
	return "%s_%06x" % [Time.get_datetime_string_from_system().replace("-", "").replace(":", "").replace("T", "_"), randi() % 0x1000000]


## Letters from another computer become a file name, so only our own kind is taken.
static func _is_id(id: String) -> bool:
	return RegEx.create_from_string("^[0-9]{8}_[0-9]{6}_[0-9a-f]{6}$").search(id) != null


## Whether this really is a note, whoever sent it.
static func fits(v: Variant) -> bool:
	return v is Dictionary and v.get("id") is String and _is_id(v.id) and v.get("name") is String and v.name.length() <= 24 \
		and v.get("words") is String and v.words.length() <= LONGEST and v.get("facts") is String and v.facts.length() <= 40000 \
		and v.get("picture") is PackedByteArray and v.picture.size() <= BIGGEST


## Writes a note so that anybody can read it: a text, and next to it the picture.
static func keep(note: Dictionary) -> bool:
	DirAccess.make_dir_recursive_absolute(folder)
	var who := RegEx.create_from_string("[^A-Za-z0-9]").sub(note.name, "", true)
	var path := "%s/%s_%s" % [folder, note.id, who if who else "someone"]
	var file := FileAccess.open(path + ".txt", FileAccess.WRITE)
	if file == null:
		return false
	file.store_string("%s\n\n%s\n" % [note.words, note.facts])
	var full := file.get_error() != OK
	file.close()
	if full:
		return false
	var picture: PackedByteArray = note.picture
	if picture.size() > 3 and picture[0] == 0xff and picture[1] == 0xd8 and Image.new().load_jpg_from_buffer(picture) == OK:
		var image := FileAccess.open(path + ".jpg", FileAccess.WRITE)
		if image:
			image.store_buffer(picture)
			image.close()
	return true


## A new note of your own. Whoever collects needs no waiting copy: theirs has already arrived.
static func write(note: Dictionary) -> bool:
	if not keep(note):
		return false
	if collects():
		return true
	DirAccess.make_dir_recursive_absolute(folder + "/waiting")
	var file := FileAccess.open("%s/waiting/%s.note" % [folder, note.id], FileAccess.WRITE)
	if file == null:
		return false
	file.store_buffer(var_to_bytes(note))
	file.close()
	return true


## A waiting note, or null when its file makes no sense.
static func waits(id: String) -> Variant:
	var note: Variant = bytes_to_var(FileAccess.get_file_as_bytes("%s/waiting/%s.note" % [folder, id]))
	return note if fits(note) and note.id == id else null


static func drop(id: String) -> void:
	var path := "%s/waiting/%s.note" % [folder, id]
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)


## Small enough to send, and still readable.
static func jpg(image: Image) -> PackedByteArray:
	if image == null or image.is_empty():
		return PackedByteArray()
	var small: Image = image.duplicate()
	small.convert(Image.FORMAT_RGB8)
	if small.get_width() > WIDE:
		small.resize(WIDE, roundi(small.get_height() * WIDE / float(small.get_width())), Image.INTERPOLATE_LANCZOS)
	for quality: float in [0.75, 0.5, 0.3]:
		var bytes := small.save_jpg_to_buffer(quality)
		if bytes.size() < BIGGEST - 100000:
			return bytes
	return PackedByteArray()


# --- Between two computers --------------------------------------------------------

## There is a new note, or this computer collects from now on.
func look_again() -> void:
	_look = true
	_asked.clear()


func forget(who: int) -> void:
	_asked.erase(who)
	_in.erase(who)
	if _to == who:
		_to = 0
		_out.clear()
		_out_id = ""


func forget_all() -> void:
	for who: int in _asked + _in.keys() + [_to]:
		forget(who)


func poll(delta: float, others: Array) -> void:
	if others.size() != _asked.size() and collects():
		for who: int in others:
			if not who in _asked:
				_asked.append(who)
				net._send(who, ["fb_ask"])
	if _to == 0:
		return
	_next -= delta
	if _next > 0.0:
		return
	_next = EVERY
	if _look and _out_id == "":
		_look = false
		_load()
	if not _out.is_empty():
		net._send(_to, _out.pop_front())


## Cuts the oldest waiting note into pieces.
func _load() -> void:
	for id in waiting():
		var bytes := FileAccess.get_file_as_bytes("%s/waiting/%s.note" % [folder, id])
		if bytes.is_empty() or bytes.size() > BIGGEST + 100000:
			continue
		_out_id = id
		var count := ceili(bytes.size() / float(PIECE))
		for i in count:
			_out.append(["fb_piece", id, i, count, bytes.slice(i * PIECE, (i + 1) * PIECE)])
		return


func hear(from: int, m: Array) -> void:
	match m[0]:
		"fb_ask":
			if not collects() and _to == 0:
				_to = from
				_look = true
		"fb_piece":
			if m.size() == 5 and m[1] is String and m[2] is int and m[3] is int and m[4] is PackedByteArray:
				_piece(from, m[1], m[2], m[3], m[4])
		"fb_got":
			if from == _to and m.size() == 2 and m[1] is String and m[1] == _out_id and _out.is_empty():
				drop(_out_id)
				_out_id = ""
				_look = true
				net.say("Your feedback has arrived. Thank you!")


func _piece(from: int, id: String, i: int, count: int, bytes: PackedByteArray) -> void:
	if not collects() or _taken >= MOST or not _is_id(id) or bytes.size() > PIECE or count < 1 or count > ceili((BIGGEST + 100000) / float(PIECE)):
		return
	if i == 0:
		_in[from] = {"id": id, "count": count, "parts": 0, "bytes": PackedByteArray()}
	var half: Dictionary = _in.get(from, {})
	if half.is_empty() or half.id != id or half.count != count or half.parts != i:
		return
	half.bytes.append_array(bytes)
	half.parts += 1
	if half.parts < count:
		return
	_in.erase(from)
	var note: Variant = bytes_to_var(half.bytes)
	if fits(note) and note.id == id and keep(note):
		_taken += 1
		net._send(from, ["fb_got", id])
		net.say("Feedback from %s has arrived" % note.name)
