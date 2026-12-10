extends RefCounted

## T32b (Copilot CP-T32): the gameplay clip (tools/capture_gameplay_clip.gd)
## once showed FS1-KGSG-743A, a code the decoder accepts, so a viewer could
## send it as their own finish. The clip now shows FS1-CLIP-DEMO: shaped like
## a code and drawn on the end card's large code line, but refused by the
## game's decoder, never kept by progress.json, and refused by name by the
## form checker (tools/check_completion_code.py SAMPLE_CODES, tested in
## tools/test_check_completion_code.py).

const CompletionCode := preload("res://scripts/app/completion_code.gd")
const ProgressService := preload("res://scripts/app/progress_service.gd")
const DialoguePanelScript := preload("res://scripts/ui/dialogue_panel.gd")

const SAMPLE := "FS1-CLIP-DEMO"


func run(a) -> void:
	var clip: Script = load("res://tools/capture_gameplay_clip.gd")
	a.is_true(clip != null, "the clip script loads")
	var shown := ""
	if clip != null:
		shown = String(clip.get_script_constant_map().get("SAMPLE_CODE", ""))
	a.equals(shown, SAMPLE, "the clip shows the sample code")
	for code in [shown, SAMPLE, "fs1-clip-demo", "FS1CLIPDEMO", "CLIPDEMO"]:
		var got: Dictionary = CompletionCode.decode_shift_one(code)
		a.is_true(not bool(got.get("ok", false)), "the game's decoder refuses %s (%s)" % [code, got])
		var full: Dictionary = CompletionCode.decode(code)
		a.is_true(not bool(full.get("ok", false)), "...and does not read %s as a full-run code" % code)
	# It still looks like a code on the card: the large code line takes it.
	a.equals(DialoguePanelScript.code_line_index("Shift one is done.\n\nSHIFT ONE CODE:\n" + SAMPLE), 3,
		"the end card draws %s on its large code line" % SAMPLE)
	# progress.json never keeps it, so no real save can carry it.
	var root := "user://saves_test_clip_sample_%d" % Time.get_ticks_usec()
	var ps = ProgressService.new(root + "_progress.json")
	var written: Dictionary = ps.record_shift_one_code(SAMPLE)
	a.is_true(not bool(written.get("ok", false)), "progress refuses to record %s" % SAMPLE)
	a.equals(String(ps.shift_one_code()), "", "...and keeps no shift-one code")
	if ps.has_method("clear"):
		ps.clear()
