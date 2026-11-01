extends RefCounted

## Sign-off completion codes (beta, 01/11): same layout and check as
## tools/check_completion_code.py so pasted form answers validate bit for bit.

const VERSION := 1
const ALPHABET := "0123456789ABCDEFGHJKMNPQRSTVWXYZ"
const ENDINGS: Array[String] = [
	"accept_command", "blame_workers", "destroy_weapon", "redirect",
]
const LANGS: Array[String] = [
	"en", "vi", "es", "pt_BR", "fr", "de", "ru", "zh_CN", "ja",
]
const TAG := "FORGE-CC-1:"


static func refused_bucket(count: int) -> int:
	if count <= 0:
		return 0
	if count <= 2:
		return 1
	if count <= 5:
		return 2
	return 3


static func _check(payload: int) -> int:
	var digest: PackedByteArray = (TAG + str(payload)).sha256_buffer()
	return (int(digest[0]) << 8 | int(digest[1])) >> 4


static func encode(ending: String, true_count: int, refused: int, lang: String, pad: bool, salt: int) -> String:
	var ending_index := ENDINGS.find(ending)
	if ending_index < 0:
		ending_index = 0
	var lang_index := LANGS.find(lang)
	if lang_index < 0:
		lang_index = 15
	var fields: Array = [
		[VERSION, 2],
		[ending_index, 2],
		[clampi(true_count, 0, 3), 2],
		[refused_bucket(refused), 2],
		[lang_index, 4],
		[1 if pad else 0, 1],
		[0, 1],
		[salt & 0x3FFF, 14],
	]
	var payload := 0
	for entry in fields:
		payload = (payload << int(entry[1])) | int(entry[0])
	var value: int = (payload << 12) | _check(payload)
	var chars := ""
	for i in range(8):
		chars += ALPHABET[(value >> (35 - 5 * i)) & 31]
	return "FRG-%s-%s" % [chars.substr(0, 4), chars.substr(4)]


static func _normalise(code: String) -> String:
	var text := code.strip_edges().to_upper().replace(" ", "")
	if text.begins_with("FRG"):
		text = text.substr(3)
	text = text.replace("-", "")
	text = text.replace("O", "0").replace("I", "1").replace("L", "1")
	return text


static func decode(code: String) -> Dictionary:
	var text := _normalise(code)
	if text.length() != 8:
		return {"ok": false, "why": "format"}
	for i in text.length():
		if not ALPHABET.contains(text[i]):
			return {"ok": false, "why": "format"}
	var value := 0
	for i in text.length():
		value = (value << 5) | ALPHABET.find(text[i])
	var payload: int = value >> 12
	var check: int = value & 0xFFF
	if _check(payload) != check:
		return {"ok": false, "why": "check"}
	var salt: int = payload & 0x3FFF
	var rest: int = payload >> 14
	var reserved: int = rest & 1
	var pad_bit: int = (rest >> 1) & 1
	var lang_bits: int = (rest >> 2) & 15
	var bucket: int = (rest >> 6) & 3
	var true_n: int = (rest >> 8) & 3
	var ending_bits: int = (rest >> 10) & 3
	var version: int = (rest >> 12) & 3
	if version != VERSION or reserved != 0:
		return {"ok": false, "why": "version"}
	var lang_out := "?"
	if lang_bits < LANGS.size():
		lang_out = LANGS[lang_bits]
	return {
		"ok": true,
		"ending": ENDINGS[ending_bits],
		"true_count": true_n,
		"refused_bucket": bucket,
		"lang": lang_out,
		"pad": pad_bit != 0,
		"salt": salt,
	}
