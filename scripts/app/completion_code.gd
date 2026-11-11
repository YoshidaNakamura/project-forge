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


## Shift-one codes (build 67, teardown 85 fault 10): FS1-XXXX-XXXX on shift
## one's closing card, for a tester who stops there. Its own prefix and check
## tag, so it never validates as a full-run code or the other way round; the
## 30/11 gate counts full runs only. Layout as in
## tools/check_completion_code.py: version 2 | filed report 2 (3 = none) |
## canonical 1 | refused bucket 2 | language 4 | pad 1 | reserved 2 | salt 14
## | check 12.
## 2, not 1: the version field sits where a full-run code keeps its own (1),
## so not even a bare body can pass for the other kind (build 67 review).
const SHIFT_ONE_VERSION := 2
const SHIFT_ONE_TAG := "FORGE-S1-1:"
const SHIFT_ONE_PREFIX := "FS1"


static func _shift_one_check(payload: int) -> int:
	var digest: PackedByteArray = (SHIFT_ONE_TAG + str(payload)).sha256_buffer()
	return (int(digest[0]) << 8 | int(digest[1])) >> 4


static func encode_shift_one(report: int, canonical: bool, refused: int, lang: String, pad: bool, salt: int) -> String:
	var lang_index := LANGS.find(lang)
	if lang_index < 0:
		lang_index = 15
	var fields: Array = [
		[SHIFT_ONE_VERSION, 2],
		[report if report >= 0 and report <= 2 else 3, 2],
		[1 if canonical else 0, 1],
		[refused_bucket(refused), 2],
		[lang_index, 4],
		[1 if pad else 0, 1],
		[0, 2],
		[salt & 0x3FFF, 14],
	]
	var payload := 0
	for entry in fields:
		payload = (payload << int(entry[1])) | int(entry[0])
	var value: int = (payload << 12) | _shift_one_check(payload)
	var chars := ""
	for i in range(8):
		chars += ALPHABET[(value >> (35 - 5 * i)) & 31]
	return "%s-%s-%s" % [SHIFT_ONE_PREFIX, chars.substr(0, 4), chars.substr(4)]


static func decode_shift_one(code: String) -> Dictionary:
	var text := code.strip_edges().to_upper().replace(" ", "").replace("-", "")
	# A prefix is read only off an 11-character code - FS1, or an FSI, FSL
	# or F51 slip - so a bare body that happens to start FS1 stays whole.
	if text.length() == 11:
		if not RegEx.create_from_string("^F[S5][1IL]").search(text):
			return {"ok": false, "why": "format"}
		text = text.substr(3)
	text = text.replace("O", "0").replace("I", "1").replace("L", "1")
	if text.length() != 8:
		return {"ok": false, "why": "format"}
	var value := 0
	for i in text.length():
		if not ALPHABET.contains(text[i]):
			return {"ok": false, "why": "format"}
		value = (value << 5) | ALPHABET.find(text[i])
	var payload: int = value >> 12
	if _shift_one_check(payload) != (value & 0xFFF):
		return {"ok": false, "why": "check"}
	var salt: int = payload & 0x3FFF
	var rest: int = payload >> 14
	if (rest >> 12) & 3 != SHIFT_ONE_VERSION or rest & 3 != 0:
		return {"ok": false, "why": "version"}
	var lang_bits: int = (rest >> 3) & 15
	return {
		"ok": true,
		"report": (rest >> 10) & 3,
		"canonical": ((rest >> 9) & 1) != 0,
		"refused_bucket": (rest >> 7) & 3,
		"lang": LANGS[lang_bits] if lang_bits < LANGS.size() else "?",
		"pad": ((rest >> 2) & 1) != 0,
		"salt": salt,
	}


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


## Progress codes (FP1): where a player stopped, shown whenever pause or the
## title's SETTINGS is open, so a stranger can paste it without finishing.
## Own prefix and check tag, version 3 where FRG keeps 1 and FS1 keeps 2, so
## none of the three validates as another. Layout, high bit first, 28 bits:
## version 2 (always 3) | milestone 4 (0..7) | shift 2 (0..2) | reserved 1 |
## language 4 | pad 1 | salt 14 | check 12, the check from
## ("FORGE-P-1:" + payload) the same way as _shift_one_check.
const PROGRESS_VERSION := 3
const PROGRESS_TAG := "FORGE-P-1:"
const PROGRESS_PREFIX := "FP1"


static func _progress_check(payload: int) -> int:
	var digest: PackedByteArray = (PROGRESS_TAG + str(payload)).sha256_buffer()
	return (int(digest[0]) << 8 | int(digest[1])) >> 4


static func encode_progress(milestone: int, shift: int, lang: String, pad: bool, salt: int) -> String:
	var lang_index := LANGS.find(lang)
	if lang_index < 0:
		lang_index = 15
	var fields: Array = [
		[PROGRESS_VERSION, 2],
		[clampi(milestone, 0, 7), 4],
		[clampi(shift, 0, 2), 2],
		[0, 1],
		[lang_index, 4],
		[1 if pad else 0, 1],
		[salt & 0x3FFF, 14],
	]
	var payload := 0
	for entry in fields:
		payload = (payload << int(entry[1])) | int(entry[0])
	var value: int = (payload << 12) | _progress_check(payload)
	var chars := ""
	for i in range(8):
		chars += ALPHABET[(value >> (35 - 5 * i)) & 31]
	return "%s-%s-%s" % [PROGRESS_PREFIX, chars.substr(0, 4), chars.substr(4)]


static func decode_progress(code: String) -> Dictionary:
	var text := code.strip_edges().to_upper().replace(" ", "").replace("-", "")
	# A prefix is read only off an 11-character code, so a bare body that
	# happens to start FP1 stays whole. I and L for the 1, as on FS1.
	if text.length() == 11:
		if not RegEx.create_from_string("^FP[1IL]").search(text):
			return {"ok": false, "why": "format"}
		text = text.substr(3)
	text = text.replace("O", "0").replace("I", "1").replace("L", "1")
	if text.length() != 8:
		return {"ok": false, "why": "format"}
	var value := 0
	for i in text.length():
		if not ALPHABET.contains(text[i]):
			return {"ok": false, "why": "format"}
		value = (value << 5) | ALPHABET.find(text[i])
	var payload: int = value >> 12
	if _progress_check(payload) != (value & 0xFFF):
		return {"ok": false, "why": "check"}
	var salt: int = payload & 0x3FFF
	var rest: int = payload >> 14
	var pad_bit: int = rest & 1
	var lang_bits: int = (rest >> 1) & 15
	var reserved: int = (rest >> 5) & 1
	var shift_bits: int = (rest >> 6) & 3
	var milestone_bits: int = (rest >> 8) & 15
	var version: int = (rest >> 12) & 3
	if version != PROGRESS_VERSION or reserved != 0:
		return {"ok": false, "why": "version"}
	var lang_out := "?"
	if lang_bits < LANGS.size():
		lang_out = LANGS[lang_bits]
	return {
		"ok": true,
		"milestone": milestone_bits,
		"shift": shift_bits,
		"lang": lang_out,
		"pad": pad_bit != 0,
		"salt": salt,
	}
