extends RefCounted

## A duty is called by the same words wherever the player meets it (oss
## backlog item 13, "verbs match in three places"; build 68, 58adafb, fault 2:
## "the 9 duty COMMIT prompts open with the duty's words"). The duty list and
## the HUD print a duty's label; the COMMIT prompt of the action that
## completes it must open with that same label - in the English source and in
## every translation - so "Verify seal C-17" on the list is "Verify seal
## C-17: ..." at the plate, never a synonym. A reworded label or prompt that
## drifts apart fails here, naming chapter, language and action.

const CHAPTERS := ["chapter_1", "chapter_2", "chapter_3"]
const OVERLAYS := "res://localization/content"


func run(a) -> void:
	var checked := 0
	for chapter in CHAPTERS:
		var source: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://content/%s.json" % chapter))
		a.is_true(typeof(source) == TYPE_DICTIONARY, "%s loads" % chapter)
		if typeof(source) != TYPE_DICTIONARY:
			continue
		var labels := {}
		for duty in source.get("duties", []):
			labels[String(duty.get("id", ""))] = String(duty.get("label", ""))
		var pairs: Array = []
		for action in source.get("interactions", []):
			var prompt := String(action.get("prompt", ""))
			for duty_id in action.get("complete_duties", []):
				if prompt.is_empty():
					continue
				pairs.append([String(action.get("id", "")), String(duty_id), prompt])
		a.is_true(pairs.size() >= 3, "%s: its duties are completed by prompted actions (%d)" % [chapter, pairs.size()])
		for pair in pairs:
			var label := String(labels.get(pair[1], ""))
			checked += 1
			a.is_true(not label.is_empty() and String(pair[2]).begins_with(label),
				"[source] %s %s: the prompt opens with the duty's words '%s' (%s)" % [chapter, pair[0], label, String(pair[2]).left(40)])
		for code in DirAccess.get_directories_at(OVERLAYS):
			var path := "%s/%s/%s.json" % [OVERLAYS, code, chapter]
			if not FileAccess.file_exists(path):
				continue
			var overlay: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
			if typeof(overlay) != TYPE_DICTIONARY:
				a.is_true(false, "[%s] %s overlay loads" % [code, chapter])
				continue
			for pair in pairs:
				var said_label := String(overlay.get("duties.%s.label" % pair[1], ""))
				var said_prompt := String(overlay.get("interactions.%s.prompt" % pair[0], ""))
				checked += 1
				a.is_true(not said_label.is_empty() and not said_prompt.is_empty() and said_prompt.begins_with(said_label),
					"[%s] %s %s: the prompt opens with the duty's words '%s' (%s)" % [code, chapter, pair[0], said_label, said_prompt.left(40)])
	a.is_true(checked >= 90, "Every duty prompt in every language was checked (%d)" % checked)
