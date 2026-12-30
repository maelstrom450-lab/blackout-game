class_name Seal
## Keeps saved characters closed: encrypted, and with a mark that no longer fits once a single byte has changed.
## The key is not part of the source. pack.ps1 puts it into the released game; a game built without one saves plain files,
## which the released game does not take for long (see TAKES_PLAIN).

const HEAD := "BLK1"
const TAKES_PLAIN := true  # characters from before the seal. Goes to false once everyone has had time to play once

static var _keys: Array[PackedByteArray] = []
static var _looked := false


static func _load() -> void:
	if _looked:
		return
	_looked = true
	var text := ""
	for path: String in ["res://data/seal.json", "res://.backups/seal/seal.json"]:
		if text == "" and FileAccess.file_exists(path):
			text = FileAccess.get_file_as_string(path)
	use(text)


## Takes the key from the text of a seal file. Tests bring their own.
static func use(text: String) -> void:
	_looked = true
	_keys.clear()
	var json := JSON.new()
	if text == "" or json.parse(text) != OK or not json.data is Dictionary or str(json.data.get("key", "")).length() < 32:
		return
	for part: String in ["lock", "mark"]:
		_keys.append((part + str(json.data.key)).sha256_buffer())


static func has_key() -> bool:
	_load()
	return _keys.size() == 2


static func _mark(bytes: PackedByteArray) -> PackedByteArray:
	return Crypto.new().hmac_digest(HashingContext.HASH_SHA256, _keys[1], bytes)


static func close(text: String) -> PackedByteArray:
	var plain := text.to_utf8_buffer()
	var length := plain.size()
	plain.resize(ceili(length / 16.0) * 16)
	var start := Crypto.new().generate_random_bytes(16)
	var aes := AESContext.new()
	aes.start(AESContext.MODE_CBC_ENCRYPT, _keys[0], start)
	var out := HEAD.to_ascii_buffer()
	out.resize(8)
	out.encode_u32(4, length)
	out.append_array(start)
	out.append_array(aes.update(plain))
	aes.finish()
	out.append_array(_mark(out))
	return out


## The text again, or "" when anything about it is wrong.
static func open(bytes: PackedByteArray) -> String:
	if not has_key() or bytes.size() < 72 or (bytes.size() - 56) % 16 != 0 or bytes.slice(0, 4).get_string_from_ascii() != HEAD:
		return ""
	var body := bytes.slice(0, -32)
	if not Crypto.new().constant_time_compare(_mark(body), bytes.slice(-32)):
		return ""
	var length := body.decode_u32(4)
	if length > body.size() - 24:
		return ""
	var aes := AESContext.new()
	aes.start(AESContext.MODE_CBC_DECRYPT, _keys[0], body.slice(8, 24))
	var plain := aes.update(body.slice(24))
	aes.finish()
	return plain.slice(0, length).get_string_from_utf8()
