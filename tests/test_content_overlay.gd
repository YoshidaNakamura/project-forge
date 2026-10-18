extends RefCounted

## The story text overlay (docs/i18n-plan.md): content/ stays English and
## canonical; a language is localization/content/<lang>/<file>.json, a flat
## map of stable keys merged over the English key by key. A missing or empty
## key falls back to English, a key English does not have is ignored, and
## nothing but the listed text is ever written - ids, flags, requires and
## codes come through untouched.

const FIXTURE_ROOT := "res://tests/fixtures/localization/content"
const EXPORT_ROOT := "res://localization/content/en"
const CHAPTER := "res://content/chapter_1.json"


func run(a) -> void:
	_test_export_matches_the_loader(a)
	_test_merge_and_fallback(a)
	_test_english_and_unknown_languages(a)
	_test_endings_and_captions(a)


## localization/content/en is the loader's own key list with the English
## text: tools/export_content_strings.py and ContentLoader.text_entries
## agree on every key of every file, and the export is current.
func _test_export_matches_the_loader(a) -> void:
	var paths: Array = []
	var listed: Dictionary = _json("res://content/chapters.json")
	for path in listed.get("chapters", []):
		paths.append(String(path))
	paths.append("res://content/endings.json")
	paths.append("res://content/copy/accessibility_captions.json")
	for path in paths:
		var english := ContentLoader.text_map(_json(path), path)
		var exported := _json(ContentLoader.overlay_path(path, "en", "res://localization/content"))
		a.is_true(not english.is_empty(), "%s has text to translate" % path)
		a.equals(exported.keys(), english.keys(), "%s: the export lists the loader's keys, in order" % path)
		a.is_true(exported == english, "%s: the export carries the English as it stands (re-run tools/export_content_strings.py)" % path)
	var chapter := ContentLoader.text_map(_json(CHAPTER), CHAPTER)
	for key in ["briefing.text", "briefing.time_rule", "interactions.log_seal.text",
			"interactions.log_seal.prompt", "interactions.log_seal.confirmation", "clues.seal_marks.title",
			"clues.seal_marks.body", "clues.seal_marks.source.label", "reports.mara_sabotage.label"]:
		a.is_true(chapter.has(key), "chapter_1 offers %s" % key)
	for key in chapter:
		a.is_true(not String(key).ends_with(".id") and not String(key).contains("speaker") \
			and not String(key).ends_with("requires") and String(key) != "aha",
			"chapter_1 never offers ids, speakers or flags (%s)" % key)


func _test_merge_and_fallback(a) -> void:
	var english: Dictionary = ContentLoader.load_chapter(CHAPTER)
	var merged: Dictionary = ContentLoader.load_chapter(CHAPTER, "vi", FIXTURE_ROOT)
	a.is_true(english.get("ok", false) and merged.get("ok", false), "Both loads succeed")
	if not english.get("ok", false) or not merged.get("ok", false):
		return
	var en: Dictionary = english["value"]
	var vi: Dictionary = merged["value"]
	var seal_en := _by_id(en["interactions"], "log_seal")
	var seal_vi := _by_id(vi["interactions"], "log_seal")
	a.equals(String(seal_vi["prompt"]), "Ghi lại tình trạng niêm phong C-17 và sàn phía sau?",
		"A translated line replaces the English")
	a.equals(String(seal_vi["text"]), String(seal_en["text"]), "An empty translation falls back to English")
	a.equals(String(seal_vi["confirmation"]), String(seal_en["confirmation"]), "A missing key falls back to English")
	a.equals(String(_by_id(vi["clues"], "seal_marks")["title"]), "Dấu niêm phong", "A clue's title is translated")
	a.equals(String(_by_id(vi["clues"], "seal_marks")["body"]), String(_by_id(en["clues"], "seal_marks")["body"]),
		"...and its body, not in the overlay, stays English")
	a.is_true(String(vi["briefing"]["time_rule"]).contains("{actions}"), "The time rule's token survives the merge")
	var report: Dictionary = merged["localisation"]
	var total := ContentLoader.text_entries(en, CHAPTER).size()
	a.equals(int(report["applied"]), 3, "Three lines applied")
	a.equals(int(report["missing"]), total - 3, "Every other line counted as missing")
	a.equals(int(report["unknown"]), 1, "The key English does not have is counted, not applied")
	# Everything but the listed text is the English, field for field.
	var stripped_en := _without_text(en)
	var stripped_vi := _without_text(vi)
	a.is_true(stripped_en == stripped_vi, "Ids, flags, requires, codes and numbers are untouched by the merge")
	a.equals(int(vi["action_budget"]), int(en["action_budget"]), "The action budget is the English chapter's")


func _test_english_and_unknown_languages(a) -> void:
	var plain: Dictionary = ContentLoader.load_chapter(CHAPTER)["value"]
	for locale in ["en", "", "fr"]:
		var loaded: Dictionary = ContentLoader.load_chapter(CHAPTER, locale, FIXTURE_ROOT)
		a.is_true(loaded["value"] == plain, "Locale '%s' reads the English chapter exactly" % locale)
		a.equals(int(loaded["localisation"]["applied"]), 0, "...and applies nothing")
	# A broken chapter is still refused before any overlay is read.
	var missing: Dictionary = ContentLoader.load_chapter("res://content/no_such_chapter.json", "vi", FIXTURE_ROOT)
	a.is_true(not missing.get("ok", true) and not missing.has("localisation"), "A missing chapter fails as before")


func _test_endings_and_captions(a) -> void:
	var path := "res://content/endings.json"
	var endings := _json(path)
	var english := endings.duplicate(true)
	var report := ContentLoader.localise(endings, path, "vi", FIXTURE_ROOT)
	a.equals(int(report["applied"]), 2, "The endings' overlay applies its two lines")
	a.equals(String(endings["prompt"]["title"]), "HẾT CA", "The final question's title is translated")
	a.equals(String(_by_id(endings["choices"], "redirect")["label"]), "Chuyển hướng", "A choice's label is translated")
	a.equals(endings["mapping"], english["mapping"], "The choice-to-ending mapping is untouched")
	a.equals(String(endings["endings"]["ruin"]["cards"][0]), String(english["endings"]["ruin"]["cards"][0]),
		"An ending card not in the overlay stays English")
	var captions_path := "res://content/copy/accessibility_captions.json"
	var captions := _json(captions_path)
	ContentLoader.localise(captions, captions_path, "vi", FIXTURE_ROOT)
	a.equals(String(captions["warning"]), "[Âm báo cảnh báo]", "A caption is translated")
	a.equals(String(captions["time_advance"]), String(_json(captions_path)["time_advance"]),
		"...the rest stay English")
	var resolver = preload("res://scripts/core/ending_resolver.gd").new()
	a.is_true(resolver.load_content(path, "ko").get("ok", false), "The endings load with a language that has no overlay")
	a.equals(String(resolver.content["prompt"]["title"]), String(english["prompt"]["title"]),
		"...and read English")


func _without_text(chapter: Dictionary) -> Dictionary:
	var copy := chapter.duplicate(true)
	for entry in ContentLoader.text_entries(copy, CHAPTER):
		var container: Variant = entry[1]
		container[entry[2]] = ""
	return copy


func _by_id(items: Array, id: String) -> Dictionary:
	for item in items:
		if item is Dictionary and String(item.get("id", "")) == id:
			return item
	return {}


func _json(path: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}
