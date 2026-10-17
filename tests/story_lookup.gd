extends RefCounted

## Lookups into the shipped content that the story checks share (R3-06 part
## B). Each founder item has its own test_story_*.gd, so an item's commit
## carries its own check and can be dropped alone. Not a suite: the runner
## runs test_*.gd only.


static func load_json(path: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if typeof(parsed) == TYPE_DICTIONARY else {}


## The registered chapters' paths, in play order.
static func chapter_paths() -> Array:
	return load_json("res://content/chapters.json").get("chapters", [])


static func interaction(chapter: Dictionary, id: String) -> Dictionary:
	for entry in chapter.get("interactions", []):
		if String((entry as Dictionary).get("id", "")) == id:
			return entry
	return {}


static func clue(chapter: Dictionary, id: String) -> Dictionary:
	for entry in chapter.get("clues", []):
		if String((entry as Dictionary).get("id", "")) == id:
			return entry
	return {}


## The .json files under `root`, subfolders included, in a stable order.
static func json_files(root: String) -> Array[String]:
	var found: Array[String] = []
	var dir := DirAccess.open(root)
	if dir == null:
		return found
	dir.list_dir_begin()
	var name := dir.get_next()
	while not name.is_empty():
		var path := root.path_join(name)
		if dir.current_is_dir():
			if not name.begins_with("."):
				found.append_array(json_files(path))
		elif name.ends_with(".json"):
			found.append(path)
		name = dir.get_next()
	dir.list_dir_end()
	found.sort()
	return found


## A line's sentences, lower-cased and trimmed: split after . ! or ? and at
## an em dash, which in this house style joins two sentences' worth.
static func sentences(text: String) -> Array[String]:
	var out: Array[String] = []
	var splitter := RegEx.create_from_string("(?<=[.!?])\\s+| — ")
	for part in splitter.sub(text, "\n", true).split("\n", false):
		var sentence := part.strip_edges().to_lower()
		if not sentence.is_empty():
			out.append(sentence)
	return out
