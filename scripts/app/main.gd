extends Node

const ContentLoader := preload("res://scripts/content/content_loader.gd")
const DitherFade := preload("res://scripts/presentation/dither_fade.gdshader")
const ChapterState := preload("res://scripts/core/chapter_state.gd")
const EvidenceRegistry := preload("res://scripts/evidence/evidence_registry.gd")
const CaseBoardState := preload("res://scripts/board/case_board_state.gd")
const ReportService := preload("res://scripts/report/report_service.gd")
const CheckpointService := preload("res://scripts/save/checkpoint_service.gd")
const SaveMirror := preload("res://scripts/save/save_mirror.gd")
const SettingsService := preload("res://scripts/app/settings_service.gd")
const EndingResolver := preload("res://scripts/core/ending_resolver.gd")
const ProgressService := preload("res://scripts/app/progress_service.gd")
const AchievementTracker := preload("res://scripts/app/achievement_tracker.gd")
const TargetMarker := preload("res://scripts/presentation/target_marker.gd")
const ObjectivePointer := preload("res://scripts/ui/objective_pointer.gd")
const TimePulse := preload("res://scripts/presentation/time_pulse.gd")
const NpcPresence := preload("res://scripts/presentation/npc_presence.gd")
const CreaturePresence := preload("res://scripts/presentation/creature_presence.gd")
const RoomLife := preload("res://scripts/presentation/room_life.gd")
const InterestGlint := preload("res://scripts/presentation/interest_glint.gd")
const CreditsPanel := preload("res://scripts/ui/credits_panel.gd")
const LanguagePicker := preload("res://scripts/ui/language_picker.gd")
const InteractionResult := preload("res://scripts/core/interaction_result.gd")
const CompletionCode := preload("res://scripts/app/completion_code.gd")
const MusicPack := preload("res://scripts/app/music_pack.gd")
const MilestonePing := preload("res://scripts/app/milestone_ping.gd")

var presentation
var interaction
var player
var hud
var dialogue
var board_ui
var report_ui
var recovery_notice
var title_screen
var pause_menu
var final_choice
var shift_log
var opening: Control = null
## The intro cutscene (scripts/ui/intro_cutscene.gd): up before shift one's
## opening lines, the first time only. Tests and the cert tools leave it off
## (configure_for_test) unless they turn it on.
var intro: Control = null
var intro_cutscene := true
var music_bed: AudioStreamPlayer
var tension_bed: AudioStreamPlayer
var _music_pack: Node = null
var _music_pack_test_off := false
## The bed's cross-fade in flight, if any. Two thresholds can fire inside
## one fade; the older fade's callback would then restart the bed on the
## stream it captured, after the newer one (free-model review, DeepSeek 1).
var _tension_tween: Tween
var time_advance_cue: AudioStreamPlayer
var clue_cue: AudioStreamPlayer
var board_ready_cue: AudioStreamPlayer
## Whether this shift's board-ready cue has sounded: it says "you can file"
## once, not on every open of the report.
var _report_ready_sounded := false
var warning_cue: AudioStreamPlayer
## A quit is already waiting on the audio thread. A second close must not arm another wait.
var _quit_armed: bool = false

var chapter = ChapterState.new()
var evidence = EvidenceRegistry.new()
var board = CaseBoardState.new()
var report = ReportService.new()
var saves = CheckpointService.new()
# Volumes live outside the checkpoint: wiping a record to start again must
# not also undo the fact that the player turned the music down.
var settings = SettingsService.new()
var endings = EndingResolver.new()
# Endings found and the right to replay - the one piece of state that
# outlives every wipe. See progress_service.gd for why it is not the
# checkpoint.
var progress = ProgressService.new()
## Store achievements are an Epic-export record; other builds must not open or write that file.
var achievements = AchievementTracker.new()
var content: Dictionary = {}
var captions: Dictionary = {}

const CHAPTER_LIST_PATH := "res://content/chapters.json"
## The sign-off card (studio review round 3, R3-02): its ways out are its key
## row - R for a new game (SELECT on a pad, through the glyphs), a digit per
## registered shift to replay from there - and ENTER does nothing on it.
const SIGN_OFF_TITLE := "THE RECORD CLOSES"  # i18n
const COMPLETION_CODE_LINE := "COMPLETION CODE: %s"  # i18n
const COMPLETION_CODE_HINT := "Note it down, then type it into the feedback form on the game's page."  # i18n
const FOLLOW_LINE := "Follow GSMstudio on itch.io to hear when the next game is out."  # i18n
## The studio's own links (T41, Minh 14/12: the free game promotes GSMstudio).
## Web addresses, so the same in every language; never on a build for another store.
const STUDIO_LINKS := "gsmwave.com · gsmstudio.itch.io"
const NEW_GAME_KEYS := "R new game"  # i18n
const NEW_GAME_CONFIRM_KEYS := "R again erases this run; the code stays"  # i18n
const REPLAY_KEYS := "%s~ replay"  # i18n
## A pad has no digits: its card says in words where the replays are - the
## title SELECT returns to lists a REPLAY entry per shift.
const PAD_REPLAY_PROMPT := "B returns to the title, where REPLAY SHIFT goes back to one shift, keeping what came before it."  # i18n
const SHIFT_NAMES := ["SHIFT ONE", "SHIFT TWO", "SHIFT THREE"]  # i18n
## One address for every screen that opens the feedback form, so a card and
## the pause menu cannot send the player to two different pages.
const FORM_URL := "https://docs.google.com/forms/d/e/1FAIpQLSd4BLUuYDP4uHtF7KlEW11L3hWhlHxnAFCa5qUVxmbkSlrA_g/viewform?usp=pp_url"
## The form's box for a run code (FRG- or FS1-). Named here so the URL is
## assembled in one place and nothing else is ever added to it.
const FORM_RUN_ENTRY := "entry.262892784"
## The form's box for a progress code (FP1-).
const FORM_PROGRESS_ENTRY := "entry.1607015164"
## The form's box for the minutes shift one was really played (T25, 10/12):
## "" until Minh adds the question to the form and gives its entry id. While
## it is empty the address is exactly what it was before.
const FORM_MINUTES_ENTRY := ""
## An extra way onto the form. The "note it down" lines stay for a player
## whose browser will not open the tab.
const FORM_KEY := "O open the form"  # i18n
## The same key row when the tab was refused, so those lines are still the way.
const FORM_BLOCKED := "O no tab opened"  # i18n
## The demo end card's main line (T7, 10/12): sending is the way, noting it
## down the fallback. The "note it down" line takes this line's place only
## once the tab has failed to open. Starts with the O key in every language.
const FORM_SEND_LINE := "O send it - opens the form with the code filled in"  # i18n
## The send line exactly as the demo end card wrote it, for the swap.
var _demo_send_line := ""
# Enough for the longest authored shift several times over; a save must not
# be able to grow without limit.
const TRANSCRIPT_LIMIT := 200

# Which chapter to boot. Overridden by a save that names a later chapter, and
# advanced when one is completed. A demo build stays on shift one either way.
var chapter_path := "res://content/chapter_1.json"
var chapter_paths: Array[String] = []
var room: Node2D = null
# One pillar conclusion per completed chapter, in the order they were filed.
# The design defers all payoff to a final synthesis, so these accumulate and
# are never judged on the way past.
var pillars: Array = []
# Presentations that arrive while another is on screen wait here instead of
# overwriting it. A committed action can produce both a shift-log line and an
# NPC reaction; before this, the reaction stomped the line and the line was
# dropped, which silently cost the game its two chapter-linking beats.
var _dialogue_queue: Array[Dictionary] = []
var _chapter_end_shown := false
# The title screen is shown once per launch, not once per chapter.
var _title_dismissed := false
## Set when the shift is actually entered. Boot syncs the controls once
## before the title (or the language picker) is up; that is not BEGAN.
var _shift_opened := false
# Whether a record existed when this launch began, which is what decides
# whether the title card can honestly offer to continue.
var _had_save_at_boot := false
## The first-shift controls strip is offered once per launch, to a fresh run.
var _controls_offered := false
# Set when the closing card of the last chapter is on screen: the run is
# walking out (the filed conclusions, the decision, the ending).
var _run_complete := false
# True only while the sign-off card - the run's last, from
# _present_ending_close - is up. The one place R, a pad's SELECT and the
# replay digits act (R3-02): keyed to _run_complete, they wiped a run from the
# decision, or from the card numbered 2.
var _sign_off_up := false
## The demo's shift-one end card is up. The first R or pad BACK only warns;
## the second erases the run. A pad's B returns to the title. Digits do not,
## because this build has no other shift to go back to.
var _demo_end_up: bool = false
## True once that warning is on the demo end card. The next present starts unwarned.
var _demo_end_warned: bool = false
## A demo launch found a checkpoint past shift one. That file stays untouched
## until the player confirms NEW GAME, and the title may only offer that.
var _demo_later_save: bool = false
## Set just before reload when the sign-off sends a pad player to the title
## (QA, 21/10); the headless harness reads it on the instance that asked.
var _returning_to_title := false
# Whether the world is stopped. Mirrored here rather than read back from the
# tree, because the pause has to be observable where there is no tree to ask:
# the headless harness runs Main outside one.
var _paused := false
# The ending the run resolved to, and whether the choice has been put to the
# player yet. Both live here rather than in the panel so the closing sequence
# reads the same on the way through and on the way round again.
var _ending: Dictionary = {}
var _ending_offered := false
## Pins the board refused this run (beta, 01/11): bucketed into the sign-off code.
var _refused_pins := 0
## Generated once when the ending sign-off first shows; reused if it returns.
var _completion_code := ""
## The code on the card that is up, so the form opens for that card alone.
var _card_form_code: String = ""
## Tests set it so nothing really opens.
var form_opener: Callable = Callable()
## The minutes box the game fills: FORM_MINUTES_ENTRY (tests set their own).
var form_minutes_entry: String = FORM_MINUTES_ENTRY
## Shift one's play clock runs (demo only) from the moment its controls first
## come on in this session until its FS1 code is kept at REPORT FILED (T25).
var _shift_one_clock_on := false
## False between a focus-out and the next focus-in: alt-tab, or a click on the
## itch page around the frame (keys stop reaching the game). Not play.
var _window_focused := true
## Focus changed (out or in) since the last clock frame (T25b, T25c): the
## frame after it is not play, because part of that gap was away: alt-tab out
## and back inside one frame gap, or a frame ran unfocused and focus came
## back before the next one.
var _focus_changed_since_frame := false
# The target the player is standing at, and the bracket that marks it. The
# marker is a child of the current room so it can never outlive the door it
# points at.
var _focused_target := ""
var _target_marker
## The arrow at the screen's edge toward the next step's fitting while it is
## off the screen (buyer-eye review, 08/11/2026). It lives on the HUD.
var _objective_pointer
## target_id -> the glint over that interaction in the current room.
var _glints := {}
# Every line the chapter has presented, in order, so the player can re-read
# a shift instead of losing it to one reflexive keypress. Bounded, saved in
# the checkpoint, and reset when a new shift begins.
var _transcript: Array = []
var _signals_wired := false
var _suppress_cue_captions := false
## The commit in flight is the filing: a threshold it trips keeps its klaxon,
## caption and red, but not its NPC line, which was written for a shift still
## being worked ("Write what is on the deck." after REPORT FILED, R4-03).
var _filing_commit := false
## Where the board opens next (R4-27): the slot the last evidence card named,
## once; FILE, once, when the case first holds. "" keeps the board's own focus.
var _board_card_slot := ""
var _board_file_offered := false
var _board_open_seen := false
# The full-screen keys' handler, a child that runs through the pause.
var _display_keys: Node
## A cue started, by its player's name: what the harness can hear, having
## no tree to play anything in (the cue tests).
signal cue_started(player_name: String)
## The commit's pulse started - the ring off the fitting, the camera's kick,
## the light's flash - at its world position: what the harness can see,
## having no tree to put a ring in (the commit tests).
signal pulse_started(at: Vector2)
## The commit moment (studio review round 3, R3-08): the SHIFT LOG line holds
## unseen for COMMIT_BEAT_S while the stamp, the ring, the pip and the light
## answer; a threshold commit's klaxon waits KLAXON_AFTER_S behind the stamp.
## Live tree only - headless every beat lands at once.
const COMMIT_BEAT_S := 0.35
const KLAXON_AFTER_S := 0.25
## Whether the evidence card on its way arrives without its cue and caption:
## its clue came with a threshold, whose klaxon owns that moment.
var _evidence_cue_quiet := false
## The save receipt, waiting for the chapter card to lift; shown at once
## where no card is up (the harness, the photographing tools).
var _toast_pending := ""
## A filing's payoff card ({speaker, body}), waiting for the report to go
## (report_panel.filed_closed): after its FILED hold in a live tree, in the
## same call where the report goes at once (the harness, the tools).
var _filed_card := {}
## Chapter id whose REPORT FILED card is still on screen. The words are not
## stored; CONTINUE rebuilds them from conclusion_copy. Empty once that card
## has been dismissed and the closing card has been saved.
var _payoff_owed_chapter_id: String = ""

const CAPTIONS_PATH := "res://content/copy/accessibility_captions.json"
const FALLBACK_CAPTIONS := {
	"time_advance": "[Shift marker: meaningful action recorded]",  # i18n
	"clue_acquired": "[Evidence added]",  # i18n
	"board_ready": "[Case board ready to submit]",  # i18n
	"warning": "[Warning tone]",  # i18n
	"alarm_state": "[Amber klaxon: seal review escalated]",  # i18n
	"lockdown_state": "[Bulkhead lock: Bay C sealed]",  # i18n
}


## Whether a launch with no language saved asks for one before the title.
## Off for the harness and the photographing and playtest tools (all through
## configure_for_test): they read English and must never wait on a question.
var language_picker := true
var _language_picker: Node
## Tests set this true. A desktop window losing the focus is the player's own
## doing and shows nothing; on the web that same event is the canvas blur,
## and every key is ignored until a click comes back inside the frame.
var focus_note_on_web: bool = OS.has_feature("web")


func configure_for_test(save_root: String) -> void:
	language_picker = false
	intro_cutscene = false
	_music_pack_test_off = true
	if _music_pack != null:
		_music_pack.on_web = false
	saves = CheckpointService.new(save_root)
	# Settings are keyed off the same root so a test never reads or writes the
	# player's real volumes.
	settings = SettingsService.new(save_root + "_settings.json")
	progress = ProgressService.new(save_root + "_progress.json")
	achievements = AchievementTracker.new(save_root + "_achievements.json")


func _ready() -> void:
	# The demo end card's send line names the device's key (refresh_glyphs).
	add_to_group(InputGlyphs.GROUP)
	var watch := preload("res://scripts/ui/input_device_watch.gd").new()
	watch.name = "InputDeviceWatch"
	add_child(watch)
	var meter := preload("res://scripts/ui/frame_meter.gd").new()
	meter.name = "FrameMeter"
	add_child(meter)
	# A window or browser canvas dragged to a new size re-picks whole-pixel
	# scaling when it is near a multiple of the canvas.
	if get_viewport() != null and not get_viewport().size_changed.is_connected(_on_window_resized):
		get_viewport().size_changed.connect(_on_window_resized)
	if OS.has_feature("web"):
		saves.set_mirror(SaveMirror.new())
		progress.set_mirror(SaveMirror.new())
	boot()


func _on_window_resized() -> void:
	if settings != null:
		# Only the stretch is re-picked here - a page cannot take the screen
		# back from inside a resize. First the setting follows the window: a
		# browser's ESC leaves full screen without asking (R3-04).
		settings.note_window_mode()
		settings.apply_stretch()


## True on the shift-one demo export (and when the harness pins demo_forced).
func _demo() -> bool:
	return SettingsService.demo_build()


## The checkpoint names a shift this build does not play. Peek only: the file
## itself is left for the full game until the player confirms NEW GAME.
func _demo_save_past_shift_one() -> bool:
	if not _demo() or chapter_paths.is_empty():
		return false
	var saved_id := String(saves.peek_chapter_id().get("chapter_id", ""))
	if saved_id.is_empty():
		return false
	var probe: Dictionary = ContentLoader.load_chapter(chapter_paths[0])
	if not probe.get("ok", false):
		return false
	var first_id := String((probe["value"] as Dictionary).get("id", ""))
	return not first_id.is_empty() and saved_id != first_id


func boot() -> void:
	_resolve_children()
	if _music_pack == null:
		var pack: Node = MusicPack.new()
		pack.name = "MusicPack"
		add_child(pack)
		_music_pack = pack
		if not pack.ready_to_play.is_connected(_on_music_pack_ready):
			pack.ready_to_play.connect(_on_music_pack_ready)
		if _music_pack_test_off:
			pack.on_web = false
	if _display_keys == null:
		_display_keys = DisplayKeys.new()
		_display_keys.name = "DisplayKeys"
		_display_keys.main = self
		_display_keys.process_mode = PROCESS_MODE_ALWAYS
		add_child(_display_keys)
	if presentation == null or interaction == null:
		push_error("Main boot requires PresentationEvents and InteractionController")
		return

	var loaded_settings: Dictionary = settings.load_settings()
	if not loaded_settings.get("ok", false):
		# A damaged settings file is not worth stopping for; defaults are fine and
		# the next change overwrites it.
		push_warning("settings: %s" % str(loaded_settings.get("error", "unknown")))
	settings.apply_all()
	# A language saved by a build that offered it, and no longer offered
	# (its overlay withdrawn): read English rather than half a translation.
	if settings.has_language() and not settings.available_codes().has(settings.language()):
		settings.set_language(SettingsService.SOURCE_LANGUAGE)
	# Every tr() from here on reads the chosen language (English until one is),
	# and the captions' words are read in it.
	settings.apply_language()
	captions = _load_captions()
	# The stretch on every platform - a browser canvas on a 125% laptop is a
	# 2.5x fit until it is told otherwise (R3-04). The window mode only on the
	# desktop: a browser gives the page the screen from inside a keypress or
	# a click, never at load - so there a saved FILL or CRISP is already
	# stale when the page comes up, and the setting follows the window in
	# before the menu can say otherwise and F11 can spend a press turning it
	# off. The style itself waits in _last_full for that press.
	if OS.has_feature("web"):
		settings.note_window_mode()
	settings.apply_stretch()
	if not OS.has_feature("web"):
		settings.apply_window_mode()
	_apply_text_scale()
	_apply_captions_setting()
	var ending_content: Dictionary = endings.load_content(EndingResolver.CONTENT_PATH, _story_locale())
	if not ending_content.get("ok", false):
		push_error("endings: %s" % str(ending_content.get("error", "unknown")))
	var progress_loaded: Dictionary = progress.load_progress()
	if not progress_loaded.get("ok", false):
		push_warning("progress: %s" % str(progress_loaded.get("error", "unknown")))
	achievements.boot(progress)

	_load_chapter_list()
	# A pending replay outranks whatever is saved: the player asked to go back
	# to a shift, carrying only the conclusions filed before it. Straight into
	# the briefing - they came through the front door already.
	var replay: Dictionary = progress.consume_replay_request()
	if not replay.is_empty():
		# A new game is the same request for shift one with nothing before it.
		# The demo has no later shift, so any request starts shift one with
		# nothing carried in.
		var replay_index := clampi(int(replay.get("chapter_index", 0)), 0, chapter_paths.size() - 1)
		var inherited: Array = replay.get("pillars", [])
		if _demo():
			replay_index = 0
			inherited = []
		chapter_path = chapter_paths[replay_index]
		pillars = inherited.duplicate(true)
		saves.clear_saves()
		# The previous filing's code and payoff died with its checkpoint.
		_shift_one_code = ""
		_payoff_owed_chapter_id = ""
		_had_save_at_boot = false
		_title_dismissed = true
	else:
		# Asked before the fresh-start save below is written, or every first
		# launch would offer to continue a shift the player has not begun.
		_had_save_at_boot = not String(saves.peek_chapter_id().get("chapter_id", "")).is_empty()
		if _demo_save_past_shift_one():
			_demo_later_save = true
			chapter_path = chapter_paths[0]
		else:
			_resume_chapter_from_save()

	# The story text in the chosen language: read here, at each chapter load,
	# so a language changed mid-shift reaches the story at the next shift or
	# the way back to the title (the interface follows at once).
	var loaded: Dictionary = ContentLoader.load_chapter(chapter_path, _story_locale())
	if not loaded.get("ok", false):
		push_error(String(loaded.get("error", "chapter load failed")))
		return

	content = loaded["value"]
	_apply_chapter_music()
	_spawn_room()
	chapter.configure(content["thresholds"], int(content.get("action_budget", 0)))
	evidence.configure(content["clues"])
	board.configure(content["board"])
	report.configure(content["reports"])
	interaction.configure(content["interactions"])
	if hud != null and hud.has_method("configure"):
		hud.configure(int(content.get("action_budget", 0)), content.get("thresholds", []))
	# A fresh boot skips the restore path, and the duty panel has to be right
	# before the first action, not after it.
	_refresh_duty_panel()
	saves.configure_chapter(
		String(content.get("id", "")),
		int(content.get("action_budget", 0)),
		content.get("thresholds", [])
	)

	if board_ui != null and board_ui.has_method("configure"):
		board_ui.configure(board, content["board"], evidence, content["clues"])
	_share_central_question()

	if report_ui != null and report_ui.has_method("configure"):
		report_ui.configure(content["reports"], content["clues"])

	_wire_signals()

	if board_ui != null:
		board_ui.hide()
	if report_ui != null:
		report_ui.hide()
	if recovery_notice != null:
		recovery_notice.hide()
	_wire_pause_menu()
	if final_choice != null and final_choice.has_signal("choice_committed") \
			and not final_choice.choice_committed.is_connected(_on_final_choice):
		final_choice.choice_committed.connect(_on_final_choice)
	if final_choice != null:
		final_choice.close()

	# A checkpoint past shift one belongs to the full game. Reading it in, or
	# writing a shift-one start over it, would destroy that record. It stays
	# put until the player confirms NEW GAME. _had_save_at_boot stays true so
	# R on the title still asks twice.
	if _demo_later_save:
		_show_recovery_notice(tr(DEMO_LATER_SAVE_NOTE))
	else:
		var recovered: Dictionary = saves.load_with_recovery()
		# The save restored whole, kept for where the player stood (fault 7).
		var restored_from: Dictionary = {}
		if recovered.get("ok", false) and not _restore_snapshot(recovered.get("snapshot", {})):
			_fall_back_to_chapter_start()
			_refresh_hud_from_state()
		elif recovered.get("ok", false):
			_refresh_hud_from_state()
			restored_from = recovered.get("snapshot", {})
			# Only a candidate that existed and failed is damage. A missing checkpoint on
			# a first launch is a normal fresh start and must not alarm the player.
			var damaged: Array = recovered.get("damaged", [])
			if not damaged.is_empty():
				_show_recovery_notice(
					tr("The latest checkpoint was damaged. An earlier stable checkpoint was restored.")
				)
		else:
			# Nothing on disk could be restored. If something WAS on disk, that is a
			# loss the player must hear about - silently starting over while the
			# title card still promised CONTINUE read exactly like the game eating a
			# save. And with the record gone, CONTINUE would be a lie: demote the
			# launch to a fresh start so the front door tells the truth.
			if _had_save_at_boot:
				_had_save_at_boot = false
				_show_recovery_notice(
					tr("Your saved shift could not be read. This shift starts over.")
				)
			var start_save: Dictionary = saves.save_chapter_start(make_snapshot())
			if not start_save.get("ok", false):
				push_error("chapter_start save failed: %s" % str(start_save.get("error", "unknown")))
				_tell_save_failed(start_save)

		# A save of shift one with nothing done in it is not a record (R4-12): a
		# visitor who loaded the page and left came back to CONTINUE SHIFT ONE,
		# NEW GAME - erases your record, and never saw the keys.
		if _had_save_at_boot and not _save_has_progress():
			_had_save_at_boot = false
		# The stand comes back only with a record: a shift one with nothing done
		# is not one (R4-12), and starts at its door, briefing and all.
		if not restored_from.is_empty() and _save_has_progress():
			_place_player_from(restored_from)

	_check_storage_kept()

	if title_screen != null and not _title_dismissed:
		if _needs_language_choice():
			_open_language_picker()
		else:
			title_screen.call("configure", _resume_label(), _progress_summary())
			title_screen.show()
			_kick_music_pack()
		_sync_player_controls()
	else:
		_kick_music_pack()
		_open_shift()

	_sync_tension_bed()


## Whether this launch asks for a language before the title: none saved, and
## more than English on offer. With only English there is nothing to ask -
## it is saved as the choice. The tools and the harness never ask.
func _needs_language_choice() -> bool:
	if settings == null or settings.has_language() or not language_picker:
		return false
	if settings.available_codes().size() <= 1:
		settings.set_language(SettingsService.SOURCE_LANGUAGE)
		settings.save_settings()
		return false
	return true


## The LANGUAGE picker, in place of the title until a language is chosen.
func _open_language_picker() -> void:
	if _language_picker != null and is_instance_valid(_language_picker):
		return
	if title_screen != null:
		title_screen.hide()
	_language_picker = LanguagePicker.new()
	_language_picker.name = "LanguagePicker"
	add_child(_language_picker)
	_language_picker.configure(settings.available_languages(), settings.suggested_language())
	_language_picker.chosen.connect(_on_language_chosen)


func language_picker_open() -> bool:
	return _language_picker != null and is_instance_valid(_language_picker)


## A language chosen on the picker: saved, then the game starts again from
## its front door so the story text is read in it (the content overlay is
## merged when a chapter loads). Out of a tree the title simply opens.
func _on_language_chosen(code: String) -> void:
	settings.set_language(code)
	settings.save_settings()
	if language_picker_open():
		_language_picker.queue_free()
	_language_picker = null
	if is_inside_tree() and get_tree().current_scene == self:
		get_tree().reload_current_scene()
		return
	if title_screen != null:
		title_screen.call("configure", _resume_label(), _progress_summary())
		title_screen.show()
		_kick_music_pack()
	_sync_player_controls()


func music_pack() -> Node:
	return _music_pack


func _kick_music_pack() -> void:
	if _music_pack != null and _music_pack.has_method("start"):
		_music_pack.start()


func _on_music_pack_ready() -> void:
	if final_choice != null and final_choice.visible:
		_play_music("res://assets/audio/finale_music.ogg")
	else:
		_apply_chapter_music()


## Into the shift: its card and its briefing - unless the record was saved on
## the closing card, with nothing left in the shift. Then straight to that
## card (R3-02): CONTINUE used to replay the card and the briefing first.
func _open_shift() -> void:
	_shift_opened = true
	if chapter.is_prototype_complete():
		# The payoff was still up when the tab closed. It comes back before
		# the closing card, and dismissing it takes the same path as a session
		# that never left (_chapter_end_shown stays false until then).
		if _payoff_owed_here():
			_present_owed_payoff()
			return
		_chapter_end_shown = true
		_present_chapter_end()
		return
	_present_briefing()


func _present_briefing() -> void:
	if dialogue == null or not dialogue.has_method("present"):
		_flush_toast()
		return
	_sign_off_up = false
	_demo_end_up = false
	var recovering: bool = recovery_notice != null and recovery_notice.visible
	var use_opening := _opening_trial_wanted(recovering)
	if not use_opening:
		if not _show_chapter_card():
			_flush_toast()
	_establish_room()
	var briefing: Dictionary = content.get("briefing", {})
	var rule := time_rule_text()
	# On the record once: CONTINUE presents the briefing again over a
	# transcript that already opens with it (R3-02).
	if _transcript.is_empty():
		_log_line(String(briefing.get("speaker", "")), String(briefing.get("text", "")))
		_log_line(TIME_RULE_TITLE, rule)
	# CONTINUE into a shift already under way (teardown 85, fault 7): its card
	# and its room, not the recorded briefing and the time rule again - the
	# player has heard both, and both are in the shift log. Not after a
	# damaged record: its banner is cleared by dismissing the briefing.
	if chapter != null and chapter.action_count > 0 and not recovering:
		_sync_player_controls()
		return
	if use_opening:
		if _intro_wanted():
			_start_intro(false)
		else:
			_start_opening()
		_sync_player_controls()
		return
	dialogue.present(String(briefing.get("speaker", "")), String(briefing.get("text", "")))
	# The one rule on a page of its own, after the briefing (R4-08): it came
	# last in a box of some 480 characters, about a COMMIT not yet seen.
	if not rule.is_empty():
		_dialogue_queue.push_front({"speaker": TIME_RULE_TITLE, "body": rule, "accent": Color(0, 0, 0, 0)})
	_sync_player_controls()


const TIME_RULE_TITLE := "HOW THE SHIFT RUNS"  # i18n

## Opening lines: approved 03/12, rewritten 09/12 after two new players got
## stuck (option A of tests/fixtures/opening_options.json, not yet approved
## by Minh). OPENING_WHERE says which keys walk, since a click in the room
## does not. Catalogue via # i18n below.
## T16 (10/12): the key line names both key sets, as the room's key strip
## does (N1), and the goal line says where the three tasks are, so they are
## not read as the 7-action counter top left (N2).
## To switch to B or C: set "chosen" in tests/fixtures/opening_options.json, copy that option's English into OPENING_WHO, OPENING_WHERE and FIRST_STEP_HINT here, its words into the msgstr of localization/*.po, re-cut CJK fonts (tools/subset_cjk_font.py), then run the suite.
const OPENING_WHO := "You check the cargo at night."  # i18n
const OPENING_WHERE := "Walk with arrow keys or WASD."  # i18n
const OPENING_GOAL := "Three tasks, top right. Then file the report."  # i18n
const OPENING_FIRST_STEP_LINE_INDEX := 3


func intro_up() -> bool:
	return intro != null and is_instance_valid(intro) \
			and intro.has_method("is_over") and not intro.is_over()


## Once, before the first opening: a player who has seen or skipped it is not
## shown it again (settings.json intro_seen); the title offers it after that.
func _intro_wanted() -> bool:
	return intro_cutscene and settings != null and settings.has_method("intro_seen") \
			and not settings.intro_seen()


## from_title: WATCH INTRO on the title plays it over the title and goes back
## there; otherwise the opening's lines follow it.
func _start_intro(from_title: bool) -> void:
	_drop_intro()
	var layer := CanvasLayer.new()
	layer.name = "IntroLayer"
	layer.layer = 35
	add_child(layer)
	intro = load("res://scripts/ui/intro_cutscene.gd").new()
	layer.add_child(intro)
	intro.finished.connect(_on_intro_finished.bind(from_title))
	intro.present()


func _drop_intro() -> void:
	if intro != null and is_instance_valid(intro):
		var parent := intro.get_parent()
		intro.queue_free()
		if parent is CanvasLayer and parent.name == "IntroLayer":
			parent.queue_free()
	intro = null


func _on_intro_finished(from_title: bool) -> void:
	# Read before _drop_intro() frees the scene. First-run ESC skip pings; running out and a title replay do not.
	var skipped := intro != null and is_instance_valid(intro) \
			and intro.has_method("ended_by_skip") and bool(intro.ended_by_skip())
	if skipped and not from_title:
		MilestonePing.note(MilestonePing.INTRO_SKIPPED)
	_drop_intro()
	if settings != null and settings.has_method("set_intro_seen") and not settings.intro_seen():
		settings.set_intro_seen(true)
		settings.save_settings()
	if not from_title:
		_start_opening()
	_sync_player_controls()


func opening_up() -> bool:
	return opening != null and is_instance_valid(opening) \
			and opening.has_method("is_over") and not opening.is_over()


func skip_opening() -> void:
	if opening == null or not is_instance_valid(opening):
		return
	if opening.has_method("skip"):
		opening.skip()


func _first_step_line_text() -> String:
	var named := _anchor_name(_step_target_id)
	if named.is_empty():
		return ""
	return InputGlyphs.line(tr(FIRST_STEP_HINT)) % named


func opening_lines() -> Array[String]:
	return [
		tr(OPENING_WHO),
		tr(OPENING_WHERE),
		tr(OPENING_GOAL),
		_first_step_line_text(),
	]


func _opening_trial_wanted(recovering: bool) -> bool:
	if not SettingsService.opening_trial():
		return false
	if chapter_paths.find(chapter_path) > 0:
		return false
	if recovering:
		return false
	if chapter != null and chapter.action_count > 0:
		return false
	if progress != null and progress.replay_unlocked():
		return false
	var lines := opening_lines()
	if lines.size() < OPENING_FIRST_STEP_LINE_INDEX + 1 \
			or lines[OPENING_FIRST_STEP_LINE_INDEX].is_empty():
		return false
	return true


func _start_opening() -> void:
	if opening != null and is_instance_valid(opening):
		var old_parent := opening.get_parent()
		opening.queue_free()
		if old_parent is CanvasLayer and old_parent.name == "OpeningLayer":
			old_parent.queue_free()
		opening = null
	# Screen px, not the room camera: the box is placed against the player's
	# figure and the HUD plates, which live in viewport space.
	var layer := CanvasLayer.new()
	layer.name = "OpeningLayer"
	layer.layer = 2
	add_child(layer)
	opening = load("res://scripts/ui/opening_scene.gd").new()
	layer.add_child(opening)
	opening.clear_of = _opening_clear_of
	if settings != null:
		opening.text_scale = settings.text_scale()
	opening.line_shown.connect(_on_opening_line_shown)
	opening.finished.connect(_on_opening_finished)
	opening.present(opening_lines())


## Rects and the first-step point the opening box must keep clear of, in screen px.
func _opening_clear_of() -> Dictionary:
	var rects: Array[Rect2] = []
	var focus := Vector2.INF
	if player != null and is_instance_valid(player):
		var sprite: Sprite2D = player.get_node_or_null("Sprite2D") as Sprite2D
		if sprite != null:
			var figure: Rect2 = sprite.get_global_transform_with_canvas() * sprite.get_rect()
			if figure.has_area():
				rects.append(figure)
				focus = figure.get_center()
	if hud != null and is_instance_valid(hud):
		var canvas: Node = hud.get_node_or_null("HudCanvas")
		if canvas != null:
			if canvas.has_method("status_plate_rect"):
				var status: Rect2 = canvas.status_plate_rect()
				if status.has_area():
					rects.append(status)
			if canvas.has_method("duty_plate_rect"):
				var duty: Rect2 = canvas.duty_plate_rect()
				if duty.has_area():
					rects.append(duty)
	var point := Vector2.INF
	if _objective_pointer != null and is_instance_valid(_objective_pointer) and is_inside_tree():
		var world: Vector2 = _objective_pointer.target_world
		if world.is_finite():
			var viewport := get_viewport()
			if viewport != null:
				point = viewport.get_canvas_transform() * world
	return {"rects": rects, "point": point, "focus": focus}


func _on_opening_line_shown(index: int) -> void:
	if index == OPENING_FIRST_STEP_LINE_INDEX:
		_glance_at_first_step()


func _on_opening_finished() -> void:
	var skip_glance := false
	if opening != null and is_instance_valid(opening):
		var skipped := opening.has_method("ended_by_skip") and bool(opening.ended_by_skip())
		var reached := -1
		if opening.has_method("highest_line"):
			reached = int(opening.highest_line())
		# A skip before the first-step line never reached the glance that line starts.
		skip_glance = skipped and reached < OPENING_FIRST_STEP_LINE_INDEX
		var parent := opening.get_parent()
		opening.queue_free()
		if parent is CanvasLayer and parent.name == "OpeningLayer":
			parent.queue_free()
	opening = null
	if skip_glance:
		_glance_at_first_step()
	_flush_toast()
	_offer_controls()
	_sync_player_controls()


## The shift's time rule as its page shows it: the authored line with
## {actions} read off the shift's own budget, in the device's key names.
func time_rule_text() -> String:
	var rule := String(content.get("briefing", {}).get("time_rule", ""))
	rule = rule.replace("{actions}", str(int(content.get("action_budget", chapter.action_budget if chapter != null else 0))))
	return InputGlyphs.line(rule)


## Off for tools that photograph gameplay moments right after a shift opens -
## the card would be the only thing in the frame.
var chapter_cards := true


## Each shift's room opens wide and settles on the player. With the title
## card up, the wide view outlasts the card by a breath, then eases in.
## Presentation only, like the card: off for the photographing tools.
func _establish_room() -> void:
	if not chapter_cards or not is_inside_tree():
		return
	var camera := _room_camera()
	if camera != null and camera.has_method("establish"):
		camera.establish(4.0)


func _room_camera() -> Node:
	if player == null or not is_instance_valid(player) or player.get_parent() == null:
		return null
	var camera: Node = player.get_parent().get_node_or_null("Camera2D")
	# Every caller gets a camera that already knows the player's setting.
	if camera != null and "steady" in camera and settings != null:
		camera.steady = settings.steady_camera()
	return camera


## The steady camera stands for reduced motion: the room's flickering and
## breathing lights hold still on it too. Applied when a room loads and
## whenever the setting changes.
func _apply_motion_setting() -> void:
	if settings == null:
		return
	# The panels' arrival too (UiMotion.pop): the fade alone on a steady camera.
	UiMotion.steady = settings.steady_camera()
	if _objective_pointer != null and is_instance_valid(_objective_pointer):
		_objective_pointer.steady = settings.steady_camera()
	if room == null or room.get_child_count() == 0:
		return
	var lights: Node = room.get_child(0).get_node_or_null("AutoLights")
	if lights != null and "steady" in lights:
		lights.steady = settings.steady_camera()
	# The room's small machinery holds its first frame too (ENV-05).
	var life: Node = room.get_child(0).get_node_or_null("RoomLife")
	if life != null and "steady" in life:
		life.steady = settings.steady_camera()
	# And the bracket: no acquire step, no knock on a refusal (R3-05).
	if _target_marker != null and is_instance_valid(_target_marker) and "steady" in _target_marker:
		_target_marker.steady = settings.steady_camera()
	_room_camera()


## Each shift opens on its title card - number, name, the question it is
## about. Presentation only: skipped when Main is not in a live tree (the
## headless harness), and it never holds up the briefing it covers. True
## when a card went up.
func _show_chapter_card() -> bool:
	if not chapter_cards or not is_inside_tree():
		return false
	var card = load("res://scripts/ui/chapter_card.gd").new()
	add_child(card)
	card.lifted.connect(_on_card_lifted)
	# Holds the player still while it covers the room: the briefing used to,
	# and CONTINUE into a shift under way no longer shows one (build 66).
	_chapter_card_up = true
	card.present(
		_shift_name(chapter_paths.find(chapter_path)),
		String(content.get("title", "")),
		String(content.get("central_question", ""))
	)
	return true


## The card lifts: the briefing under it is read out from its first words
## (so they, and the recording's waveform, are seen), and the save receipt
## shows now - under the card it played unseen (R3-08).
func _on_card_lifted() -> void:
	_chapter_card_up = false
	if dialogue != null and dialogue.has_method("restart_reveal"):
		dialogue.restart_reveal()
	_flush_toast()
	_sync_player_controls()


## True from a chapter card going up until it lifts.
var _chapter_card_up := false


func _flush_toast() -> void:
	if _toast_pending.is_empty():
		return
	var text := _toast_pending
	_toast_pending = ""
	if hud != null and hud.has_method("show_toast"):
		hud.show_toast(text)


## What the title card offers to continue into, or "" when there is nothing to
## continue. Named by shift rather than by chapter title: it matches BEGIN SHIFT
## ONE on the same card, and a chapter title long enough to reach the screen
## edge would be worse than useless there.
func _resume_label() -> String:
	if not _had_save_at_boot or not _save_has_progress():
		return ""
	var index := chapter_paths.find(chapter_path)
	if index < 0:
		return tr("YOUR SHIFT")
	return _shift_name(index)


## Whether the restored state is anything to continue: past shift one, an
## action spent, or a conclusion on file.
func _save_has_progress() -> bool:
	return chapter_paths.find(chapter_path) > 0 or (chapter != null and chapter.action_count > 0) \
		or not pillars.is_empty()


## What the title card may say about the runs that came before this one.
func _progress_summary() -> Dictionary:
	var summary := {
		"replay_unlocked": false if _demo() else progress.replay_unlocked(),
		"chapter_count": chapter_paths.size(),
		"endings_found": progress.endings_seen().size(),
		"endings_total": (endings.content.get("endings", {}) as Dictionary).size(),
		"intro_seen": settings != null and settings.has_method("intro_seen") and settings.intro_seen(),
	}
	if _demo_later_save:
		summary["new_game_only"] = true
		summary["notice"] = tr(DEMO_LATER_SAVE_NOTE)
	return summary


## The menu and the shortcuts are the same doors. ENTER acts on whatever is
## selected - which is the first entry until the player moves - while R and
## the digits stay as direct routes for anyone who already knows them.
func _activate_title_choice() -> void:
	var entry: Dictionary = {}
	if title_screen != null and title_screen.has_method("current"):
		entry = title_screen.current()
	match String(entry.get("action", "start")):
		"settings":
			_open_settings_from_title()
		"restart":
			_ask_to_erase()
		"quit":
			if is_inside_tree():
				_request_quit()
		"replay":
			_ask_to_replay(int(entry.get("index", 0)))
		"intro":
			_start_intro(true)
		_:
			_dismiss_title()


## The credits, over the title. Main keeps a handle only so a second C does
## not stack a second panel; the panel frees itself when closed.
var _credits: Node


func _open_credits() -> void:
	if _credits != null and is_instance_valid(_credits):
		return
	_credits = CreditsPanel.new()
	_credits.name = "Credits"
	add_child(_credits)


## The pause menu, opened over the title as SETTINGS: the same rows, a
## footer that only says how to go back, and no NEW GAME key (the title's own
## menu offers that).
func _open_settings_from_title() -> void:
	if pause_menu == null or pause_menu.visible:
		return
	pause_menu.progress_code = progress_code()
	pause_menu.completion_code = stored_completion_code()
	pause_menu.open(true)
	_set_paused(true)
	_sync_player_controls()


func _dismiss_title() -> void:
	_title_dismissed = true
	if title_screen != null:
		title_screen.hide()
	_open_shift()


## Q in the pause menu (studio review, R2-10): the shift is saved where it
## stands and the game goes back to its front door, which offers to continue.
func _return_to_title() -> void:
	_set_paused(false)
	if saves != null and not content.is_empty() and not _run_complete and _ending.is_empty():
		saves.save_stable(make_snapshot())
	if is_inside_tree():
		get_tree().reload_current_scene()


## Wipes the record and launches again from the first chapter - into its
## briefing, not the title: the key that asked said "new game" (the sign-off's
## R, the pause menu's, the title's own entry), and a title with NEW GAME a
## press further on was the old "Press R to start a new shift" under a new
## name. The request rides progress.json the way a replay's does, because the
## reload between here and the next boot forgets everything in memory.
## Reloading the scene rather than resetting in place means nothing can
## survive a restart that would not have survived closing the tab.
func _restart_run() -> void:
	_set_paused(false)
	_sign_off_up = false
	_demo_end_up = false
	_demo_later_save = false
	_ending = {}
	_ending_offered = false
	if saves != null and saves.has_method("clear_saves"):
		saves.clear_saves()
	# A new filing needs a new code. Before the request, so the write that
	# carries the new game does not keep the old one. The checkpoint is
	# already gone; drop the in-memory copy too so this instance cannot
	# write it into the fresh shift.
	_shift_one_code = ""
	_payoff_owed_chapter_id = ""
	if _demo() and progress != null and progress.has_method("forget_shift_one_code"):
		progress.forget_shift_one_code()
	# A new game's shift one is timed from 0 (T25).
	_shift_one_clock_on = false
	if progress != null and progress.has_method("reset_shift_one_play"):
		progress.reset_shift_one_play()
	if progress != null and progress.has_method("request_replay"):
		progress.request_replay(0, [])
	if is_inside_tree():
		get_tree().reload_current_scene()


func _wire_signals() -> void:
	if _signals_wired:
		return
	_signals_wired = true

	_wire_player()

	interaction.confirmation_requested.connect(_on_confirmation_requested)
	interaction.free_text_requested.connect(_on_free_text_requested)

	if dialogue != null:
		if dialogue.has_signal("confirmed"):
			dialogue.confirmed.connect(_on_interaction_confirmed)
		if dialogue.has_signal("cancelled"):
			dialogue.cancelled.connect(_on_dialogue_cancelled)
		if dialogue.has_signal("dismissed"):
			dialogue.dismissed.connect(_on_dialogue_dismissed)
		if dialogue.has_signal("form_requested"):
			dialogue.form_requested.connect(_on_card_form_requested)
		if dialogue.has_signal("ceremony_started"):
			dialogue.ceremony_started.connect(_sync_player_controls)
		if "kind_lookup" in dialogue:
			dialogue.kind_lookup = _log_kind_for
		# Whoever opens the box, the HUD's lower band must clear out from under
		# it - not only the paths that happen to call _sync_player_controls.
		if dialogue.has_signal("visibility_changed"):
			dialogue.visibility_changed.connect(_sync_hud_visibility)
		# A held line arrives: the camera lifts for it then (R3-08).
		if dialogue.has_signal("hold_ended"):
			dialogue.hold_ended.connect(_sync_player_controls)

	# The evidence card's moment: its cue and caption play as it slides in,
	# not at the commit (R3-08). A test's stub HUD has no such signal.
	if hud != null and hud.has_signal("evidence_shown") \
			and not hud.evidence_shown.is_connected(_on_evidence_shown):
		hud.evidence_shown.connect(_on_evidence_shown)

	if board_ui != null:
		if board_ui.has_signal("report_requested"):
			board_ui.report_requested.connect(_open_report)
		if board_ui.has_signal("visibility_changed"):
			board_ui.visibility_changed.connect(_sync_player_controls)
			board_ui.visibility_changed.connect(_on_board_visibility_changed)
		if board_ui.has_signal("board_changed"):
			board_ui.board_changed.connect(_save_progress_now.bind("board"))
		if board_ui.has_signal("pin_refused"):
			board_ui.pin_refused.connect(_on_pin_refused)
		# One readiness source for the FILE pane and the report (R3-01).
		if "readiness" in board_ui:
			board_ui.readiness = filing_readiness

	if report_ui != null:
		if report_ui.has_signal("submit_requested"):
			report_ui.submit_requested.connect(_on_report_requested)
		# The payoff card waits for the filed report to go (R3-08).
		if report_ui.has_signal("filed_closed"):
			report_ui.filed_closed.connect(_on_report_filed_closed)
		if report_ui.has_signal("visibility_changed"):
			report_ui.visibility_changed.connect(_sync_player_controls)
		if "readiness" in report_ui:
			report_ui.readiness = report_readiness

	presentation.committed.connect(_on_committed)
	presentation.threshold_changed.connect(_on_threshold_changed)
	presentation.caption_requested.connect(_on_caption_requested)
	presentation.committed.connect(_on_audio_committed)
	presentation.clue_acquired.connect(_on_audio_clue_acquired)
	presentation.report_ready.connect(_on_audio_report_ready)
	_sync_player_controls()


## Wired separately from _wire_signals because the pause menu needs the
## settings service, which boot loads, and because it must survive a restart
## that rebuilds the scene.
## The question the chapter is asking, put where the player answers it: at
## the top of the board they arrange and above the conclusion they sign.
## Until this, central_question lived only in the JSON - the player was
## solving a question they had never been shown.
func _share_central_question() -> void:
	var question := String(content.get("central_question", ""))
	if board_ui != null and board_ui.has_method("set_question"):
		board_ui.set_question(question)
	if report_ui != null and report_ui.has_method("set_question"):
		report_ui.set_question(question)


func _wire_pause_menu() -> void:
	if pause_menu == null:
		return
	if pause_menu.has_method("configure"):
		pause_menu.configure(settings)
		if not pause_menu.text_scale_changed.is_connected(_apply_text_scale):
			pause_menu.text_scale_changed.connect(_apply_text_scale)
		if pause_menu.has_signal("camera_changed") \
				and not pause_menu.camera_changed.is_connected(_apply_motion_setting):
			pause_menu.camera_changed.connect(_apply_motion_setting)
		if pause_menu.has_signal("captions_changed") \
				and not pause_menu.captions_changed.is_connected(_apply_captions_setting):
			pause_menu.captions_changed.connect(_apply_captions_setting)
		if pause_menu.has_signal("language_changed") \
				and not pause_menu.language_changed.is_connected(_on_language_changed):
			pause_menu.language_changed.connect(_on_language_changed)
	if pause_menu.has_signal("restart_requested") \
			and not pause_menu.restart_requested.is_connected(_restart_run):
		pause_menu.restart_requested.connect(_restart_run)
	if pause_menu.has_signal("title_requested") \
			and not pause_menu.title_requested.is_connected(_return_to_title):
		pause_menu.title_requested.connect(_return_to_title)
	if pause_menu.has_signal("resume_requested") \
			and not pause_menu.resume_requested.is_connected(_on_resume_requested):
		pause_menu.resume_requested.connect(_on_resume_requested)
	if pause_menu.has_signal("form_requested") \
			and not pause_menu.form_requested.is_connected(_on_pause_form_requested):
		pause_menu.form_requested.connect(_on_pause_form_requested)


## The only place a form URL is made. Empty on a store build, and when
## neither code is one the form's boxes can hold. Nothing about the player
## is ever added.
## `minutes` (T25) go in their own box, only beside an FS1 code, only when
## `minutes_entry` is set and at least one whole minute was counted.
static func form_url(run_code: String, progress_code: String, minutes: int = -1,
		minutes_entry: String = FORM_MINUTES_ENTRY) -> String:
	if SettingsService.store_build():
		return ""
	var run := run_code if _is_form_code(run_code, "^(FRG|FS1)-[0-9A-Z]{4}-[0-9A-Z]{4}$") else ""
	var progress := progress_code if _is_form_code(progress_code, "^FP1-[0-9A-Z]{4}-[0-9A-Z]{4}$") else ""
	if run.is_empty() and progress.is_empty():
		return ""
	var url := FORM_URL
	if not run.is_empty():
		url += "&" + FORM_RUN_ENTRY + "=" + run.uri_encode()
	if not progress.is_empty():
		url += "&" + FORM_PROGRESS_ENTRY + "=" + progress.uri_encode()
	if not minutes_entry.is_empty() and minutes >= 1 and run.begins_with("FS1-"):
		url += "&" + minutes_entry + "=" + str(minutes)
	return url


## The minutes behind `code` when it is the last kept FS1 code; -1 otherwise.
func _form_minutes(code: String) -> int:
	if progress == null or not progress.has_method("shift_one_minutes"):
		return -1
	if code.is_empty() or code != String(progress.last_shift_one_code()):
		return -1
	return int(progress.shift_one_minutes())


## A code is put on the form only when the whole string is one the box accepts.
static func _is_form_code(code: String, pattern: String) -> bool:
	var regex := RegEx.create_from_string(pattern)
	return regex != null and regex.search(code) != null


## JavaScriptBridge.eval gives a JS boolean back as an int, not a bool.
static func js_said_opened(value: Variant) -> bool:
	return SettingsService.js_true(value)


## True only when the tab or the shell is known to have opened. A browser that
## blocks the tab, an empty address, and a store build all leave it shut.
static func open_form_url(url: String) -> bool:
	if url.is_empty() or SettingsService.store_build():
		return false
	if OS.has_feature("web"):
		# noopener in the features would make window.open return null always,
		# so the opener is cut by hand after a real window comes back.
		var script := "(function(u){var w=window.open(u,\"_blank\");if(!w){return false;}try{w.opener=null;}catch(e){}return true;})(" + JSON.stringify(url) + ")"
		var opened: Variant = JavaScriptBridge.eval(script, true)
		return js_said_opened(opened)
	return OS.shell_open(url) == OK


## Every open goes through here, in the same call as the key or the click, so
## a browser counts it as the player's own action. An empty address opens
## nothing, including a test's stand-in.
func _open_form(url: String) -> bool:
	if url.is_empty():
		return false
	var ok: bool = bool(form_opener.call(url)) if form_opener.is_valid() else open_form_url(url)
	if ok:
		MilestonePing.note(MilestonePing.FORM_OPENED)
	return ok


## The card stays up. Only the key row changes, and only to say the tab did
## not open. An empty card code is not a request.
func _on_card_form_requested() -> void:
	if _card_form_code.is_empty():
		return
	var ok := _open_form(form_url(_card_form_code, "", _form_minutes(_card_form_code), form_minutes_entry))
	dialogue.set_form_pair(tr(FORM_KEY) if ok else tr(FORM_BLOCKED))
	# The demo card's send line gives way to the "note it down" line, the
	# one way left when no tab opens.
	# The line as the card wrote it: the device may have changed since (a pad
	# Y on a keyboard card flips the glyphs before this runs).
	if not ok and _demo_end_up and dialogue.has_method("swap_body_line"):
		dialogue.swap_body_line(_demo_send_line, tr(COMPLETION_CODE_HINT))


## The menu stays open. The footer says when the tab did not.
func _on_pause_form_requested() -> void:
	var ok := _open_form(form_url(pause_menu.completion_code, pause_menu.progress_code,
			_form_minutes(pause_menu.completion_code), form_minutes_entry))
	pause_menu.form_blocked = not ok


func _on_resume_requested() -> void:
	_set_paused(false)
	# A language changed over the title: the front door opens again in it,
	# with the shift's story text loaded in it too.
	if _language_changed_on_title and is_inside_tree() and get_tree().current_scene == self:
		_language_changed_on_title = false
		get_tree().reload_current_scene()
		return
	_sync_player_controls()


## Set when LANGUAGE changes in the SETTINGS opened over the title.
var _language_changed_on_title := false


## LANGUAGE stepped in the pause menu. The interface follows at once: the
## open surfaces are restyled as a TEXT SIZE step restyles them, and the
## HUD's words read again. The story's own text - the content overlay - is
## merged when a chapter loads: at the next shift, on the way back to the
## title, or straight away when the change was made over the title.
func _on_language_changed() -> void:
	if pause_menu != null and bool(pause_menu.get("from_title")):
		_language_changed_on_title = true
	# The captions are story text too; read once at boot, they stayed in the
	# old language (QA, 21/10).
	captions = _load_captions()
	_apply_text_scale()
	if hud != null and hud.has_method("reword"):
		hud.reword()
	_refresh_duty_panel()
	_refresh_target_prompt()
	_sync_player_controls()


## Pause survives reload_current_scene, so every way out of the menu clears it
## first - including the restart path, which would otherwise boot the next run
## frozen with no input reaching anything.
func _set_paused(value: bool) -> void:
	_paused = value
	if is_inside_tree():
		get_tree().paused = value


const AWAY_GAP_MS: int = 250
var _clock_prev_msec: int = -1


## Key-strip and first-step deadlines count only time the player is playing;
## tests call this with their own tick numbers (no tree or wall clock here).
func clock_frame(now_msec: int, paused: bool) -> void:
	if _clock_prev_msec < 0 or now_msec <= _clock_prev_msec:
		_clock_prev_msec = now_msec
		return
	var elapsed: int = now_msec - _clock_prev_msec
	var prev: int = _clock_prev_msec
	if paused or elapsed > AWAY_GAP_MS:
		if hud != null and "controls_until_msec" in hud:
			var until: int = int(hud.controls_until_msec)
			if until > prev:
				hud.controls_until_msec = until + elapsed
				if hud.has_method("_redraw"):
					hud._redraw()
		if _first_step_hint_until > prev:
			_first_step_hint_until += elapsed
	elif _counts_shift_one_play() and not _focus_changed_since_frame:
		progress.add_shift_one_play(elapsed)
	_focus_changed_since_frame = false
	_clock_prev_msec = now_msec


## Shift one is being played (T25): the demo, shift one, begun in this
## session, its code not yet kept, no title or language picker over it.
func _counts_shift_one_play() -> bool:
	if not _shift_one_clock_on or not _demo() or not _window_focused:
		return false
	# A store build has no form to send the minutes to.
	if SettingsService.store_build():
		return false
	if progress == null or not progress.has_method("add_shift_one_play"):
		return false
	if not String(progress.shift_one_code()).is_empty():
		return false
	if chapter_paths.find(chapter_path) != 0:
		return false
	if title_screen != null and title_screen.visible:
		return false
	return not language_picker_open()


## F11 and ALT+ENTER, the full-screen keys, are taken in _input, before any
## panel's _unhandled_input (R3-02): matched loosely, ALT+ENTER read as ENTER
## to whatever was up - it confirmed a commit, filed a report, committed the
## final choice. By this child, not Main itself: Main is pausable, so with
## the pause menu up its own _input stopped with the world and the keys did
## nothing there.
class DisplayKeys extends Node:
	var main: Node

	func _process(_delta: float) -> void:
		if main == null or not is_instance_valid(main) or not is_inside_tree():
			return
		if main.has_method("clock_frame"):
			main.clock_frame(Time.get_ticks_msec(), get_tree().paused)
		# After the camera's own process: the bracket's canvas rect follows it.
		if main.has_method("_sync_focus_rect"):
			main.call_deferred("_sync_focus_rect")

	func _input(event: InputEvent) -> void:
		main._take_display_key(event)


func _take_display_key(event: InputEvent) -> void:
	# The portal draws its own full screen, so F11 and Alt+Enter do not toggle
	# it. Alt+Enter is still read as ENTER by whatever is open (R3-02), so the
	# key is consumed there too.
	if SettingsService.portal_build():
		if _is_display_key(event):
			_mark_input_handled()
		return
	if _is_display_key(event) and settings != null:
		settings.set_fullscreen(not settings.fullscreen())
		settings.save_settings()
		_mark_input_handled()


## A left click in the room does not walk, and the key strip has already gone
## after its first 25 seconds. Eight is long enough to read the keys, and
## short of that first strip, which a click must not cut short.
const ROOM_CLICK_CONTROLS_S := 8.0


func _unhandled_input(event: InputEvent) -> void:
	# A press, and only a press: motion, a release and the other buttons
	# start nothing. Nothing open — the title, the picker, a card, dialogue,
	# the board, the report, pause, the log, the final choice — or the click
	# belongs to that. No is_inside_tree() gate: the harness calls this
	# directly, off the tree.
	var room_click := event as InputEventMouseButton
	if room_click != null and room_click.pressed and room_click.button_index == MOUSE_BUTTON_LEFT \
			and not _is_modal_ui_open():
		if hud == null:
			hud = get_node_or_null("HUD")
		if hud != null and hud.has_method("show_controls"):
			var until: int = Time.get_ticks_msec() + int(ROOM_CLICK_CONTROLS_S * 1000.0)
			if int(hud.controls_until_msec) < until:
				hud.show_controls(ROOM_CLICK_CONTROLS_S)
		_mark_input_handled()
		return
	# The picker answers its own keys; nothing behind it moves until it has.
	if language_picker_open():
		return
	if title_screen != null and title_screen.visible:
		if _credits != null and is_instance_valid(_credits):
			return
		if pause_menu != null and pause_menu.visible:
			return
		var mouse := event as InputEventMouse
		var tap := event as InputEventMouseButton
		if tap != null and tap.pressed and tap.button_index == MOUSE_BUTTON_LEFT \
				and title_screen.has_method("credits_hint_at") and title_screen.credits_hint_at(tap.position):
			_open_credits()
			_mark_input_handled()
			return
		var letter := event as InputEventKey
		if (letter != null and letter.pressed and not letter.echo and letter.keycode == KEY_C) \
				or event.is_action_pressed("shift_log"):
			_open_credits()
			_mark_input_handled()
			return
		if mouse != null and title_screen.has_method("row_at"):
			var row: int = title_screen.row_at(mouse.position)
			if row >= 0:
				title_screen.select(row)
				var click := mouse as InputEventMouseButton
				if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
					_activate_title_choice()
				_mark_input_handled()
			return
		if event.is_action_pressed("ui_up") or event.is_action_pressed("ui_down"):
			if title_screen.has_method("disarm_erase"):
				title_screen.disarm_erase()
			if title_screen.has_method("move"):
				title_screen.move(-1 if event.is_action_pressed("ui_up") else 1)
			_mark_input_handled()
		elif event.is_action_pressed("ui_accept"):
			_activate_title_choice()
			_mark_input_handled()
		elif event.is_action_pressed("ui_cancel"):
			# ESC is the settings everywhere else; on the title it opened
			# nothing, and LANGUAGE lives there (QA, 21/10).
			_open_settings_from_title()
			_mark_input_handled()
		elif _had_save_at_boot and _is_restart_key(event):
			_ask_to_erase()
			_mark_input_handled()
		elif not _demo() and progress.replay_unlocked() and _replay_key_index(event) >= 0:
			_ask_to_replay(_replay_key_index(event))
			_mark_input_handled()
		return
	if _is_log_key(event) and shift_log != null and not shift_log.visible \
			and not _is_modal_ui_open() and not _run_complete:
		shift_log.configure(String(content.get("title", "")), _transcript, _log_headings())
		shift_log.open()
		if not shift_log.closed.is_connected(_sync_player_controls):
			shift_log.closed.connect(_sync_player_controls)
		_sync_player_controls()
		_mark_input_handled()
		return
	# Only on the sign-off card and the demo's end card. B is ui_cancel on a
	# pad but goes to the title, not the pause menu (QA, 21/10).
	if (_sign_off_up or _demo_end_up) and _is_pad_return_to_title(event):
		_return_to_title_from_sign_off()
		_mark_input_handled()
		return
	# Escape belongs to whatever is open: the dialogue and the board both consume
	# it before this runs. It only means "pause" when nothing is in the way.
	if (event.is_action_pressed("ui_cancel") or _is_portal_pause_key(event)) and pause_menu != null \
			and not pause_menu.visible and not _is_modal_ui_open():
		_save_where_standing()
		pause_menu.progress_code = progress_code()
		pause_menu.completion_code = stored_completion_code()
		pause_menu.open()
		_set_paused(true)
		_sync_player_controls()
		_mark_input_handled()
		return
	# Only on the sign-off card and the demo's end card. Everything before the
	# sign-off - the closing card, the filed conclusions, the decision - is
	# still the run. On the demo card the first R or pad BACK only warns; the
	# second erases the run. The sign-off's R still starts a new game at once.
	if (_sign_off_up or _demo_end_up) and (_is_restart_key(event) or _is_pad_restart(event)):
		if _demo_end_up and not _sign_off_up:
			# The row is hidden while the card is still arriving. A press then
			# must not warn and must not erase: the player has not seen it.
			if dialogue == null or not dialogue.has_method("ceremony_keys_shown") \
					or not dialogue.ceremony_keys_shown():
				_mark_input_handled()
				return
			if not _demo_end_warned:
				_demo_end_warned = true
				if dialogue.has_method("set_ceremony_keys"):
					dialogue.set_ceremony_keys(tr(NEW_GAME_CONFIRM_KEYS), true)
				UiMotion.cue(self, "res://assets/audio/ui_arm.wav", -8.0)
				_mark_input_handled()
				return
		_restart_run()
		_mark_input_handled()
		return
	if _sign_off_up and not _demo() and progress.replay_unlocked() and _replay_key_index(event) >= 0:
		_request_replay(_replay_key_index(event))
		_mark_input_handled()
		return
	if board_ui == null:
		return
	if not event.is_action_pressed("open_board"):
		return
	if not _can_toggle_board():
		_mark_input_handled()
		return
	board_ui.visible = not board_ui.visible
	if board_ui.visible:
		if board_ui.has_method("focus_tab"):
			board_ui.focus_tab(board_open_focus())
		UiMotion.pop(board_ui)
	else:
		UiMotion.closed(self)
	_sync_player_controls()
	_mark_input_handled()


## E at a target. When nothing here takes the press - blocked, closed or
## spent - the room answers instead of the silence it used to give (R3-05):
## the reach is called off, the bracket knocks and dulls, and the refusal
## sounds. A press while a commit question is already standing is not a
## refusal: the question has the controls, and the request keeps it.
func _on_interaction_requested(target_id: String) -> void:
	if interaction.request_target(target_id, chapter.flags):
		_sync_focus_rect()
		return
	if not interaction.pending_id.is_empty():
		_sync_focus_rect()
		return
	if player != null and player.has_method("cancel_reach"):
		player.cancel_reach()
	if _target_marker != null and is_instance_valid(_target_marker) and _target_marker.has_method("refuse"):
		_target_marker.refuse()
	UiMotion.cue(self, "res://assets/audio/ui_refuse.wav", -8.0)
	_sync_focus_rect()


## The first step, told once to a first walk that has spent nothing; see
## FIRST_STEP_HINT.
func _maybe_first_step_hint() -> void:
	if SettingsService.opening_trial():
		return
	if _first_step_hint_shown or chapter == null or content.is_empty():
		return
	if chapter_paths.find(chapter_path) > 0 or chapter.action_count > 0:
		return
	if progress != null and progress.replay_unlocked():
		return
	if _is_modal_ui_open() or not _focused_target.is_empty():
		if is_inside_tree():
			UiMotion.beat(self, FIRST_STEP_RETRY_S).timeout.connect(_maybe_first_step_hint)
		return
	var step := _first_step_line_text()
	if step.is_empty():
		return
	_first_step_hint_shown = true
	# In the device's own keys - the template before the name goes in, so a
	# fitting called C-17 keeps its C (review, build 69 round 1).
	_first_step_hint_text = step
	_first_step_hint_until = Time.get_ticks_msec() + FIRST_STEP_HINT_MS
	_refresh_target_prompt()
	if is_inside_tree():
		UiMotion.beat(self, FIRST_STEP_HINT_MS / 1000.0 + 0.05).timeout.connect(_refresh_target_prompt)


## E with nothing in reach: the line and the refusal's own sound, the way a
## shut fitting answers - never silence.
func _on_interaction_missed() -> void:
	if _is_modal_ui_open():
		return
	_miss_touching = player != null and is_instance_valid(player) \
			and player.has_method("touching_solid") and player.touching_solid()
	_miss_hint_until = Time.get_ticks_msec() + MISS_HINT_MS
	_refresh_target_prompt()
	UiMotion.cue(self, "res://assets/audio/ui_refuse.wav", -8.0)
	if is_inside_tree():
		UiMotion.beat(self, MISS_HINT_MS / 1000.0 + 0.05).timeout.connect(_refresh_target_prompt)


func _on_confirmation_requested(interaction_data: Dictionary) -> void:
	if dialogue != null and dialogue.has_method("present_confirmation"):
		# The question shows what it costs: the shift's spend so far and its
		# budget, drawn as the HUD's gauge with the pip this would spend.
		var priced := interaction_data.duplicate()
		priced["spent"] = chapter.action_count
		priced["budget"] = chapter.action_budget
		# The tab is the confirmation's first words: "COMMIT · ONE OF TWO".
		if is_side_scene(interaction_data):
			priced["confirmation"] = String(priced.get("confirmation", "")).replace(
				tr("COMMIT"), tr("COMMIT") + tr(ONE_OF_TWO))
		dialogue.present_confirmation(priced)
	_sync_player_controls()


func _on_free_text_requested(text: String) -> void:
	_log_line("SHIFT LOG", text)
	# A free read is in the shift log; it reached disk only with the next
	# commit, if one came (QA, 21/10).
	_save_progress_now("free read")
	if dialogue != null and dialogue.has_method("present"):
		dialogue.present("SHIFT LOG", text)
	_sync_player_controls()


func _on_interaction_confirmed() -> void:
	var result = interaction.confirm()
	if result == null:
		_sync_player_controls()
		return
	var event: Dictionary = commit_interaction(result)
	if String(event.get("error", "")).is_empty():
		var next_dialogue: Dictionary = _post_commit_dialogue(event)
		if (
			not next_dialogue.is_empty()
			and dialogue != null
			and dialogue.has_method("present")
		):
			# Presented directly rather than queued, so it logs for itself -
			# and held for the beat: the stamp, the ring, the pip and the
			# light answer first (R3-08).
			_log_line(
				String(next_dialogue.get("speaker", "")), String(next_dialogue.get("body", ""))
			)
			# The commit saved before this line was written; a reload lost it -
			# Mara's interview, the line that clears her, among them (QA, 21/10).
			_save_progress_now("commit log")
			_present_after_beat(
				String(next_dialogue.get("speaker", "")), String(next_dialogue.get("body", "")), COMMIT_BEAT_S
			)
	_sync_player_controls()


## A line held unseen for `hold` seconds before it arrives (the panel's
## present_held, live tree only); a panel without it presents at once.
func _present_after_beat(speaker: String, body: String, hold: float) -> void:
	if dialogue.has_method("present_held"):
		dialogue.present_held(speaker, body, hold)
	else:
		dialogue.present(speaker, body)


func _on_dialogue_cancelled() -> void:
	interaction.cancel()
	_sync_player_controls()


## `accent` (any alpha > 0) presents the card as a ceremony in that colour.
func _queue_dialogue(speaker: String, body: String, accent := Color(0, 0, 0, 0)) -> void:
	if body.is_empty():
		return
	_log_line(speaker, body)
	_dialogue_queue.append({"speaker": speaker, "body": body, "accent": accent})


## The shift log's memory. Confirmation prompts are deliberately not logged -
## they are questions, not record - and a line identical to the last one is
## dropped, because the closing card re-presents itself to hold the screen and
## must not fill the log doing it.
func _log_line(speaker: String, body: String) -> void:
	if body.is_empty():
		return
	if not _transcript.is_empty():
		var last: Dictionary = _transcript[_transcript.size() - 1]
		if String(last.get("speaker", "")) == speaker and String(last.get("body", "")) == body:
			return
	_transcript.append({"speaker": speaker, "body": body})
	while _transcript.size() > TRANSCRIPT_LIMIT:
		_transcript.pop_front()


func _present_next_queued() -> bool:
	if _dialogue_queue.is_empty():
		return false
	var next: Dictionary = _dialogue_queue.pop_front()
	if dialogue == null or not dialogue.has_method("present"):
		return false
	_sign_off_up = false
	_demo_end_up = false
	var accent: Color = next.get("accent", Color(0, 0, 0, 0))
	if not _ending.is_empty() and dialogue.has_method("present_ceremony"):
		dialogue.present_ceremony(
			String(next.get("speaker", "")), String(next.get("body", "")), _ending_accent()
		)
	elif accent.a > 0.0 and dialogue.has_method("present_ceremony"):
		dialogue.present_ceremony(String(next.get("speaker", "")), String(next.get("body", "")), accent)
	else:
		dialogue.present(String(next.get("speaker", "")), String(next.get("body", "")))
	_sync_player_controls()
	return true


func _on_dialogue_dismissed() -> void:
	# Whatever went down, the sign-off is no longer up (it comes back below
	# if it was, and says so again). The card's code goes with it.
	_card_form_code = ""
	_sign_off_up = false
	_demo_end_up = false
	if _present_next_queued():
		return
	_offer_controls()
	_glance_at_first_step()
	# The recovery banner has no control of its own; clearing the briefing clears it.
	if recovery_notice != null and recovery_notice.visible:
		recovery_notice.hide()
	if chapter.is_prototype_complete():
		# Dismissing the closing card either starts the next shift or, when this was
		# the last chapter, walks the player out of the run: the conclusions they
		# filed, then the one decision the game asks them to make, then its result.
		# A demo has no next shift and does not walk out into a decision, so
		# advance fails and the same card is shown again, with the same code.
		if _chapter_end_shown and advance_to_next_chapter():
			_chapter_end_shown = false
			return
		if _chapter_end_shown and _run_complete:
			if not _ending_offered:
				_offer_final_choice()
				return
			if not _ending.is_empty():
				_present_ending_close()
				return
		_chapter_end_shown = true
		_present_chapter_end()
		return
	_sync_player_controls()


func _present_chapter_end() -> void:
	# The demo stops on shift one's card. No walk-out, no decision, and no
	# load of a later shift.
	if _demo():
		if chapter_paths.find(chapter_path) == 0:
			_present_demo_end()
		else:
			_clear_payoff_and_save(false)
		return
	var code_before: String = _shift_one_code
	var closing: Dictionary = content.get("chapter_end", {})
	var body := String(closing.get("body", tr("Your report is filed.")))
	var code_lines: String = ""
	if next_chapter_path().is_empty():
		_run_complete = true
		_queue_synthesis_cards(closing)
	else:
		code_lines = _shift_one_code_lines()
		body += code_lines
		body += "\n\n" + InputGlyphs.line(String(
			closing.get("continue_line", tr("Press ENTER to begin the next shift."))
		))
	# Payoff is over. Retire it on disk before the closing line is logged,
	# and keep a shift-one code minted for this filing.
	_clear_payoff_and_save(_shift_one_code != code_before)
	_log_line(String(closing.get("title", tr("END OF SHIFT"))), body)
	# A shift ends the way the run does, smaller: the frame draws back to the
	# whole room and the closing card takes the screen in the shift's amber.
	_withdraw_camera()
	if dialogue != null and dialogue.has_method("present_ceremony"):
		dialogue.present_ceremony(String(closing.get("title", tr("END OF SHIFT"))), body, SHIFT_END_ACCENT)
	elif dialogue != null and dialogue.has_method("present"):
		dialogue.present(String(closing.get("title", tr("END OF SHIFT"))), body)
	if not code_lines.is_empty() and dialogue != null and dialogue.has_method("hold_dismissal"):
		dialogue.hold_dismissal(CODE_CARD_HOLD_MS)
	if not code_lines.is_empty():
		_card_form_code = _shift_one_code
		if dialogue != null and dialogue.has_method("set_form_pair"):
			dialogue.set_form_pair(tr(FORM_KEY))
	_sync_player_controls()


## Shift one's closing card, held. The demo has nowhere to go next, so the
## card stays, and a kept code is shown again rather than minted again.
func _present_demo_end() -> void:
	var closing: Dictionary = content.get("chapter_end", {})
	var title := String(closing.get("title", tr("END OF SHIFT")))
	var body := String(closing.get("body", tr("Your report is filed.")))
	var code := _demo_shift_one_code()
	body += "\n\n" + tr(DEMO_END_LINE)
	# The code on a line of its own, under the end card's own name for it: the
	# panel draws that line large (DialoguePanel.CODE_SIZE).
	body += "\n\n" + (tr(SHIFT_ONE_CODE_LINE) % "").strip_edges()
	body += "\n" + code
	_demo_send_line = _form_send_line()
	body += "\n\n" + _demo_send_line
	# The demo's code stays in progress.json. This write only retires the payoff.
	_clear_payoff_and_save(false)
	_log_line(title, body)
	_withdraw_camera()
	_demo_end_warned = false
	_demo_end_up = true
	# The send line's key is drawn as a keycap, like the key row's (T16 N3).
	if dialogue != null and "lead_key_line" in dialogue:
		dialogue.lead_key_line = _demo_send_line
	if dialogue != null and dialogue.has_method("present_ceremony"):
		dialogue.present_ceremony(title, body, SHIFT_END_ACCENT, tr(NEW_GAME_KEYS), true)
	elif dialogue != null and dialogue.has_method("present"):
		dialogue.present(title, body)
	if dialogue != null and dialogue.has_method("hold_dismissal"):
		dialogue.hold_dismissal(CODE_CARD_HOLD_MS)
	_card_form_code = code
	if dialogue != null and dialogue.has_method("set_form_pair"):
		dialogue.set_form_pair(tr(FORM_KEY))
	_sync_player_controls()


## The device changed (input_device_watch calls the group): the demo end
## card's send line follows it. Once a blocked tab has put "note it down"
## in its place there is nothing to swap, and that line stays (T13).
func refresh_glyphs() -> void:
	if not _demo_end_up or dialogue == null or not dialogue.has_method("swap_body_line"):
		return
	var now := _form_send_line()
	if now == _demo_send_line:
		return
	if String(dialogue.body_label.text).split("\n").has(_demo_send_line):
		if "lead_key_line" in dialogue:
			dialogue.lead_key_line = now
		dialogue.swap_body_line(_demo_send_line, now)
		_demo_send_line = now


## The send line in the device's words: its leading O is pad Y. Only that
## first key is swapped; InputGlyphs.line() leaves O alone on purpose.
## Every language keeps the ASCII O (check_translations guards key letters).
func _form_send_line() -> String:
	var line := tr(FORM_SEND_LINE)
	if InputGlyphs.pad and line.begins_with("O "):
		return InputGlyphs.key("O") + line.substr(1)
	return line


## Shift one's closing card carries the code the studio counts players by,
## and the second press used to dismiss it before that code could be read.
## The card stays up this long once its words are all out.
const CODE_CARD_HOLD_MS := 1500
const SHIFT_ONE_CODE_LINE := "SHIFT ONE CODE: %s"  # i18n
const SHIFT_ONE_CODE_HINT := "Shift two is next. Note this code down, then type it into the feedback form on the game's page."  # i18n
const DEMO_END_LINE := "Shift one is done. This demo covers only shift one, the first of the game's three shifts."  # i18n
const DEMO_LATER_SAVE_NOTE := "This demo plays shift one only. Your record from a later shift stays saved. NEW GAME erases it."  # i18n
var _shift_one_code := ""


## Shift one's closing card carries a code of its own (build 67, teardown 85
## fault 10): a full run takes about an hour, and a tester who stops after
## shift one should still have something to note down. FS1, not FRG: the beta's
## gate counts full runs only, and the checker counts the two apart. "" on
## any other shift's card, and on a store build, which may not point at
## the form.
func _shift_one_code_lines() -> String:
	if SettingsService.store_build():
		return ""
	if chapter_paths.find(chapter_path) != 0:
		return ""
	# A player with a finished run on record already has a full-run code.
	if progress != null and progress.replay_unlocked():
		return ""
	if _shift_one_code.is_empty():
		var chapter_id := String(content.get("id", ""))
		var report_index := -1
		var canonical := false
		for pillar in pillars:
			if typeof(pillar) != TYPE_DICTIONARY or String((pillar as Dictionary).get("chapter_id", "")) != chapter_id:
				continue
			canonical = bool((pillar as Dictionary).get("is_canonical", false))
			var reports: Array = content.get("reports", [])
			for i in reports.size():
				if typeof(reports[i]) == TYPE_DICTIONARY \
						and String((reports[i] as Dictionary).get("id", "")) == String((pillar as Dictionary).get("hypothesis", "")):
					report_index = i
			break
		_shift_one_code = CompletionCode.encode_shift_one(
			report_index,
			canonical,
			_refused_pins,
			settings.language() if settings.has_language() else SettingsService.SOURCE_LANGUAGE,
			InputGlyphs.pad,
			randi() & 0x3FFF,
		)
	return "\n\n" + tr(SHIFT_ONE_CODE_LINE) % _shift_one_code + "\n" + tr(SHIFT_ONE_CODE_HINT)


## The demo's FS1. A kept code is the one already filed, including after a
## reload and CONTINUE; otherwise one is minted and kept.
func _demo_shift_one_code() -> String:
	if progress != null and progress.has_method("shift_one_code"):
		var kept := String(progress.shift_one_code())
		if not kept.is_empty():
			_shift_one_code = kept
			# Kept, but its write was refused (at filing): try again now, and
			# tell the player if the store still says no (T13).
			if progress.has_method("unsaved") and bool(progress.unsaved()):
				_tell_save_failed(progress.save_progress())
			return kept
	var code := _mint_shift_one_code()
	_shift_one_code = code
	if progress != null and progress.has_method("record_shift_one_code"):
		var written: Variant = progress.record_shift_one_code(code)
		if typeof(written) == TYPE_DICTIONARY and not bool((written as Dictionary).get("ok", false)):
			push_warning("shift-one code not written: %s" % str((written as Dictionary).get("error", "unknown")))
			_tell_save_failed(written)
	return code


## Same fields as _shift_one_code_lines(): the filing on this shift, the
## language, the pad, and a fresh salt.
func _mint_shift_one_code() -> String:
	var chapter_id := String(content.get("id", ""))
	var report_index := -1
	var canonical := false
	for pillar in pillars:
		if typeof(pillar) != TYPE_DICTIONARY or String((pillar as Dictionary).get("chapter_id", "")) != chapter_id:
			continue
		canonical = bool((pillar as Dictionary).get("is_canonical", false))
		var reports: Array = content.get("reports", [])
		for i in reports.size():
			if typeof(reports[i]) == TYPE_DICTIONARY \
					and String((reports[i] as Dictionary).get("id", "")) == String((pillar as Dictionary).get("hypothesis", "")):
				report_index = i
		break
	return CompletionCode.encode_shift_one(
		report_index,
		canonical,
		_refused_pins,
		settings.language() if settings.has_language() else SettingsService.SOURCE_LANGUAGE,
		InputGlyphs.pad,
		randi() & 0x3FFF,
	)


## The code on the pause menu and the title's SETTINGS: furthest milestone
## and the shift open now. "" when there is no progress record to read, and
## on a store build, which may not point at the form.
func progress_code() -> String:
	if SettingsService.store_build():
		return ""
	if progress == null or not progress.has_method("furthest_milestone") \
			or not progress.has_method("code_salt"):
		return ""
	var lang := SettingsService.SOURCE_LANGUAGE
	if settings != null and settings.has_language():
		lang = settings.language()
	return CompletionCode.encode_progress(
		int(progress.furthest_milestone()),
		chapter_paths.find(chapter_path),
		lang,
		InputGlyphs.pad,
		int(progress.code_salt()),
	)


## The FRG code kept with progress, for the pause menu and the title's
## SETTINGS. A store build may not point at the form, and with no
## progress record there is nothing to show.
func stored_completion_code() -> String:
	if SettingsService.store_build():
		return ""
	if progress == null or not progress.has_method("completion_code"):
		return ""
	var full := String(progress.completion_code())
	if not full.is_empty():
		return full
	if _demo() and progress.has_method("last_shift_one_code"):
		return String(progress.last_shift_one_code())
	return ""


func _record_milestone(value: int) -> void:
	if progress == null or not progress.has_method("record_milestone"):
		return
	progress.record_milestone(value)
	achievements.note_milestone(value)
	# Web demo only, once per page load, off until a site code is set.
	MilestonePing.note(value)


## Shift one, once its opening lines are done and the player can move.
## A continue that skipped those lines records it when the controls come on.
## Not while the title or the language picker is up, and not on the boot
## sync that runs before either of them is shown.
func _maybe_record_began() -> void:
	if not _shift_opened:
		return
	if language_picker_open():
		return
	if title_screen != null and title_screen.visible:
		return
	if chapter_paths.find(chapter_path) != 0:
		return
	if player == null or not ("controls_enabled" in player) or not bool(player.controls_enabled):
		return
	if not _dialogue_queue.is_empty():
		return
	if dialogue != null and dialogue.visible:
		return
	_record_milestone(ProgressService.BEGAN)
	if _demo():
		_shift_one_clock_on = true


func _record_filed_shift(shift_index: int) -> void:
	if shift_index < 0 or shift_index > 2:
		return
	_record_milestone(ProgressService.SHIFT1_FILED + shift_index)


## What the player concluded, in their own filed words - one shift per card.
## Deliberately does not say whether any of it was right: the design resolves
## correctness only at a final synthesis this build does not reach.
##
## One card each rather than one list, because a filed conclusion is a whole
## paragraph and three of them stacked ran off the bottom of the panel - which
## reads exactly like not having filed them at all.
func _queue_synthesis_cards(closing: Dictionary) -> void:
	for index in pillars.size():
		var pillar: Dictionary = pillars[index]
		var label := _pillar_label(pillar)
		if label.is_empty():
			continue
		# Between the last shift's closing card and the final question the run
		# stays a ceremony: each filed conclusion takes the screen in steel, the
		# colour of a record, before the game asks what to do about them.
		_queue_dialogue(tr("ON FILE — %s") % _shift_name(index), label, RECORD_ACCENT)


## A filed conclusion in the words of the language read now. The pillar keeps
## the words it was filed in, so a player who switched language mid-run (the
## pause menu promises the story follows from the next shift) read their
## earlier ON FILE cards in the old one (QA, 21/10). The stored words stand
## in for a chapter or report the content no longer has.
func _pillar_label(pillar: Dictionary) -> String:
	var stored := String(pillar.get("label", ""))
	var chapter_id := String(pillar.get("chapter_id", ""))
	var hypothesis := String(pillar.get("hypothesis", ""))
	for path in chapter_paths:
		var loaded: Dictionary = ContentLoader.load_chapter(path, _story_locale())
		if not loaded.get("ok", false):
			continue
		var data: Dictionary = loaded["value"]
		if String(data.get("id", "")) != chapter_id:
			continue
		for report_def in data.get("reports", []):
			if typeof(report_def) == TYPE_DICTIONARY and String(report_def.get("id", "")) == hypothesis:
				return String(report_def.get("label", stored))
	return stored


## Everything the player filed is on screen; now the game asks what they mean
## to do about it. This is the only question the run ever puts to them.
func _offer_final_choice() -> void:
	_ending_offered = true
	_sign_off_up = false
	# The decision covers the screen; a board left open would sit under it,
	# unseen, and take ENTER (R3-02).
	if board_ui != null:
		board_ui.hide()
	if final_choice == null or endings.content.is_empty():
		# Nothing authored to offer. Close the run rather than stranding them.
		_present_ending_close()
		return
	# The decision has its own piece. The tension bed stands down and the
	# score comes back up: this moment is not an alarm, it is a question.
	if tension_bed != null:
		_stop_tension_fade()
		tension_bed.stop()
		tension_bed.stream = null
	if music_bed != null:
		music_bed.volume_db = 0.0
	_play_music("res://assets/audio/finale_music.ogg")
	# Read again in the language read now: loaded once at boot, the question
	# and the endings stayed in the language the run started in (QA, 21/10).
	endings.load_content(EndingResolver.CONTENT_PATH, _story_locale())
	final_choice.configure(endings.prompt(), endings.choices(pillars))
	final_choice.open()
	_sync_player_controls()


func _on_final_choice(choice_id: String) -> void:
	var resolved: Dictionary = endings.resolve(pillars, choice_id)
	if not resolved.get("ok", false):
		push_error("ending failed to resolve: %s" % str(resolved.get("error", "unknown")))
		_present_ending_close()
		return
	_ending = resolved
	_record_milestone(ProgressService.ENDING)
	if board_ui != null:
		board_ui.hide()
	_withdraw_camera()
	# The run is on the record the moment it resolves - found endings and the
	# right to replay must survive whatever the player does next.
	progress.record_ending(String(resolved.get("id", "")), pillars)
	achievements.note_ending(String(resolved.get("id", "")), progress.endings_seen())
	_make_completion_code()
	# And the checkpoint goes: a finished run has nothing to CONTINUE into. Left
	# on disk, the next launch offered shift three again, briefing and all,
	# and the decision a second time (R3-02).
	if saves != null and saves.has_method("clear_saves"):
		saves.clear_saves()
	var title := String(resolved.get("title", tr("END OF RUN")))
	for card in resolved.get("cards", []):
		_queue_dialogue(title, String(card))
	_present_next_queued()
	_sync_player_controls()


## Made once, when the run resolves, and kept with progress in the same
## breath: a reload during the ending cards must still show the string the
## last card already showed. The salt is random, so a second pass must not
## encode again.
func _make_completion_code() -> void:
	# A store build (portal, Epic, the sold Windows Full) has no form to send a
	# code to: none is minted and none reaches progress.json, where a beta
	# build opened on the same profile would show it (T26).
	if SettingsService.store_build():
		return
	if _completion_code.is_empty() and not _ending.is_empty():
		var true_count := 0
		for pillar in pillars:
			if typeof(pillar) == TYPE_DICTIONARY and bool((pillar as Dictionary).get("is_canonical", false)):
				true_count += 1
		_completion_code = CompletionCode.encode(
			# CompletionCode.ENDINGS holds doors, not ending ids.
			String(_ending.get("choice", _ending.get("id", ""))),
			true_count,
			_refused_pins,
			# No language chosen reads as the source language.
			settings.language() if settings.has_language() else SettingsService.SOURCE_LANGUAGE,
			InputGlyphs.pad,
			randi() & 0x3FFF,
		)
	if not _completion_code.is_empty() and progress != null and progress.has_method("record_completion_code"):
		progress.record_completion_code(_completion_code)


## The last card of the run: the sign-off. Its ways out are its key row, it
## holds against ENTER and ESC once its words are out (no re-present, no
## retype), and if something does take it down it comes back, so the ending
## never drops the player into a silent room.
func _present_ending_close() -> void:
	var closing: Dictionary = content.get("chapter_end", {})
	var body := String(closing.get(
		"final_line", tr("The shift record closes.")
	))
	if not _ending.is_empty():
		body = _closing_line()
		_make_completion_code()
		if not SettingsService.store_build():
			body += "\n\n" + tr(COMPLETION_CODE_LINE) % _completion_code
			body += "\n" + tr(COMPLETION_CODE_HINT)
			body += "\n" + tr(FOLLOW_LINE)
			body += "\n" + STUDIO_LINKS
	var keys := tr(NEW_GAME_KEYS)
	if progress.replay_unlocked() and not chapter_paths.is_empty():
		if InputGlyphs.pad:
			body += "\n\n" + tr(PAD_REPLAY_PROMPT)
		else:
			var digits: Array[String] = []
			for index in chapter_paths.size():
				digits.append(str(index + 1))
			keys += " · " + tr(REPLAY_KEYS) % "/".join(digits)
	_sign_off_up = true
	if dialogue != null and dialogue.has_method("present_ceremony"):
		dialogue.present_ceremony(SIGN_OFF_TITLE, body, _ending_accent(), keys, true)
	elif dialogue != null and dialogue.has_method("present"):
		dialogue.present(SIGN_OFF_TITLE, body)
	# The body carries the code only outside a store build. On a pad the pair
	# reads Y (B108). A browser may not count a pad press as the player's own
	# action and block the tab; the row then says so, and O or a click works.
	if not SettingsService.store_build() and not _completion_code.is_empty():
		_card_form_code = _completion_code
		if dialogue != null and dialogue.has_method("set_form_pair"):
			dialogue.set_form_pair(tr(FORM_KEY))
	_sync_player_controls()


## A fresh run's first shift, once the briefing is read: the keys, along the
## bottom, for a while. Not for a player who is continuing a record.
func _offer_controls() -> void:
	if _controls_offered or not is_inside_tree() or chapter == null:
		return
	if chapter_paths.find(chapter_path) > 0 or chapter.action_count > 0:
		return
	if dialogue != null and dialogue.visible:
		return
	_controls_offered = true
	if hud != null and hud.has_method("show_controls"):
		hud.show_controls(CONTROLS_STRIP_S)
	UiMotion.beat(self, FIRST_STEP_HINT_S).timeout.connect(_maybe_first_step_hint)


## Seconds the first-step glance rests on the step.
const FIRST_STEP_GLANCE := 1.0
## Every room is 640x360 world pixels: a saved stand outside it is not used.
const STAND_BOUNDS := Rect2(0, 0, 640, 360)
var _first_step_glanced := false


## A fresh run's first shift, once the briefing is read: the camera looks at
## the first step - where the edge arrow points - for a moment, then comes
## back (teardown 85, fault 4: seal C-17 sat off screen and strangers
## wandered for minutes). Once a session; not for a player continuing a
## record. Presentation only, like the establishing shot.
func _glance_at_first_step() -> void:
	# No is_inside_tree() gate: a glance only sets the camera's aim, which is
	# safe off the tree, and the headless harness boots Main off it.
	if _first_step_glanced or not chapter_cards or chapter == null:
		return
	if chapter_paths.find(chapter_path) > 0 or chapter.action_count > 0:
		return
	# A player who has played a run to its end knows the room: the glance is
	# for the first time (a new game reloads Main, so the flag alone forgets).
	if progress != null and progress.replay_unlocked():
		return
	if dialogue != null and dialogue.visible:
		return
	if _objective_pointer == null or not is_instance_valid(_objective_pointer):
		return
	var at: Vector2 = _objective_pointer.target_world
	if at == Vector2.INF:
		return
	var camera := _room_camera()
	if camera == null or not camera.has_method("glance"):
		return
	_first_step_glanced = true
	camera.glance(at, FIRST_STEP_GLANCE)


## The run is over: the camera draws back to the whole room behind the
## ending's veil. Presentation only, like the establishing shot.
func _withdraw_camera() -> void:
	if not chapter_cards or not is_inside_tree():
		return
	var camera := _room_camera()
	if camera != null and camera.has_method("withdraw"):
		camera.withdraw(7.0)


## A ceremony's colour rides its rule under the INK title, in the
## interface's tokens (round 3 polish: an off-token orange title read as
## "this cost you"). A shift's closing card: steel, neither verdict - amber
## is the cost's alone.
const SHIFT_END_ACCENT := UiPalette.HEAD
## A filed conclusion, read back at the end of the run: steel, a record.
const RECORD_ACCENT := UiPalette.HEAD


## Verdict colour: the one good ending closes in the done green; every other
## one in the rust of what was lost.
func _ending_accent() -> Color:
	if bool(_ending.get("is_good", false)):
		return UiPalette.OK
	return UiPalette.DANGER


## How the run is summed up. No shift ever says whether its conclusion held;
## after the run they are told how many did and, when one did not, the first
## shift where the record broke (P7) - enough to know where the next run
## starts, not what to file there.
func _closing_line() -> String:
	return closing_text(int(_ending.get("canonical_count", 0)), int(_ending.get("pillar_count", 0)), pillars)


## The sign-off's words for `right` of `filed` conclusions held,
## `filed_pillars` in shift order. Static so the text-fit test measures the very line shown.
static func closing_text(right: int, filed: int, filed_pillars: Array) -> String:
	if filed <= 0:
		return _t("The shift record closes.")
	var line := _t("Of the %d conclusions you filed, %d held.") % [filed, right]
	if right < filed:
		for index in filed_pillars.size():
			if typeof(filed_pillars[index]) == TYPE_DICTIONARY \
					and not bool((filed_pillars[index] as Dictionary).get("is_canonical", false)):
				line += _t(" The first that did not hold: %s.") % _shift_name(index)
				break
	return line


static func _shift_name(index: int) -> String:
	if index >= 0 and index < SHIFT_NAMES.size():
		return _t(SHIFT_NAMES[index])
	return _t("SHIFT %d") % (index + 1)


## tr() for the static helpers, which have no object to ask.
static func _t(message: String) -> String:
	return String(TranslationServer.translate(message))


func advance_to_next_chapter() -> bool:
	# The demo never loads shift two or three, though their files still ship in its pack.
	if _demo():
		return false
	var next_path := next_chapter_path()
	if next_path.is_empty():
		return false
	var loaded: Dictionary = ContentLoader.load_chapter(next_path, _story_locale())
	if not loaded.get("ok", false):
		push_error(String(loaded.get("error", "next chapter failed to load")))
		return false
	chapter_path = next_path
	content = loaded["value"]
	_transcript = []
	_apply_chapter_music()
	_spawn_room()
	var budget := int(content.get("action_budget", 0))
	chapter.configure(content["thresholds"], budget)
	_sync_tension_bed()
	evidence.configure(content["clues"])
	board.configure(content["board"])
	report.configure(content["reports"])
	interaction.configure(content["interactions"])
	if hud != null and hud.has_method("configure"):
		hud.configure(budget, content.get("thresholds", []))
	if board_ui != null and board_ui.has_method("configure"):
		board_ui.configure(board, content["board"], evidence, content["clues"])
	_board_card_slot = ""
	_board_file_offered = false
	_report_ready_sounded = false
	if report_ui != null and report_ui.has_method("configure"):
		report_ui.configure(content["reports"], content["clues"])
	_share_central_question()
	saves.configure_chapter(
		String(content.get("id", "")), budget, content.get("thresholds", [])
	)
	var start_save: Dictionary = saves.save_chapter_start(make_snapshot())
	if not start_save.get("ok", false):
		push_error("chapter_start save failed: %s" % str(start_save.get("error", "unknown")))
		_tell_save_failed(start_save)
	# The live checkpoint has to move to the new chapter as well, not just the
	# chapter-start copy. Resuming reads the live one first, so without this a
	# player who closes the tab in the gap between finishing a shift and taking
	# their first action in the next one comes back to the shift they already
	# finished - which is exactly where people stop playing.
	var carry_save: Dictionary = saves.save_stable(make_snapshot())
	# The receipt waits for the chapter card to lift (_present_briefing).
	_toast_pending = tr("PROGRESS SAVED")
	if not carry_save.get("ok", false):
		push_error("chapter carry save failed: %s" % str(carry_save.get("error", "unknown")))
		_tell_save_failed(carry_save)
	_refresh_hud_from_state()
	# The last shift's last cue caption would otherwise still be fading out
	# over the new deck.
	_on_caption_requested("")
	if board_ui != null:
		board_ui.hide()
	if report_ui != null:
		report_ui.hide()
	_present_briefing()
	return true


func _post_commit_dialogue(event: Dictionary) -> Dictionary:
	# Always returns the action's own text. When the same action fired a threshold
	# the NPC's reaction is already queued behind this, so the player reads what
	# they did and then what it cost.
	return {"speaker": "SHIFT LOG", "body": String(event.get("text", ""))}


## The stamp itself is TimeAdvanceCue (commit.wav, _on_audio_committed): one
## sound at a commit, thresholds included (R3-08).
func _on_committed(event: Dictionary) -> void:
	if hud != null and hud.has_method("show_committed"):
		hud.show_committed(event)
	_refresh_duty_panel()
	_punch(2.0, 0.14)


## Decorative screen impact: the room container jolts and settles - sharp
## down, a plain ease back, no elastic overshoot (R3-08). Small for a
## commit, larger for a threshold. State never waits on it.
func _punch(strength: float, seconds: float) -> void:
	if room == null or not is_inside_tree():
		return
	_rumble(strength, seconds)
	if settings != null and settings.steady_camera():
		return
	# The camera rides inside the room, so moving the room moved nothing on
	# screen (and shifted the physics world under the player). The jolt goes
	# through the camera, which snaps it with the frame to half a world pixel,
	# so the shake moves in whole texels.
	var camera := _room_camera() as Camera2D
	if camera != null and "jolt" in camera:
		var jolt := camera.create_tween()
		var down := jolt.tween_property(camera, "jolt", Vector2(0, strength * 0.5), seconds * 0.3)
		down.set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		var back := jolt.tween_property(camera, "jolt", Vector2.ZERO, seconds * 0.7)
		back.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		return
	var tween := room.create_tween()
	tween.tween_property(room, "position", Vector2(0, strength), seconds * 0.3)\
		.set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tween.tween_property(room, "position", Vector2.ZERO, seconds * 0.7)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## On a pad the impact is felt too: a light buzz for a commit, a heavier
## thud for an alarm. Only while the player is actually holding a pad.
func _rumble(strength: float, seconds: float) -> void:
	if not InputGlyphs.pad:
		return
	var weak := clampf(strength * 0.12, 0.0, 1.0)
	var strong := clampf((strength - 2.0) * 0.18, 0.0, 1.0)
	for device in Input.get_connected_joypads():
		Input.start_joy_vibration(device, weak, strong, seconds + 0.05)


func _refresh_duty_panel() -> void:
	if hud != null and hud.has_method("show_duties"):
		# _on_committed refreshes after apply_interaction has recorded
		# submit_report, so the filing line ticks on that same pass.
		hud.show_duties(content.get("duties", []), chapter.flags, filing_ready(),
				"submit_report" in chapter.applied_interactions)
	_light_objectives()


## Whether the shift is far enough along to file: submit_report's own
## conditions - its chain of flags - or report_only. Not whether the board
## would take a conclusion; report_readiness decides that. The HUD's fourth
## duty line and the closed targets' pointer to the board ask here (R3-05).
func filing_ready() -> bool:
	if chapter.flags.has("report_only"):
		return true
	var report_content: Dictionary = _find_interaction("submit_report")
	if report_content.is_empty() or interaction == null:
		return false
	return interaction.conditions_met(report_content, chapter.flags)


## The room lights the work (studio review, LIGHT-02; R3-05): the warm hero
## pool goes to the step the player takes next - the first open duty's
## completing interaction when it is open, else the open step on the way to
## it (Mara, while the CCTV wants her first), and once every duty is ticked
## the way to the report. The other open duties' anchors get a dimmer pool,
## a done duty's drops low; a step with no fitting in the room (the report
## itself) lights nothing, so no pool is left on a finished fitting. Duties
## name no anchor, so each is traced through the interaction that completes
## it.
func _light_objectives() -> void:
	if room == null or room.get_child_count() == 0 or chapter == null:
		return
	var completers := {}
	for item in content.get("interactions", []):
		if typeof(item) != TYPE_DICTIONARY:
			continue
		for duty in item.get("complete_duties", []):
			completers[String(duty)] = item
	var goal: Dictionary = {}
	var open: Array = []
	var done: Array = []
	for entry in content.get("duties", []):
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var action: Dictionary = completers.get(String(entry.get("id", "")), {})
		var target := String(action.get("target", ""))
		if target == "":
			continue
		if chapter.flags.has(String(entry.get("complete_flag", ""))):
			done.append(target)
		else:
			open.append(target)
			if goal.is_empty():
				goal = action
	if goal.is_empty():
		goal = _find_interaction("submit_report")
	var current := _step_target(goal)
	_step_target_id = current
	_point_at(current)
	var lights: Node = room.get_child(0).get_node_or_null("AutoLights")
	if lights == null or not lights.has_method("set_objectives"):
		return
	open.erase(current)
	lights.set_objectives(current, open, done)


## Aims the edge arrow at the fitting `target_id` stands for ("" for none):
## the same step the room's warm light picks. The name shows only on the
## first listed shift's first walk; an unknown chapter gets no name plate.
func _point_at(target_id: String) -> void:
	var pointer: ObjectivePointer = _ensure_objective_pointer() as ObjectivePointer
	if pointer == null:
		return
	pointer.target_world = Vector2.INF if target_id.is_empty() else _anchor_position(target_id)
	pointer.label = ""
	if target_id.is_empty():
		return
	if chapter != null and chapter_paths.find(chapter_path) == 0 and chapter.action_count == 0 \
			and (progress == null or not progress.replay_unlocked()):
		pointer.label = _anchor_name(target_id)


## The HUD's edge arrow, made the first time it is wanted. Tests that hand
## Main a plain stub for the HUD get none.
func _ensure_objective_pointer() -> Node:
	if _objective_pointer != null and is_instance_valid(_objective_pointer):
		return _objective_pointer
	if not (hud is CanvasLayer):
		return null
	_objective_pointer = hud.get_node_or_null("ObjectivePointer")
	if _objective_pointer == null:
		_objective_pointer = ObjectivePointer.new()
		_objective_pointer.name = "ObjectivePointer"
		hud.add_child(_objective_pointer)
	_objective_pointer.steady = settings != null and settings.steady_camera()
	if settings != null:
		_objective_pointer.text_scale = settings.text_scale()
	return _objective_pointer


## The fitting the player works at next on the way to `action`: its own
## target when it is open, else its next step's; "" when there is no step,
## or the step has no anchor in the room (the report panel).
func _step_target(action: Dictionary) -> String:
	if action.is_empty() or interaction == null:
		return ""
	var step: Dictionary = action if interaction.conditions_met(action, chapter.flags) else _next_step(action)
	var target := String(step.get("target", ""))
	if target.is_empty() or _anchor_position(target) == Vector2.INF:
		return ""
	return target


func _on_caption_requested(text: String) -> void:
	if hud != null and hud.has_method("show_caption"):
		hud.show_caption(text)


func _on_threshold_changed(threshold_id: String) -> void:
	play_threshold_audio(threshold_id)
	# The room's own throb carries the alarm's colour (room_lighting); no
	# screen-wide flash over it (R3-08).
	_apply_room_alert()
	_punch(4.0, 0.3)
	if hud != null and hud.has_method("show_threshold"):
		hud.show_threshold(threshold_id)
	for threshold in content.get("thresholds", []):
		if typeof(threshold) != TYPE_DICTIONARY:
			continue
		if String(threshold.get("id", "")) != threshold_id:
			continue
		var threshold_caption := String(threshold.get("caption", ""))
		if threshold_caption.is_empty():
			threshold_caption = _caption_text(
				"alarm_state" if threshold_id == "alarm_state" else "lockdown_state"
			)
		presentation.caption_requested.emit(threshold_caption)
		if not _filing_commit:
			_queue_dialogue(
				String(threshold.get("npc_speaker", "MARA")),
				String(threshold.get("npc_line", ""))
			)
		_suppress_cue_captions = false
		_filing_commit = false
		return
	_suppress_cue_captions = false
	_filing_commit = false


## Where the shift just moved forward, the room answers: a ring off the
## object the player committed to, and a small push of the camera. The marker
## still stands on that object - stood down, since the commit's plate had
## the controls, but where it was - and the ring goes off it whether or not
## it shows. (A guard on the marker's visibility here silenced the ring, the
## kick and the light at every commit.) The filing from the report is the
## one commit that gets no pulse, and _on_audio_committed keeps it from
## here by its id: its ring used to land on whichever fitting was focused
## last (R3-08).
func _time_pulse() -> void:
	if _target_marker == null or not is_instance_valid(_target_marker):
		return
	var at: Vector2 = _target_marker.position.round()
	pulse_started.emit(at)
	if not is_inside_tree():
		return
	var ring := TimePulse.new()
	ring.position = at
	_target_marker.get_parent().add_child(ring)
	var camera := _room_camera()
	if camera != null and camera.has_method("punch"):
		var toward := Vector2.UP
		if player != null and is_instance_valid(player):
			toward = _target_marker.global_position - (player as Node2D).global_position
		camera.punch(toward)
	# And the room's light answers for two frames.
	var lights: Node = room.get_child(0).get_node_or_null("AutoLights") if room != null and room.get_child_count() > 0 else null
	if lights != null and lights.has_method("flash"):
		lights.flash()


## The commit's sound (TimeAdvanceCue plays commit.wav, every commit) and its
## ring. The filing is the one commit that answers otherwise: its heavy
## stamp comes from the report (commit_heavy) and its FILED mark from the
## report's canvas, and its marker is hidden under the panel anyway.
func _on_audio_committed(event: Dictionary) -> void:
	_suppress_cue_captions = not String(event.get("threshold_id", "")).is_empty()
	_filing_commit = String(event.get("interaction_id", "")) == "submit_report"
	if String(event.get("interaction_id", "")) != "submit_report":
		_play_cue(time_advance_cue)
		if bool(event.get("advances_time", false)):
			_time_pulse()
	var caption_key := cue_caption_key_for_committed(event)
	if not caption_key.is_empty():
		_show_caption_key(caption_key)


## The clue's cue and caption wait for its card (hud.evidence_shown): the
## stamp has the commit, the card has its own moment when the screen is the
## room's again. Whether that moment is kept quiet - the clue came with a
## threshold - is decided here, while the commit is known.
func _on_audio_clue_acquired(clue_id: String) -> void:
	_evidence_cue_quiet = _suppress_cue_captions
	_show_evidence_card(clue_id)


func _on_evidence_shown() -> void:
	var caption_key := cue_caption_key_for_clue_acquired(_evidence_cue_quiet)
	if caption_key.is_empty():
		return
	_play_cue(clue_cue)
	_show_caption_key(caption_key)


func _on_audio_report_ready() -> void:
	_play_cue(board_ready_cue)
	_show_caption_key("board_ready")


func cue_caption_key_for_committed(event: Dictionary) -> String:
	if not String(event.get("threshold_id", "")).is_empty():
		return ""
	return "time_advance"


func cue_caption_key_for_clue_acquired(suppress_cue_captions: bool) -> String:
	if suppress_cue_captions:
		return ""
	return "clue_acquired"


## An escalation is heard as its klaxon alone (founder, 21/10). The looping
## tension bed that used to start here - tension_low/high.ogg, a 55 Hz tone and
## rumble beating 1.35 and 1.9 times a second, with the score ducked to -60 dB
## under it - was the background "xinh xich" he heard after every alarm, the
## same drone he had the ambience beds removed for. The score plays on; the
## room's lights, the HUD and the caption carry the alarm. The bed node stays
## so that any stream left on it - a save from an older build, a tween in
## flight - is stopped wherever the tension state is set: boot, a new shift,
## a restore, a threshold firing live.
func _sync_tension_bed() -> void:
	_apply_room_alert()
	_sync_music_duck()
	if tension_bed == null:
		return
	_stop_tension_fade()
	tension_bed.stop()
	tension_bed.stream = null


## The room shows the shift's alarm state: none, the first threshold's
## colour, or lockdown. Called wherever the tension state is set - boot,
## advance, and a threshold firing live.
func _apply_room_alert() -> void:
	if room == null or room.get_child_count() == 0 or chapter == null:
		return
	var instance: Node = room.get_child(0)
	_apply_motion_setting()
	# The room's machinery hears it too: the bay's belt stops (R3-08).
	var life: Node = instance.get_node_or_null("RoomLife")
	if life != null and life.has_method("set_alert"):
		life.set_alert(chapter.triggered_thresholds.size())
	var lighting: Node = instance.get_node_or_null("AutoLights")
	if lighting == null or not lighting.has_method("set_alert"):
		return
	# Called once the room stands, so its duty pools are lit from the start.
	_light_objectives()
	var fired: Array = chapter.triggered_thresholds
	var color := UiPalette.COST
	if not fired.is_empty() and hud != null and hud.has_method("severity_color"):
		color = hud.severity_color(String(fired[fired.size() - 1]))
	lighting.set_alert(color, fired.size())


## The score keeps its full voice through every alarm: there is no bed under
## an escalation for it to yield to (see _sync_tension_bed). One owner, called
## from every path that changes the tension state, so a score left ducked by
## an older build comes back up.
func _sync_music_duck() -> void:
	if music_bed == null:
		return
	music_bed.volume_db = 0.0


func play_threshold_audio(threshold_id: String) -> void:
	# Audio only. The caption is the chapter's business and is emitted by
	# _on_threshold_changed - this used to announce "Bay C sealed" in every room.
	# The klaxon waits KLAXON_AFTER_S behind the commit's stamp (R3-08), in a
	# live tree; at once where there is none to wait in. A beat the pause
	# holds: the engine's default timer sounded it through a pause.
	# The klaxon is the whole of it (founder, 21/10): no looping bed follows.
	if _live():
		UiMotion.beat(self, KLAXON_AFTER_S).timeout.connect(_play_cue.bind(warning_cue))
	else:
		_play_cue(warning_cue)
	_sync_tension_bed()


## Ends any cross-fade still on the bed (none is started any more; kept for a
## tween left by an older code path) and resets its volume.
func _stop_tension_fade() -> void:
	if _tension_tween != null and _tension_tween.is_valid():
		_tension_tween.kill()
	_tension_tween = null
	if tension_bed != null:
		tension_bed.volume_db = 0.0


func _caption_text(key: String) -> String:
	if captions.has(key):
		return String(captions[key])
	var fallback := String(FALLBACK_CAPTIONS.get(key, ""))
	return tr(fallback) if not fallback.is_empty() else ""


## One banner for both kinds of bad news, worded for how bad it actually is.
func _show_recovery_notice(message: String) -> void:
	if recovery_notice == null:
		return
	var label := recovery_notice.get_node_or_null("Label") as Label
	if label != null:
		label.text = message
	recovery_notice.show()


func _show_caption_key(key: String) -> void:
	if hud != null and hud.has_method("show_caption"):
		hud.show_caption(_caption_text(key))


## Start a cue's player, and say so (cue_started). Playback needs a tree;
## the harness, which has none, hears the signal.
func _play_cue(player_node: AudioStreamPlayer) -> void:
	if player_node == null:
		return
	if player_node.is_inside_tree():
		player_node.play()
	cue_started.emit(String(player_node.name))


func _load_captions() -> Dictionary:
	if not FileAccess.file_exists(CAPTIONS_PATH):
		return FALLBACK_CAPTIONS.duplicate()
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(CAPTIONS_PATH))
	if parsed is Dictionary:
		ContentLoader.localise(parsed, CAPTIONS_PATH, _story_locale())
		return parsed
	return FALLBACK_CAPTIONS.duplicate()


## The language the story text is read in: the chosen one, English before a
## choice (and for the harness and the tools, which never choose).
func _story_locale() -> String:
	if settings == null or not settings.has_language():
		return SettingsService.SOURCE_LANGUAGE
	return settings.language()


## The chapter's score: named by the content, tolerated when absent, never
## restarted when unchanged.
func _apply_chapter_music() -> void:
	var path := String(content.get("music_audio", ""))
	_play_music(path)


func _play_music(path: String) -> void:
	if music_bed == null:
		return
	if path.is_empty() or not ResourceLoader.exists(path):
		return
	var stream: AudioStream = load(path)
	if stream == null:
		return
	_enable_stream_loop(stream)
	if music_bed.stream != stream:
		music_bed.stream = stream
		if music_bed.is_inside_tree():
			music_bed.play()
	elif music_bed.is_inside_tree() and not music_bed.playing:
		music_bed.play()


func _enable_stream_loop(stream: AudioStream) -> void:
	if stream == null:
		return
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true


## The harness drives _unhandled_input directly, where there is no viewport to
## tell. Matches how DialoguePanel guards the same call.
func _mark_input_handled() -> void:
	var viewport := get_viewport()
	if viewport != null:
		viewport.set_input_as_handled()


## Whether a timed beat can run: inside a live tree, not headless. Out of
## one every beat lands at once, so the harness sees what it always saw.
func _live() -> bool:
	return is_inside_tree() and DisplayServer.get_name() != "headless"


## The case board and the report panel cover the whole screen, and the HUD is
## a CanvasLayer above them - it printed the action counter straight through
## the board's title until this hid it.
func _sync_hud_visibility() -> void:
	_frame_dialogue()
	# A line of dialogue holds the edge arrow back; panels hide the whole HUD.
	if _objective_pointer != null and is_instance_valid(_objective_pointer):
		_objective_pointer.hold = dialogue != null and dialogue.visible
	# Tests substitute a plain stub for the HUD, and Main tolerates a missing
	# one everywhere else too.
	if hud == null or not ("visible" in hud):
		return
	var covered: bool = language_picker_open() or (pause_menu != null and pause_menu.visible) \
		or (final_choice != null and final_choice.visible) \
		or (shift_log != null and shift_log.visible) \
		or (board_ui != null and board_ui.visible) \
		or (report_ui != null and report_ui.visible) \
		or (title_screen != null and title_screen.visible) \
		or (dialogue != null and dialogue.has_method("is_ceremony") and dialogue.is_ceremony()) \
		or not _ending.is_empty()
	hud.visible = not covered
	if hud.has_method("set_lower_band_hidden"):
		var box_top := 360.0
		if dialogue != null and dialogue.has_method("box_top"):
			box_top = float(dialogue.box_top())
		hud.set_lower_band_hidden(dialogue != null and dialogue.visible, box_top)
	# What comes and goes (the evidence card) stands aside while anything
	# modal is up, and waits for the room (studio review, BUG-02).
	if hud.has_method("clear_transients"):
		if _is_modal_ui_open():
			hud.clear_transients()
		else:
			hud.restore_transients()


## The room camera lifts its frame while the dialogue panel holds the bottom
## of the screen, so whoever is talking stands above the panel, not behind it
## - as far as they need to, from the box's real top edge (R3-08).
func _frame_dialogue() -> void:
	var camera := _room_camera()
	if camera != null and "dialogue_open" in camera:
		# The ending's ceremony fills the screen; nothing to lift the frame over.
		# A commit's question sits on its own small plate below the player
		# (studio review, BUG-02): the frame stays where it is for that. A line
		# still held after a commit is not up yet.
		var open: bool = dialogue != null and dialogue.visible and _ending.is_empty() \
			and not bool(dialogue.get("awaiting_confirmation")) \
			and not (dialogue.has_method("is_holding") and dialogue.is_holding())
		if open and camera.has_method("frame_line"):
			var rows := 114.0
			if dialogue.has_method("box_top"):
				rows = 360.0 - float(dialogue.box_top())
			camera.frame_line(_line_subjects(), rows)
		camera.dialogue_open = open


## What the line on screen is about, besides the player, as world rects: the
## speaking cast member's sprite (NpcPresence's voice is the name their lines
## are presented under), else the focused fitting's frame.
func _line_subjects() -> Array:
	var rects: Array = []
	if room == null or room.get_child_count() == 0 or dialogue == null:
		return rects
	var instance: Node = room.get_child(0)
	var speaker := String(dialogue.line_speaker()) if dialogue.has_method("line_speaker") else ""
	if not speaker.is_empty():
		for child in instance.get_children():
			var sprite := child as AnimatedSprite2D
			if sprite == null:
				continue
			var presence: Node = sprite.get_node_or_null("Presence")
			if presence != null and "voice" in presence and String(presence.voice) == speaker:
				rects.append(_sprite_rect(sprite))
				return rects
	if not _focused_target.is_empty():
		var frame := _anchor_frame(_focused_target)
		if frame.has_area():
			rects.append(frame)
	return rects


## A cast sprite's footprint in the world: its frame at its scale about its
## position (the sheets are drawn centred).
func _sprite_rect(sprite: AnimatedSprite2D) -> Rect2:
	var size: Vector2 = NpcPresence.FRAME_SIZE
	if sprite.sprite_frames != null and sprite.sprite_frames.has_animation(sprite.animation) \
			and sprite.sprite_frames.get_frame_count(sprite.animation) > sprite.frame:
		var texture := sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
		if texture != null:
			size = texture.get_size()
	var scale := sprite.global_scale.abs()
	size *= scale
	var corner := sprite.global_position + sprite.offset * scale
	if sprite.centered:
		corner -= size / 2.0
	return Rect2(corner, size)


## SELECT on a pad: a new game, on the sign-off card alone (in the pause menu
## it resumes; R3-02). Not on the title - the menu's NEW GAME entry is there.
## NEW GAME on the title erases the record, so it asks twice (studio review,
## R2-10): the first ENTER or R arms it for three seconds and the entry says
## so in the danger rust; the second starts over. Moving disarms it.
func _ask_to_erase() -> void:
	if title_screen != null and title_screen.has_method("erase_armed") and not title_screen.erase_armed():
		title_screen.arm_erase()
		return
	_restart_run()


## A replay over a run in progress erases that run, so it asks twice on the
## title, like NEW GAME (QA, 21/10). With nothing in progress a digit goes at once.
func _ask_to_replay(chapter_index: int) -> void:
	if _had_save_at_boot and title_screen != null and title_screen.has_method("replay_armed"):
		if title_screen.replay_armed() == chapter_index:
			_request_replay(chapter_index)
			return
		if title_screen.has_method("arm_replay"):
			title_screen.arm_replay(chapter_index)
			return
	_request_replay(chapter_index)


func _return_to_title_from_sign_off() -> void:
	_set_paused(false)
	_sign_off_up = false
	_demo_end_up = false
	_returning_to_title = true
	if is_inside_tree():
		get_tree().reload_current_scene()


func _is_pad_return_to_title(event: InputEvent) -> bool:
	var button := event as InputEventJoypadButton
	return button != null and button.pressed and button.button_index == JOY_BUTTON_B


func _is_pad_restart(event: InputEvent) -> bool:
	var button := event as InputEventJoypadButton
	return button != null and button.pressed and button.button_index == JOY_BUTTON_BACK


## ESC leaves the portal's own full screen, so that build pauses on P.
func _is_portal_pause_key(event: InputEvent) -> bool:
	if not SettingsService.portal_build():
		return false
	var key := event as InputEventKey
	return key != null and key.pressed and not key.echo and key.keycode == KEY_P


## F11, or ALT+ENTER: the two keys players try for full screen.
func _is_display_key(event: InputEvent) -> bool:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return false
	return key.keycode == KEY_F11 or (key.keycode == KEY_ENTER and key.alt_pressed)


func _is_restart_key(event: InputEvent) -> bool:
	var key := event as InputEventKey
	return key != null and key.pressed and not key.echo and key.keycode == KEY_R


## Which shift a digit key names, or -1. KEY_1 upward, and the keypad's
## KP_1 upward like the decision's cards (final_choice._digit_of), one per
## registered chapter, so a fourth chapter gets its key by existing.
func _replay_key_index(event: InputEvent) -> int:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return -1
	for first in [KEY_1, KEY_KP_1]:
		var index := int(key.keycode) - int(first)
		if index >= 0 and index < chapter_paths.size():
			return index
	return -1


## Go back to a shift, keeping only what was filed before it. The request
## rides progress.json because the scene reload between here and the next
## boot forgets everything in memory.
func _request_replay(chapter_index: int) -> void:
	_set_paused(false)
	_sign_off_up = false
	_demo_end_up = false
	# This run's own record goes with the request: a conclusion corrected in
	# an unfinished replay must not revert to the last finished run's (R3-02).
	achievements.note_replay(chapter_index)
	progress.request_replay(chapter_index, pillars)
	if saves != null and saves.has_method("clear_saves"):
		saves.clear_saves()
	if is_inside_tree():
		get_tree().reload_current_scene()


func _is_log_key(event: InputEvent) -> bool:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and key.keycode == KEY_L:
		return true
	return event.is_action_pressed("shift_log")


func _is_modal_ui_open() -> bool:
	if language_picker_open():
		return true
	if intro_up():
		return true
	if opening_up():
		return true
	if _chapter_card_up:
		return true
	if pause_menu != null and pause_menu.visible:
		return true
	if final_choice != null and final_choice.visible:
		return true
	if shift_log != null and shift_log.visible:
		return true
	if title_screen != null and title_screen.visible:
		return true
	if dialogue != null and dialogue.visible:
		return true
	if board_ui != null and board_ui.visible:
		return true
	if report_ui != null and report_ui.visible:
		return true
	return false


## B opens the board over the room alone, and closes it from wherever it is
## open. One rule for every modal, present and future (R3-02: it checked two
## of them, and opened the board under the final choice, unseen, where it took
## ENTER for pin and unpin).
func _can_toggle_board() -> bool:
	if board_ui != null and board_ui.visible:
		return true
	return not _is_modal_ui_open()


## Spec 17.3: the chosen text size reaches every surface a player reads
## during play - the HUD, the dialogue, and the case board and the report,
## which lay themselves out at the words' size (their own fit logic,
## measured at every step by test_text_fits_panels).
func _apply_text_scale() -> void:
	var scale: float = settings.text_scale()
	if hud != null and hud.has_method("set_text_scale"):
		hud.set_text_scale(scale)
	if _objective_pointer != null and is_instance_valid(_objective_pointer):
		_objective_pointer.text_scale = scale
	if opening != null and is_instance_valid(opening) and "text_scale" in opening:
		opening.text_scale = scale
	if dialogue != null and dialogue.has_method("set_text_scale"):
		dialogue.set_text_scale(scale)
	if board_ui != null and board_ui.has_method("set_text_scale"):
		board_ui.set_text_scale(scale)
	if report_ui != null and report_ui.has_method("set_text_scale"):
		report_ui.set_text_scale(scale)


## Sound captions on or off (the pause menu's CAPTIONS row).
func _apply_captions_setting() -> void:
	if settings != null and hud != null and hud.has_method("set_captions_enabled"):
		hud.set_captions_enabled(settings.captions())


func _sync_player_controls() -> void:
	_sync_hud_visibility()
	_refresh_target_prompt()
	if player == null:
		return
	if "controls_enabled" in player:
		player.controls_enabled = not _is_modal_ui_open()
		_maybe_record_began()


func _on_player_focus_changed(target_id: String) -> void:
	_focused_target = target_id
	_refresh_target_prompt()


## The bracket the briefing promises, and the words under it. Both are decided
## here rather than in the player, because only Main knows what a target costs:
## an action that advances time pulses amber and says so, a free read holds
## cyan, and a target with nothing available right now says why - which is the
## answer to a keypress that used to be met with silence.
func _refresh_target_prompt() -> void:
	_refresh_interest()
	var hint := ""
	var mode := -1
	if not _focused_target.is_empty() and not _is_modal_ui_open() \
			and interaction != null and not content.is_empty():
		var state := _target_state(_focused_target)
		# The prompt says what E does and to what (studio review round 2,
		# R2-08; sign-off: "SEAL C-17 · COMMIT" read as "seal C-17").
		var named := _anchor_name(_focused_target)
		var verb := String(TARGET_VERBS.get(_target_kind(_focused_target), ""))
		verb = tr(verb) if not verb.is_empty() else ""
		if not named.is_empty() and not verb.is_empty():
			named = "%s %s" % [verb, named]
		var about := "%s · " % named if not named.is_empty() else ""
		match state:
			"commit":
				hint = tr("E · %sCOMMIT — TIME ADVANCES") % about
				if is_side_scene(_open_action(_focused_target)):
					hint += tr(ONE_OF_TWO)
				mode = TargetMarker.Mode.COMMIT
			"free":
				hint = tr("E · %sREAD — FREE") % about
				mode = TargetMarker.Mode.FREE
			"blocked":
				hint = _blocked_line(_focused_target)
				mode = TargetMarker.Mode.LOCKED
			"closed":
				hint = tr(CLOSED_LINE) + (tr(CLOSED_FILE) if filing_ready() else "")
				mode = TargetMarker.Mode.SPENT
			"spent":
				hint = tr("ALREADY LOGGED — NOTHING MORE HERE")
				mode = TargetMarker.Mode.SPENT
	# A fitting coming into reach or a panel opening ends the answer to a
	# press on nothing: it is not shown again when they go (review round 1).
	# While the first shift's key strip holds, the strip stays - it already
	# says what E is for - and the press is answered by the sound alone.
	if not _focused_target.is_empty() or _is_modal_ui_open():
		_miss_hint_until = 0
	elif hint.is_empty() and Time.get_ticks_msec() < _miss_hint_until \
			and (hud == null or not hud.has_method("controls_alpha") or float(hud.controls_alpha()) <= 0.0):
		hint = tr(NOTHING_TO_USE) if _miss_touching else tr(NOTHING_IN_REACH)
	if hint.is_empty() and _focused_target.is_empty() and not _is_modal_ui_open() \
			and SettingsService.opening_trial() \
			and chapter_paths.find(chapter_path) <= 0 \
			and chapter != null and chapter.action_count == 0 \
			and (progress == null or not progress.replay_unlocked()):
		var trial_step := _first_step_line_text()
		if not trial_step.is_empty():
			hint = trial_step
	if hint.is_empty() and _focused_target.is_empty() and not _is_modal_ui_open() \
			and not SettingsService.opening_trial() \
			and Time.get_ticks_msec() < _first_step_hint_until \
			and chapter != null and chapter.action_count == 0:
		hint = _first_step_hint_text
	if hud != null and hud.has_method("show_target_hint"):
		if "hint_above_controls" in hud:
			hud.hint_above_controls = SettingsService.opening_trial()
		hud.show_target_hint(hint)
	if _target_marker == null or not is_instance_valid(_target_marker):
		_sync_focus_rect()
		return
	if mode < 0:
		_target_marker.clear()
		_sync_focus_rect()
		return
	var anchor := _anchor_position(_focused_target)
	if anchor == Vector2.INF:
		_target_marker.clear()
		_sync_focus_rect()
		return
	_target_marker.show_at(anchor, mode, _anchor_frame(_focused_target))
	_sync_focus_rect()


## The bracket's box in canvas px, or Rect2() while it is hidden. The camera
## moves under a still target, so a frame that draws it asks again.
func _sync_focus_rect() -> void:
	if hud == null or not hud.has_method("set_focus_rect"):
		return
	var rect := _marker_canvas_rect()
	if hud.has_method("focus_rect") and (hud.focus_rect() as Rect2) == rect:
		return
	hud.set_focus_rect(rect)


func _marker_canvas_rect() -> Rect2:
	if _target_marker == null or not is_instance_valid(_target_marker):
		return Rect2()
	if not bool(_target_marker.visible):
		return Rect2()
	var box: Rect2 = _target_marker._box
	var brought: Transform2D = _target_marker.get_global_transform_with_canvas()
	return brought * box


## A glint over every interaction in the room that is still live - the close
## camera keeps most of them off screen. Same states as the bracket; the
## focused one steps aside for the bracket, spent ones go dark, and a target
## the room already marks with an icon gets no second marker.
func _refresh_interest() -> void:
	if room == null or room.get_child_count() == 0 or interaction == null or content.is_empty():
		return
	var instance: Node = room.get_child(0)
	var anchors: Node = instance.get_node_or_null("InteractionAnchors")
	if anchors == null or not instance is Node2D:
		return
	for anchor in anchors.get_children():
		var target_id := String(anchor.get_meta("target_id", ""))
		if target_id.is_empty() or not anchor is Node2D:
			continue
		# Over the fitting itself, just above its frame; the old spot above
		# the anchor hung glints in the air over bare floor (studio review,
		# BUG-01).
		var spot: Vector2 = (instance as Node2D).to_local((anchor as Node2D).global_position) + Vector2(0, -14)
		var frame: Variant = anchor.get_meta("frame_rect", null)
		if frame is Rect2 and (frame as Rect2).has_area():
			spot = Vector2((frame as Rect2).get_center().x, (frame as Rect2).position.y - 2.0)
		var glint = _glints.get(target_id)
		if glint == null or not is_instance_valid(glint):
			if _icon_near(instance, spot):
				continue
			glint = InterestGlint.new()
			glint.name = "Glint_%s" % target_id
			glint.position = spot.round()
			instance.add_child(glint)
			_glints[target_id] = glint
		var kind := InterestGlint.Kind.NONE
		if target_id != _focused_target:
			match _target_state(target_id):
				"commit":
					kind = InterestGlint.Kind.COMMIT
				"free":
					kind = InterestGlint.Kind.FREE
				"blocked":
					kind = InterestGlint.Kind.LOCKED
		glint.kind = kind


func _icon_near(instance: Node, spot: Vector2) -> bool:
	for child in instance.get_children():
		var icon := child as Sprite2D
		if icon != null and String(icon.name).begins_with("Icon") and icon.position.distance_to(spot) < 24.0:
			return true
	return false


## What pressing E at this target would do right now. "blocked" outranks
## everything below it because "come back later" is true there; "closed"
## outranks "spent" because a road not taken is not a road travelled. The
## mutually exclusive side-channels made the difference matter: the one you
## passed over used to claim ALREADY LOGGED, which was flatly false.
## "Come back later" holds only while the action can still open: one a set
## flag forbids is closed whatever it still lacks - no flag is ever taken
## back. Under report_only, which every world action forbids, a fitting short
## of a requirement read NOT YET under the locked bracket while its
## neighbours pointed at the board (R4).
func _target_state(target_id: String) -> String:
	var blocked := false
	var closed := false
	var spent := false
	for entry in interaction.interactions.values():
		var action: Dictionary = entry
		if String(action.get("target", "")) != target_id:
			continue
		if interaction.conditions_met(action, chapter.flags):
			return "commit" if bool(action.get("advances_time", false)) else "free"
		if String(action.get("id", "")) in chapter.applied_interactions:
			spent = true
			continue
		if _waiting(action):
			blocked = true
		else:
			closed = true
	if blocked:
		return "blocked"
	if closed:
		return "closed"
	if spent:
		return "spent"
	return ""


## A side scene's commit says it rules the other out (R4-11): both open
## together, and a player took one and only then learnt the other had gone.
const ONE_OF_TWO := " · ONE OF TWO"  # i18n
## E pressed with nothing in reach is answered, not met with silence (build
## 69; oss study 04, Escoria: every verb has a default answer). The line
## stands where E's own words go for MISS_HINT_MS, unless a fitting comes
## into reach and its words take the place.
const NOTHING_IN_REACH := "E · NOTHING IN REACH — WALK CLOSER"  # i18n
const NOTHING_TO_USE := "E · NOTHING TO USE HERE"  # i18n
const MISS_HINT_MS := 2500
var _miss_hint_until := 0
var _miss_touching := false
## A first-time player who has not spent an action is told the first step once
## a moment after the key strip has gone, where E's words go (build
## 69; oss study 08, Mindustry: a hint shows on a condition measured in play
## and is done when the player does the thing; 07, Shattered Pixel Dungeon:
## help comes when it is needed). Never after the first COMMIT; a panel or a
## fitting in reach defers it, and it is tried again a little later.
const FIRST_STEP_HINT := "FIRST STEP: WALK UP TO %s, PRESS E"  # i18n
## How long a fresh run's first shift shows the key strip once the briefing is read.
const CONTROLS_STRIP_S := 25.0
const FIRST_STEP_HINT_S := CONTROLS_STRIP_S + 1.0
const FIRST_STEP_RETRY_S := 10.0
const FIRST_STEP_HINT_MS := 6000
var _first_step_hint_shown := false
var _first_step_hint_until := 0
var _first_step_hint_text := ""
## The fitting the arrow and the room's warm light point at now.
var _step_target_id := ""


## Whether `action` is one of a shift's two side scenes: it spends the side
## channel, which shuts the other.
static func is_side_scene(action: Dictionary) -> bool:
	return (action.get("set", []) as Array).has("side_channel_spent")


## The action E would take at `target_id` now (InteractionController.
## request_target's choice), {} when none is open.
func _open_action(target_id: String) -> Dictionary:
	for entry in interaction.interactions.values():
		var action: Dictionary = entry
		if String(action.get("target", "")) == target_id and interaction.conditions_met(action, chapter.flags):
			return action
	return {}


## An action not open now that a later step can still open: it lacks a flag
## it requires and no flag already set forbids it.
func _waiting(action: Dictionary) -> bool:
	for flag in action.get("forbids", []):
		if chapter.flags.has(flag):
			return false
	for flag in action.get("requires", []):
		if not chapter.flags.has(flag):
			return true
	return false


## The verb a prompt leads with, by the kind of the action E would take.
const TARGET_VERBS := {
	"object": "INSPECT", "terminal": "USE", "image": "VIEW",  # i18n
	"dialogue": "TALK TO", "person": "TALK TO", "report": "FILE",  # i18n
}

## The blocked prompt when no step can be named, and the one that names it.
const BLOCKED_LINE := "NOT YET — SOMETHING ELSE COMES FIRST"  # i18n
const BLOCKED_STEP_LINE := "NOT YET — %s FIRST"  # i18n
## A target the shift moved past, and - once the shift can file - the way it
## ends, in the hint grammar: the canvas draws the B as a keycap (Y on a pad).
## Only once filing_ready(): a side-channel closed at action 2 must not
## point at a report four steps away.
const CLOSED_LINE := "THE SHIFT MOVED PAST THIS"  # i18n
const CLOSED_FILE := " · B FILE THE REPORT"  # i18n


## The blocked prompt names the step that opens the target (R3-05): the
## first action here still waiting on a flag, asked for its next open step
## (_next_step), worded as any target's prompt words it - "NOT YET — TALK TO
## MARA VALE FIRST". Today's line when no step is found, or the step's
## fitting has no name in the room.
func _blocked_line(target_id: String) -> String:
	for entry in content.get("interactions", []):
		var action: Dictionary = entry
		if String(action.get("target", "")) != target_id \
				or String(action.get("id", "")) in chapter.applied_interactions:
			continue
		# The same test as _target_state's: a forbidden action has no step.
		if not _waiting(action):
			continue
		var step := _next_step(action)
		var verb := String(TARGET_VERBS.get(String(step.get("kind", "")), ""))
		verb = tr(verb) if not verb.is_empty() else ""
		var named := _anchor_name(String(step.get("target", "")))
		if not verb.is_empty() and not named.is_empty():
			return tr(BLOCKED_STEP_LINE) % ("%s %s" % [verb, named])
	return tr(BLOCKED_LINE)


## The kind of the action E would take at a target now ("" if none).
func _target_kind(target_id: String) -> String:
	for entry in interaction.interactions.values():
		var action: Dictionary = entry
		if String(action.get("target", "")) == target_id and interaction.conditions_met(action, chapter.flags):
			return String(action.get("kind", ""))
	return ""


## What the room calls a target's fitting (its anchor's display_name), or
## "" when the room does not carry one.
func _anchor_name(target_id: String) -> String:
	if room == null or room.get_child_count() == 0:
		return ""
	var anchors: Node = room.get_child(0).get_node_or_null("InteractionAnchors")
	if anchors == null:
		return ""
	for anchor in anchors.get_children():
		if String(anchor.get_meta("target_id", "")) == target_id:
			# The room's name for its fitting, in the language (the names are
			# in ui.pot, read from the room scenes).
			var shown := String(anchor.get_meta("display_name", ""))
			return tr(shown) if not shown.is_empty() else ""
	return ""


## The case board's icon kind for a record's words (the action they are
## the text of): the log face's corner icon. "" when no action wrote them.
func _log_kind_for(text: String) -> String:
	if interaction == null:
		return ""
	for entry in interaction.interactions.values():
		var action: Dictionary = entry
		if String(action.get("text", "")) == text:
			return EvidenceIcon.kind_for("", String(action.get("kind", "")))
	return ""


## The shift log's headings (studio review round 2, R2-08): a record the
## shift wrote about something is headed by what it found - the evidence's
## title - or, when it found nothing, by the fitting's name. Keyed by the
## record's own words, which are the action's text, so the lookup happens
## when the log is drawn and the transcript and the save are untouched.
func _log_headings() -> Dictionary:
	var headings := {}
	if interaction == null:
		return headings
	var titles := {}
	for clue in content.get("clues", []):
		if clue is Dictionary:
			titles[String(clue.get("id", ""))] = String(clue.get("title", ""))
	for entry in interaction.interactions.values():
		var action: Dictionary = entry
		var text := String(action.get("text", ""))
		if text.is_empty():
			continue
		var heading := ""
		for clue_id in action.get("grant_clues", []):
			heading = String(titles.get(String(clue_id), ""))
			if not heading.is_empty():
				break
		if heading.is_empty():
			heading = _anchor_name(String(action.get("target", "")))
		if not heading.is_empty():
			headings[text] = heading
	return headings


## Where the target's anchor sits in the world, or Vector2.INF when the room
## does not carry one.
func _anchor_position(target_id: String) -> Vector2:
	if room == null or room.get_child_count() == 0:
		return Vector2.INF
	var anchors: Node = room.get_child(0).get_node_or_null("InteractionAnchors")
	if anchors == null:
		return Vector2.INF
	for anchor in anchors.get_children():
		if String(anchor.get_meta("target_id", "")) == target_id and anchor is Node2D:
			return (anchor as Node2D).global_position
	return Vector2.INF


## The fitting a target's anchor stands for, in world space: its frame_rect
## (room coordinates, set in the room scene), or an empty Rect2 when the
## anchor carries none and the bracket falls back to a square round it.
func _anchor_frame(target_id: String) -> Rect2:
	if room == null or room.get_child_count() == 0:
		return Rect2()
	var instance := room.get_child(0) as Node2D
	var anchors: Node = instance.get_node_or_null("InteractionAnchors") if instance != null else null
	if anchors == null:
		return Rect2()
	for anchor in anchors.get_children():
		if String(anchor.get_meta("target_id", "")) != target_id:
			continue
		var frame: Variant = anchor.get_meta("frame_rect", null)
		if frame is Rect2 and (frame as Rect2).has_area():
			return Rect2(instance.to_global((frame as Rect2).position), (frame as Rect2).size)
		return Rect2()
	return Rect2()


func should_emit_report_ready() -> bool:
	var report_content: Dictionary = _find_interaction("submit_report")
	if report_content.is_empty():
		return false
	if interaction == null or not interaction.conditions_met(report_content, chapter.flags):
		return false
	# Asked of whatever chapter is loaded. This used to name Chapter 1's two
	# report ids, which made the board-ready cue - the one sound that says "you
	# have enough to file" - permanently dead in every later chapter.
	for report_def in content.get("reports", []):
		if typeof(report_def) != TYPE_DICTIONARY:
			continue
		if report.can_submit(String(report_def.get("id", "")), board, evidence).get("ok", false):
			return true
	return false


func _open_report() -> void:
	if report_ui == null:
		return
	if dialogue != null and dialogue.visible:
		return
	# Past those gates the report opens. A missing panel or a visible dialogue already returned.
	MilestonePing.note(MilestonePing.REPORT_OPENED)
	if report_ui.has_method("show_review_warning"):
		report_ui.show_review_warning(evidence.unreviewed_ids())
	# Once a shift (sfx_levels.json): it chimed and captioned again on every
	# open, backing out of the report included (QA, 21/10).
	if not _report_ready_sounded and should_emit_report_ready():
		_report_ready_sounded = true
		presentation.report_ready.emit()
	if report_ui.has_method("open"):
		report_ui.open()
	else:
		report_ui.show()
	UiMotion.pop(report_ui)
	if board_ui != null:
		board_ui.hide()
	_sync_player_controls()


func _on_report_requested(hypothesis_id: String) -> void:
	var result: Dictionary = submit_report(hypothesis_id)
	if not result.get("ok", false):
		# The bar does not arm for a conclusion that is not ready, so this is
		# the backstop, and it lands in the report's own warning box: a line
		# presented under the report's plate was covered by it and lost its
		# ENTER to it, and nothing seemed to happen (R3-01).
		if report_ui != null and report_ui.has_method("show_refusal"):
			report_ui.show_refusal(_refusal_text(hypothesis_id))
		elif dialogue != null and dialogue.has_method("present"):
			dialogue.present(tr("REPORT BLOCKED"), _refusal_text(hypothesis_id))
		# And it sounds like a refusal (R3-10), as a shut fitting's press does.
		UiMotion.cue(self, "res://assets/audio/ui_refuse.wav", -8.0)
		_sync_player_controls()
		return
	# Filed: the payoff card waits for the report to go. In a live tree the
	# report stamps the chosen card FILED and holds it a moment first; a card
	# presented under the stamp, held unseen, took the fast ENTER the stamp
	# refused (the panels take unhandled input in reverse tree order), and a
	# triple tap filed and dismissed the conclusion unseen (R3-08). The card
	# is set aside before the close: a report with no hold goes, and says so,
	# inside the call.
	var conclusion: Dictionary = result.get("conclusion_copy", {})
	_filed_card = _payoff_card(conclusion)
	if report_ui != null and report_ui.has_method("close_filed") and report_ui.has_signal("filed_closed"):
		report_ui.close_filed()
	else:
		if report_ui != null:
			report_ui.hide()
		_on_report_filed_closed()
	_sync_player_controls()


## The filed report has gone: the payoff card comes up with nothing over it,
## whole and unread, as any line does.
func _on_report_filed_closed() -> void:
	if _filed_card.is_empty():
		return
	var card: Dictionary = _filed_card
	_filed_card = {}
	# Both filing paths arrive here. The marker has to be on disk before the
	# card is up: a closed tab makes no further call.
	_payoff_owed_chapter_id = String(content.get("id", ""))
	if not _payoff_owed_chapter_id.is_empty():
		_save_checkpoint()
	if dialogue != null and dialogue.has_method("present"):
		dialogue.present(String(card.get("speaker", "")), String(card.get("body", "")))
	_sync_player_controls()


## Speaker and body of the REPORT FILED card, from a chapter's conclusion_copy.
## Shared by the filing and by CONTINUE, so the two cards read the same.
func _payoff_card(conclusion: Dictionary) -> Dictionary:
	return {
		"speaker": String(conclusion.get("title", "")),
		"body": "%s\n\n%s\n\n%s" % [
			String(conclusion.get("body", "")),
			String(conclusion.get("command_line", "")),
			String(conclusion.get("npc_line", conclusion.get("mara_line", ""))),
		],
	}


func _payoff_owed_here() -> bool:
	return not _payoff_owed_chapter_id.is_empty() \
		and _payoff_owed_chapter_id == String(content.get("id", ""))


## CONTINUE landed on a filing whose payoff was still up.
func _present_owed_payoff() -> void:
	_chapter_end_shown = false
	var conclusion: Dictionary = content.get("conclusion_copy", {})
	var card: Dictionary = _payoff_card(conclusion)
	if dialogue != null and dialogue.has_method("present"):
		dialogue.present(String(card.get("speaker", "")), String(card.get("body", "")))
	_sync_player_controls()


## The payoff is no longer owed. Write that, and a newly minted shift-one
## code, before the closing card's line joins the transcript.
func _clear_payoff_and_save(code_changed: bool) -> void:
	var had_payoff: bool = not _payoff_owed_chapter_id.is_empty()
	_payoff_owed_chapter_id = ""
	if had_payoff or code_changed:
		_save_checkpoint()


func _save_checkpoint() -> void:
	if saves == null or content.is_empty():
		return
	var saved: Dictionary = saves.save_stable(make_snapshot())
	if not saved.get("ok", false):
		push_error("checkpoint failed: %s" % str(saved.get("error", "unknown")))
		_tell_save_failed(saved)


## The chain line of a readiness, with the next step's words in it.
const CHAIN_LINE := "The shift is not done: %s first."  # i18n
const CHAIN_LINE_SHUT := "The shift is not done."  # i18n

## Whether the record would take this conclusion now and, if not, why - in
## the player's words, and compact: three lines at most, so the report's
## warning box holds them. The ONE place readiness is decided (R3-01): the
## report's bar and warning, the board's FILE pane and the refusal all ask
## here, and it counts through the board's own rule, so none of them can
## disagree with the gate (report.can_submit).
## {ok, lines, step}: `step` is the next chain step's words when the shift is
## not far enough along to file at all ("" once it is).
func report_readiness(hypothesis_id: String) -> Dictionary:
	var lines: Array[String] = []
	var step := ""
	var report_content: Dictionary = _find_interaction("submit_report")
	if report_content.is_empty() or interaction == null \
			or not interaction.conditions_met(report_content, chapter.flags):
		step = _step_words(_next_step(report_content))
		lines.append(tr(CHAIN_LINE) % step if not step.is_empty() else tr(CHAIN_LINE_SHUT))
	var definition: Dictionary = {}
	for report_def in content.get("reports", []):
		if String((report_def as Dictionary).get("id", "")) == hypothesis_id:
			definition = report_def
	if definition.is_empty():
		lines.append(tr("The record will not take this conclusion."))
		return {"ok": false, "lines": lines, "step": step}
	var missing: Array[String] = []
	for clue_id in definition.get("required_clues", []):
		var record: Dictionary = evidence.get_record(String(clue_id))
		if record.is_empty() or not bool(record.get("valid_for_report", false)):
			missing.append(_clue_title(String(clue_id)))
	if not missing.is_empty():
		var more := "" if missing.size() == 1 else tr(" (+%d more)") % (missing.size() - 1)
		lines.append(tr("Not yet collected: %s%s") % [missing[0], more])
	var short: Array[String] = []
	for slot in content.get("board", {}).get("slots", []):
		var slot_id := String((slot as Dictionary).get("id", ""))
		if not (definition.get("required_slots", []) as Array).has(slot_id):
			continue
		var minimum := maxi(1, int((slot as Dictionary).get("minimum", 0)))
		var have := 0
		if board.has_method("valid_evidence_count"):
			have = int(board.valid_evidence_count(slot_id, evidence))
		if have < minimum:
			short.append("%s %d/%d" % [tr(slot_id.to_upper()), have, minimum])
	if not short.is_empty():
		lines.append(tr("Short: %s") % " · ".join(short))
	var ok: bool = lines.is_empty() and bool(report.can_submit(hypothesis_id, board, evidence).get("ok", false))
	if not ok and lines.is_empty():
		lines.append(tr("The record will not take this conclusion yet."))
	return {"ok": ok, "lines": lines, "step": step}


## The board's FILE pane asks one question of report_readiness: would any
## conclusion file, and if none, what is the shift's next step.
func filing_readiness() -> Dictionary:
	var step := ""
	for report_def in content.get("reports", []):
		var state: Dictionary = report_readiness(String((report_def as Dictionary).get("id", "")))
		if bool(state.get("ok", false)):
			return {"ok": true, "step": ""}
		if step.is_empty():
			step = String(state.get("step", ""))
	return {"ok": false, "step": step}


## The step a player takes next towards `action`: for each flag it requires
## and the shift has not set, the interaction whose `set` provides it - and
## when that one is not open yet, the same question of it - until one whose
## conditions are met is found. {} when there is none: the chain is cut, or
## shut by a flag like report_only. Breadth-first, each interaction asked
## once, so a cycle in the content cannot hang it. The report's warning and
## the FILE pane name its words; R3-05's fitting prompt reuses it, so it
## stays general: any action, any chapter.
func _next_step(action: Dictionary) -> Dictionary:
	if interaction == null or action.is_empty():
		return {}
	var seen: Dictionary = {String(action.get("id", "")): true}
	var frontier: Array = [action]
	while not frontier.is_empty():
		var step: Dictionary = frontier.pop_front()
		for flag in step.get("requires", []):
			if chapter.flags.has(flag):
				continue
			for entry in content.get("interactions", []):
				var provider: Dictionary = entry
				var provider_id := String(provider.get("id", ""))
				if seen.has(provider_id) or not (provider.get("set", []) as Array).has(flag):
					continue
				seen[provider_id] = true
				if interaction.conditions_met(provider, chapter.flags):
					return provider
				frontier.append(provider)
	return {}


## A step in words for a prompt or a warning: its verb and the room's name
## for its fitting ("USE CARGO TERMINAL"), the target id in capitals when the
## room carries no name. "" for no step.
func _step_words(step: Dictionary) -> String:
	if step.is_empty():
		return ""
	var target := String(step.get("target", ""))
	var name := _anchor_name(target)
	if name.is_empty():
		name = target.replace("_", " ").to_upper()
	var verb := String(TARGET_VERBS.get(String(step.get("kind", "")), ""))
	return ("%s %s" % [tr(verb) if not verb.is_empty() else "", name]).strip_edges()


## Why the record will not take this conclusion, for the report's warning box:
## report_readiness's lines, one under the other.
func _refusal_text(hypothesis_id: String) -> String:
	var lines: Array = report_readiness(hypothesis_id).get("lines", [])
	if lines.is_empty():
		return tr("The record will not take this conclusion yet.")
	return "\n".join(lines)


func _show_evidence_card(clue_id: String) -> void:
	if hud == null or not hud.has_method("show_evidence"):
		return
	for entry in content.get("clues", []):
		var clue: Dictionary = entry
		if String(clue.get("id", "")) != clue_id:
			continue
		var source: Dictionary = clue.get("source", {})
		var slot := evidence_card_slot(clue)
		if not slot.is_empty():
			_board_card_slot = slot
		hud.show_evidence(
			String(clue.get("title", clue_id)),
			String(source.get("label", "")),
			slot,
			EvidenceIcon.kind_for(String(clue.get("node_type", "Evidence")), String(source.get("kind", ""))),
			bool(clue.get("valid_for_report", true))
		)
		return


## A checkpoint of where the shift stands now, for the moments that change
## what the player has seen or placed between commits (a log line, a pin).
## Nothing is saved once the run is over or before a shift is loaded.
func _save_progress_now(why: String) -> void:
	if _run_complete or content.is_empty() or saves == null:
		return
	var saved: Dictionary = saves.save_stable(make_snapshot())
	if not saved.get("ok", false):
		push_error("%s checkpoint failed: %s" % [why, str(saved.get("error", "unknown"))])
		_tell_save_failed(saved)


## A checkpoint the browser did not keep is said aloud, once (build 69; oss
## study 13, Twine 2: writes that fail to a full or blocked store tell
## nobody - the gap not to copy). On itch the game runs in a frame from
## another domain, where a browser may block or clear storage; before build
## 69 a failed save went to the error log only.
const SAVE_FAILED_LINE := "This browser did not keep your progress. You can play on, but closing the page will lose this shift."  # i18n
var _save_failure_told := false
## Test seams: -1 asks the engine; 0 or 1 stand in for it.
var _web_override := -1
var _persistent_override := -1


## The words are a browser's ("this browser", "the page"): the line is for
## the web build. On the web a write lands in memory first and reaches the
## browser's storage later, so a write can report ok and still be lost; the
## engine knows at boot whether that storage is kept at all (review, build
## 69 round 1), and _check_storage_kept asks it.
func _tell_save_failed(result: Dictionary) -> void:
	if result.get("ok", false) or _save_failure_told or not _on_web():
		return
	# Another banner up (a save that could not be read) keeps its words.
	if recovery_notice != null and recovery_notice.visible:
		return
	_save_failure_told = true
	_show_recovery_notice(tr(SAVE_FAILED_LINE))


func _check_storage_kept() -> void:
	if _on_web() and not _storage_kept():
		_tell_save_failed({"ok": false})


func _on_web() -> bool:
	return OS.has_feature("web") if _web_override < 0 else _web_override == 1


func _storage_kept() -> bool:
	return OS.is_userfs_persistent() if _persistent_override < 0 else _persistent_override == 1


## Each place_node refusal on the case board (beta, 01/11).
func _on_pin_refused() -> void:
	_refused_pins += 1


## The board's pins are saved when it closes (R4-20): they used to reach
## disk only with a commit or a quit to the title, and a player who closed
## the tab during the board work came back to an empty board. Only a board
## the player had open - the hides at boot and between shifts save nothing.
func _on_board_visibility_changed() -> void:
	if board_ui == null:
		return
	if board_ui.visible:
		_board_open_seen = true
		_record_milestone(ProgressService.BOARD_OPENED)
		return
	if not _board_open_seen:
		return
	_board_open_seen = false
	if _run_complete or content.is_empty() or saves == null:
		return
	var board_save: Dictionary = saves.save_stable(make_snapshot())
	if not board_save.get("ok", false):
		push_error("board checkpoint failed: %s" % str(board_save.get("error", "unknown")))
		_tell_save_failed(board_save)


## The tab the board opens on (R4-27): FILE the first time it opens with the
## case holding, else the slot the last evidence card pointed at, once; ""
## leaves the board on the tab it kept. It used to open on ACTOR whatever
## the card had just said.
func board_open_focus() -> String:
	if bool(filing_readiness().get("ok", false)):
		if not _board_file_offered:
			_board_file_offered = true
			_board_card_slot = ""
			return "report"
	else:
		_board_file_offered = false
	var slot := _board_card_slot
	_board_card_slot = ""
	return slot


## The slot the evidence card points at: the first of the clue's slots that
## takes the clue's own board node, "" when none does. The 23:14 still, a
## Time node, was sent to ACTOR, which refuses it (R3-01).
func evidence_card_slot(clue: Dictionary) -> String:
	var node_type := String(clue.get("node_type", "Evidence"))
	for slot_id in clue.get("slots", []):
		if board.has_method("accepts") and (board.accepts(String(slot_id)) as Array).has(node_type):
			return String(slot_id)
	return ""


func _clue_title(clue_id: String) -> String:
	for clue in content.get("clues", []):
		if String((clue as Dictionary).get("id", "")) == clue_id:
			return String((clue as Dictionary).get("title", clue_id))
	return clue_id


func commit_interaction(result: InteractionResult) -> Dictionary:
	_resolve_children()
	if presentation == null:
		push_error("Main commit_interaction requires PresentationEvents")
		return {"error": "presentation missing"}
	var event: Dictionary = chapter.apply_interaction(result)
	if not String(event.get("error", "")).is_empty():
		return event
	evidence.apply_committed_event(event)
	presentation.publish(event)
	achievements.note_commit(event)
	if bool(event.get("advances_time", false)):
		_record_milestone(ProgressService.FIRST_COMMIT)
	var save_result: Dictionary = saves.save_stable(make_snapshot())
	if not save_result.get("ok", false):
		push_error("checkpoint failed: %s" % str(save_result.get("error", "unknown")))
		_tell_save_failed(save_result)
	return event


func submit_report(hypothesis_id: String) -> Dictionary:
	var report_content: Dictionary = _find_interaction("submit_report")
	if report_content.is_empty():
		return {"ok": false, "error": "submit_report interaction missing"}
	if interaction == null or not interaction.conditions_met(report_content, chapter.flags):
		return {"ok": false, "error": "Report blocked"}
	var warning_ids: Array[String] = evidence.unreviewed_ids()
	var result: Dictionary = report.submit(hypothesis_id, board, evidence)
	if not result.get("ok", false):
		return result
	var report_action = InteractionResult.from_content(report_content)
	var event: Dictionary = commit_interaction(report_action)
	var accepted := String(event.get("error", "")).is_empty()
	if not accepted:
		# The shift refused the filing, so nothing was filed: the report must
		# not stay marked submitted, or every later attempt is refused as
		# "already submitted" with no checkpoint and no pillar behind it.
		report.withdraw()
		return {"ok": false, "error": String(event.get("error", "")), "player_feedback": ""}
	# Owed from acceptance: the pillar checkpoint must carry payoff_owed so a
	# tab closed after filing still returns to the REPORT FILED card.
	_payoff_owed_chapter_id = String(content.get("id", ""))
	# The pillar is recorded after the commit, so the checkpoint written inside
	# commit_interaction does not yet contain it. Persist again or the
	# conclusion is lost on reload.
	_record_pillar(hypothesis_id)
	# The demo's FS1 code is kept now, at REPORT FILED, not when the end card
	# shows: a tab closed on the REPORT FILED card keeps it (T7, 10/12). The
	# end card shows this same code. Minted after the pillar, which it names.
	if _demo() and chapter_paths.find(chapter_path) == 0:
		_demo_shift_one_code()
	var pillar_save: Dictionary = saves.save_stable(make_snapshot())
	if not pillar_save.get("ok", false):
		push_error("pillar checkpoint failed: %s" % str(pillar_save.get("error", "unknown")))
		_tell_save_failed(pillar_save)
	_record_filed_shift(chapter_paths.find(chapter_path))
	return {
		"ok": true,
		"player_feedback": result.get("player_feedback", ""),
		"unreviewed_warning": warning_ids,
		"conclusion_copy": content.get("conclusion_copy", {}),
	}


func _record_pillar(hypothesis_id: String) -> void:
	var chapter_id := String(content.get("id", ""))
	for existing in pillars:
		if String((existing as Dictionary).get("chapter_id", "")) == chapter_id:
			return
	var label := hypothesis_id
	# Whether the filed conclusion was the canonical one. The player is never told
	# this - the design withholds correctness until the ending resolver, which
	# needs every pillar's verdict to decide which endings are offered at all. It
	# is recorded at file time because the chapter that defines the hypothesis is
	# loaded now and will not be by the time the run ends.
	var canonical := false
	for report_def in content.get("reports", []):
		if typeof(report_def) != TYPE_DICTIONARY:
			continue
		if String(report_def.get("id", "")) == hypothesis_id:
			label = String(report_def.get("label", hypothesis_id))
			canonical = bool(report_def.get("is_canonical", false))
			break
	pillars.append({
		"chapter_id": chapter_id,
		"chapter_title": String(content.get("title", chapter_id)),
		"hypothesis": hypothesis_id,
		"label": label,
		"is_canonical": canonical,
	})


func make_snapshot() -> Dictionary:
	var snapshot := {
		"schema_version": CheckpointService.SCHEMA_VERSION,
		"chapter_id": content.get("id", "cargo_seal_breach"),
		"chapter": chapter.snapshot(),
		"evidence": evidence.snapshot(),
		"board": board.snapshot(),
		"report": report.snapshot(),
		"pillars": pillars.duplicate(true),
		"transcript": _transcript.duplicate(true),
		"refused_pins": _refused_pins,
	}
	var stand := _player_stand()
	if not stand.is_empty():
		snapshot["player_at"] = stand
	# Optional, like player_at: absent on a save from before these fields.
	if not _payoff_owed_chapter_id.is_empty():
		snapshot["payoff_owed"] = _payoff_owed_chapter_id
	# The demo's FS1 stays in progress.json. The full game keeps only the
	# string, and only on shift one, so it dies with that filing's checkpoint.
	if not _demo() and not _shift_one_code.is_empty() and chapter_paths.find(chapter_path) == 0:
		snapshot["shift_one_code"] = _shift_one_code
	return snapshot


## Where the player stands, for the save (teardown 85, fault 7; build 68): a
## shift taken up again starts there, not at the room's door. The room rides
## with it, so a stand saved in another room is never used. Optional on
## disk: a save without it - every save before build 68 - loads as before.
func _player_stand() -> Dictionary:
	if player == null or not is_instance_valid(player) or not player is Node2D:
		return {}
	var at: Vector2 = (player as Node2D).position
	return {"room": String(content.get("room_scene", "")), "x": at.x, "y": at.y}


## The saved stand, when it is this room's and inside it; anything else -
## another room, a missing or malformed field - leaves the player at the door.
func _place_player_from(snapshot: Dictionary) -> void:
	var stand = snapshot.get("player_at")
	if typeof(stand) != TYPE_DICTIONARY or player == null or not player is Node2D:
		return
	if String(stand.get("room", "")) != String(content.get("room_scene", "")):
		return
	var x = stand.get("x")
	var y = stand.get("y")
	if not typeof(x) in [TYPE_INT, TYPE_FLOAT] or not typeof(y) in [TYPE_INT, TYPE_FLOAT]:
		return
	var at := Vector2(float(x), float(y))
	if not (is_finite(at.x) and is_finite(at.y)) or not STAND_BOUNDS.has_point(at):
		return
	(player as Node2D).position = at
	var camera = _room_camera()
	if camera != null and camera.has_method("snap_to_target"):
		camera.snap_to_target()


## A save that keeps where the player stands, at a moment a stable save is
## true to the shift: in the room, walking, nothing open, the run not over.
## Escape (the pause menu) and the window losing focus are when a player
## leaves - closing the tab gives no warning - so both save (fault 7).
func _save_where_standing() -> void:
	if saves == null or content.is_empty() or _run_complete or not _ending.is_empty():
		return
	if not _title_dismissed or player == null or _is_modal_ui_open():
		return
	_tell_save_failed(saves.save_stable(make_snapshot()))


## Above the language picker (layer 27) and the panel layer, so the line
## still reads over the title, dialogue, the board, the report, pause, and cards.
const FOCUS_NOTE_LAYER: int = 128
const FOCUS_VIEW_SIZE: Vector2 = Vector2(640, 360)
const FOCUS_FONT_SIZE: int = 12
## Room for the 1 px edge so the words do not sit on it, and so the plate
## stays inside the 12 to 40 px band in every language.
const FOCUS_PAD: Vector2 = Vector2(8, 4)
## Near the top of the 640x360 view, inside the band the line is allowed.
const FOCUS_TOP: float = 8.0

## Paints a plate already measured. A Label would still be waiting on layout
## when the harness reads the rect, including while the tree is paused.
class FocusNotePlate extends Control:
	const FONT_SIZE: int = 12
	var words: String = ""
	var font: Font = null

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		process_mode = PROCESS_MODE_ALWAYS

	## The project theme's pixel face, the same lookup as the other canvases.
	## The engine default has no Japanese, Chinese, or Vietnamese glyphs on the web.
	func _ui_font() -> Font:
		var face: Font = get_theme_default_font()
		if face == null:
			return ThemeDB.fallback_font
		return face

	func _draw() -> void:
		var plate: Rect2 = Rect2(Vector2.ZERO, size)
		draw_rect(plate, UiPalette.PANEL)
		UiDraw.frame(self, plate, UiPalette.EDGE)
		if words.is_empty() or font == null:
			return
		var text_h: float = font.get_height(FONT_SIZE)
		var baseline: float = (size.y - text_h) / 2.0 + font.get_ascent(FONT_SIZE)
		draw_string(font, Vector2(0.0, baseline), words, HORIZONTAL_ALIGNMENT_CENTER, size.x, FONT_SIZE, UiPalette.INK)


## Focus notifications also arrive before boot and while Main is being freed.
var _focus_note: CanvasLayer = null
var _focus_note_words: String = ""
var _focus_note_plate: Rect2 = Rect2()
var _focus_note_gone: bool = false


## How long to leave the audio thread mixing after stop(), before quit.
## stop() only marks the playback to fade out. The mix thread drops it on its
## next buffer, and AudioServer's main-thread update is what actually unrefs
## the ogg playback. Quitting in the same breath leaves that ref alive.
const QUIT_AUDIO_RELEASE_SEC: float = 0.1


## Stop every player under Main and drop its stream. Safe when nothing has
## played, and safe to call again: a stopped player with no stream stays that way.
func silence_for_quit() -> void:
	var found: Array = find_children("*", "AudioStreamPlayer", true, false)
	var index: int = 0
	while index < found.size():
		var player: AudioStreamPlayer = found[index] as AudioStreamPlayer
		index += 1
		if player == null:
			continue
		player.stop()
		player.stream = null


## Main is pausable, so its own _process stops while the pause menu has the
## tree paused. This child is PROCESS_MODE_ALWAYS, same as DisplayKeys, and
## keeps counting frames until the playback ref can drop.
class QuitWait extends Node:
	signal finished
	var limit_sec: float = 0.1
	var _elapsed: float = 0.0

	func _process(delta: float) -> void:
		_elapsed += delta
		if _elapsed < limit_sec:
			return
		set_process(false)
		finished.emit()


## Window close and the title's QUIT both come through here. The process
## ends on the next beats of the main loop, after the playback ref is gone.
func _request_quit() -> void:
	silence_for_quit()
	if _quit_armed or not is_inside_tree():
		return
	_quit_armed = true
	get_tree().set_auto_accept_quit(false)
	var wait: QuitWait = QuitWait.new()
	wait.name = "QuitWait"
	wait.limit_sec = QUIT_AUDIO_RELEASE_SEC
	wait.process_mode = PROCESS_MODE_ALWAYS
	wait.finished.connect(_finish_quit, CONNECT_ONE_SHOT)
	add_child(wait)


func _finish_quit() -> void:
	if is_inside_tree():
		get_tree().quit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_focus_note_gone = true
		return
	# A browser tab is closed by the browser. Desktop close is ours, and it
	# must silence before SceneTree accepts the request (that signal follows
	# this notification).
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		if not OS.has_feature("web") and is_inside_tree():
			get_tree().set_auto_accept_quit(false)
			_request_quit()
		return
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_window_focused = false
		_focus_changed_since_frame = true
		_save_where_standing()
		if focus_note_on_web:
			_show_focus_note()
	elif what == NOTIFICATION_WM_WINDOW_FOCUS_IN or what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_window_focused = true
		_focus_changed_since_frame = true
		_hide_focus_note()


## Whether the line is up. The harness reads it at once, before a frame is drawn.
func focus_note_visible() -> bool:
	return _focus_note != null and is_instance_valid(_focus_note) and _focus_note.visible


## The words on the line, or "" while it is hidden. Captured when it was shown,
## so a later language change does not rewrite a line that is already up.
func focus_note_text() -> String:
	if not focus_note_visible():
		return ""
	return _focus_note_words


## The plate in 640x360 view coordinates, or an empty rect while hidden.
## Measured when the line is shown: the harness asks before any draw, and
## Main may be outside the tree's drawing.
func focus_note_rect() -> Rect2:
	if not focus_note_visible():
		return Rect2()
	return _focus_note_plate


func _focus_note_host_ok() -> bool:
	if _focus_note_gone or not is_instance_valid(self) or is_queued_for_deletion():
		return false
	return true


func _focus_note_plate_for(words: String, font: Font) -> Rect2:
	var measured: Vector2 = font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, FOCUS_FONT_SIZE)
	var text_h: float = measured.y
	if text_h <= 0.0:
		text_h = font.get_height(FOCUS_FONT_SIZE)
	var width: float = ceilf(measured.x + FOCUS_PAD.x * 2.0)
	var height: float = ceilf(text_h + FOCUS_PAD.y * 2.0)
	if height < 12.0:
		height = 12.0
	elif height > 40.0:
		height = 40.0
	var max_width: float = FOCUS_VIEW_SIZE.x - 4.0
	if width > max_width:
		width = max_width
	var x: float = (FOCUS_VIEW_SIZE.x - width) / 2.0
	return Rect2(x, FOCUS_TOP, width, height)


func _ensure_focus_note() -> CanvasLayer:
	if _focus_note != null and is_instance_valid(_focus_note):
		return _focus_note
	_focus_note = null
	if not _focus_note_host_ok():
		return null
	var layer: CanvasLayer = CanvasLayer.new()
	layer.name = "FocusNote"
	layer.layer = FOCUS_NOTE_LAYER
	# Menus pause the tree; the line still has to show and hide over them.
	layer.process_mode = PROCESS_MODE_ALWAYS
	layer.visible = false
	var box: FocusNotePlate = FocusNotePlate.new()
	box.name = "Plate"
	layer.add_child(box)
	add_child(layer)
	_focus_note = layer
	return layer


func _show_focus_note() -> void:
	if not _focus_note_host_ok():
		return
	var layer: CanvasLayer = _ensure_focus_note()
	if layer == null or not is_instance_valid(layer):
		return
	var box: FocusNotePlate = layer.get_node_or_null("Plate") as FocusNotePlate
	if box == null:
		return
	# In the tree first, so the plate resolves the project theme's pixel face.
	var font: Font = box._ui_font()
	if font == null:
		return
	# Read on each show so the line follows the language.
	var words: String = tr(LanguagePicker.WEB_NOTE)
	var plate: Rect2 = _focus_note_plate_for(words, font)
	box.words = words
	box.font = font
	box.position = plate.position
	box.size = plate.size
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.visible = true
	_focus_note_words = words
	_focus_note_plate = plate
	layer.visible = true
	if box.is_inside_tree():
		box.queue_redraw()


func _hide_focus_note() -> void:
	if not _focus_note_host_ok():
		return
	_focus_note_words = ""
	_focus_note_plate = Rect2()
	if _focus_note == null or not is_instance_valid(_focus_note):
		_focus_note = null
		return
	var box: FocusNotePlate = _focus_note.get_node_or_null("Plate") as FocusNotePlate
	if box != null:
		box.words = ""
		box.visible = false
	_focus_note.visible = false


## Whether the snapshot restored whole. A save can validate and still name
## what this build does not have - a clue renamed between builds - and then
## the evidence, the board or the report refuses it while the flags have
## restored: the clues could never be collected again (R4-21), or the shift
## would think its report filed while the report did not. False leaves the
## state to the caller to reset.
func _restore_snapshot(snapshot: Dictionary) -> bool:
	chapter.restore(snapshot.get("chapter", {}))
	if not evidence.restore(snapshot.get("evidence", {})):
		return false
	if not board.restore(snapshot.get("board", {})):
		return false
	if not report.restore(snapshot.get("report", {})):
		return false
	var restored: Array = snapshot.get("pillars", [])
	pillars = restored.duplicate(true)
	var remembered: Array = snapshot.get("transcript", [])
	_transcript = remembered.duplicate(true)
	_refused_pins = int(snapshot.get("refused_pins", 0))
	_payoff_owed_chapter_id = ""
	var owed: Variant = snapshot.get("payoff_owed", "")
	if typeof(owed) == TYPE_STRING:
		_payoff_owed_chapter_id = owed
	_shift_one_code = ""
	var kept_code: Variant = snapshot.get("shift_one_code", "")
	if typeof(kept_code) == TYPE_STRING:
		_shift_one_code = kept_code
	# The log is bounded on disk as it is live: an older or longer save keeps
	# only its newest lines.
	while _transcript.size() > TRANSCRIPT_LIMIT:
		_transcript.pop_front()
	return true


## The loaded chapter's state as a fresh shift has it.
func _reset_chapter_state() -> void:
	chapter.configure(content["thresholds"], int(content.get("action_budget", 0)))
	evidence.configure(content["clues"])
	board.configure(content["board"])
	report.configure(content["reports"])
	pillars = []
	_transcript = []
	_payoff_owed_chapter_id = ""
	_shift_one_code = ""


## A save that validated but would not restore: back to the shift's start,
## with the pillars filed before it, or to nothing - and the player is told,
## in the words a save that could not be read gets. True when the shift's
## start was restored.
func _fall_back_to_chapter_start() -> bool:
	_reset_chapter_state()
	var start: Dictionary = saves.load_chapter_start()
	var restored := false
	if start.get("ok", false):
		restored = _restore_snapshot(start.get("snapshot", {}))
		if not restored:
			_reset_chapter_state()
	_show_recovery_notice(tr("Your saved shift could not be read. This shift starts over."))
	var rewrite: Dictionary = saves.save_stable(make_snapshot())
	if not rewrite.get("ok", false):
		push_error("fallback checkpoint failed: %s" % str(rewrite.get("error", "unknown")))
		_tell_save_failed(rewrite)
	return restored


func _refresh_hud_from_state() -> void:
	if hud == null:
		return
	if hud.has_method("show_committed"):
		hud.show_committed({"action_count": chapter.action_count})
	_refresh_duty_panel()
	if chapter.triggered_thresholds.is_empty():
		return
	var latest := String(chapter.triggered_thresholds[chapter.triggered_thresholds.size() - 1])
	if hud.has_method("show_threshold"):
		hud.show_threshold(latest)


func _find_interaction(interaction_id: String) -> Dictionary:
	for item in content.get("interactions", []):
		if typeof(item) == TYPE_DICTIONARY and String(item.get("id", "")) == interaction_id:
			return item
	return {}


## The screen-space panels live on the Panels layer. The room camera moves
## and zooms the default canvas; a Control left there would ride along with
## the room (and sit under its light map). A test that hands Main a panel of
## its own may still parent it directly.
func _panel(node_name: String) -> Node:
	var found := get_node_or_null("Panels/%s" % node_name)
	return found if found != null else get_node_or_null(node_name)


func _resolve_children() -> void:
	if presentation == null:
		presentation = get_node_or_null("PresentationEvents")
	if interaction == null:
		interaction = get_node_or_null("InteractionController")
	if room == null:
		room = get_node_or_null("Room") as Node2D
	if hud == null:
		hud = get_node_or_null("HUD")
	if dialogue == null:
		dialogue = _panel("DialoguePanel")
	if board_ui == null:
		board_ui = _panel("CaseBoard")
	if report_ui == null:
		report_ui = _panel("ReportPanel")
	if recovery_notice == null:
		recovery_notice = _panel("RecoveryNotice")
	if title_screen == null:
		title_screen = get_node_or_null("TitleScreen")
	if pause_menu == null:
		pause_menu = get_node_or_null("PauseMenu")
	if final_choice == null:
		final_choice = get_node_or_null("FinalChoice")
	if shift_log == null:
		shift_log = get_node_or_null("ShiftLog")
	if music_bed == null:
		music_bed = get_node_or_null("MusicBed") as AudioStreamPlayer
	if tension_bed == null:
		tension_bed = get_node_or_null("TensionBed") as AudioStreamPlayer
	if time_advance_cue == null:
		time_advance_cue = get_node_or_null("TimeAdvanceCue") as AudioStreamPlayer
	if clue_cue == null:
		clue_cue = get_node_or_null("ClueCue") as AudioStreamPlayer
	if board_ready_cue == null:
		board_ready_cue = get_node_or_null("BoardReadyCue") as AudioStreamPlayer
	if warning_cue == null:
		warning_cue = get_node_or_null("WarningCue") as AudioStreamPlayer


func _load_chapter_list() -> void:
	if not chapter_paths.is_empty():
		return
	if not FileAccess.file_exists(CHAPTER_LIST_PATH):
		chapter_paths = [chapter_path]
		return
	var file := FileAccess.open(CHAPTER_LIST_PATH, FileAccess.READ)
	if file == null:
		chapter_paths = [chapter_path]
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	var listed: Array[String] = []
	if typeof(parsed) == TYPE_DICTIONARY:
		for entry in (parsed as Dictionary).get("chapters", []):
			if typeof(entry) == TYPE_STRING and not String(entry).is_empty():
				listed.append(String(entry))
	chapter_paths = listed if not listed.is_empty() else [chapter_path]


func _resume_chapter_from_save() -> void:
	# The save already records which chapter it belongs to, so resuming needs no
	# extra field: find the chapter whose id matches and boot that one.
	var existing: Dictionary = saves.peek_chapter_id()
	var saved_id := String(existing.get("chapter_id", ""))
	if saved_id.is_empty():
		return
	for path in chapter_paths:
		var probe: Dictionary = ContentLoader.load_chapter(path)
		if not probe.get("ok", false):
			continue
		if String((probe["value"] as Dictionary).get("id", "")) == saved_id:
			chapter_path = path
			return


## Every shift opens on a breath of black, the room coming out of it in
## ordered dither - the black breaking up cell by cell, as pixel art
## dissolves - rather than a smooth fade. Decorative: state has already
## switched by the time it starts, so headless flows and every test see the
## same instant transitions they always did.
func _fade_in_room() -> void:
	if room == null or not is_inside_tree():
		return
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.03, 0.05, 1.0)
	shade.size = Vector2(640, 360)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.z_index = 50
	var material := ShaderMaterial.new()
	material.shader = DitherFade
	# One world pixel a cell, opening out from where the player stands.
	material.set_shader_parameter("cell", 1.0)
	if player != null and is_instance_valid(player):
		material.set_shader_parameter("focus", (player as Node2D).position / shade.size)
	shade.material = material
	room.add_child(shade)
	var tween := shade.create_tween()
	tween.tween_method(func(value: float) -> void:
		material.set_shader_parameter("progress", value), 0.0, 1.0, 0.8)
	tween.tween_callback(shade.queue_free)


func _spawn_room() -> void:
	_resolve_children()
	if room == null:
		return
	for child in room.get_children():
		room.remove_child(child)
		child.queue_free()
	var scene_path := String(content.get("room_scene", ""))
	if scene_path.is_empty():
		push_error("chapter %s does not name a room_scene" % str(content.get("id", "")))
		return
	var packed: PackedScene = load(scene_path)
	if packed == null:
		push_error("could not load room scene %s" % scene_path)
		return
	var instance: Node = packed.instantiate()
	room.add_child(instance)
	player = instance.get_node_or_null("Player")
	if player == null:
		push_error("room scene %s has no Player node" % scene_path)
		return
	_wire_player()
	_target_marker = TargetMarker.new()
	_target_marker.name = "TargetMarker"
	_target_marker.z_index = 50
	_target_marker.visible = false
	_target_marker.avoid = player
	_target_marker.steady = settings != null and settings.steady_camera()
	instance.add_child(_target_marker)
	_focused_target = ""
	_glints.clear()
	_give_cast_presence(instance)
	_give_room_life(instance)
	_fade_in_room()


## Where a cast member's footprint sits: at their feet, world pixels.
const FOOTPRINT_RADIUS := 5.0
const FOOTPRINT_DROP := 8.0


## Everyone in the room who can turn to look at the player does.
func _give_cast_presence(instance: Node) -> void:
	for child in instance.get_children():
		var sprite := child as AnimatedSprite2D
		if sprite == null or sprite.sprite_frames == null:
			continue
		if sprite.sprite_frames.has_animation("browse") and sprite.get_node_or_null("Presence") == null:
			# DV-4: it breathes, and lifts its head to whoever comes to the glass.
			var creature := CreaturePresence.new()
			creature.name = "Presence"
			sprite.add_child(creature)
			continue
		if not sprite.sprite_frames.has_animation("idle_s"):
			continue
		var presence := NpcPresence.new()
		presence.name = "Presence"
		# "MaraSprite" speaks as MARA: the name the content presents her lines under.
		presence.voice = String(sprite.name).trim_suffix("Sprite").to_upper()
		presence.dialogue = dialogue
		sprite.add_child(presence)
		_give_footprint(instance, sprite)
		# Their anchor answers to the same name: "mara" for MaraSprite.
		var player := instance.get_node_or_null("Player")
		if player != null and "people" in player:
			var person := presence.voice.to_lower()
			if not person in player.people:
				player.people.append(person)


## The room's small machinery, moving: belt, lamps, drips, fans (ENV-05,
## scripts/presentation/room_life.gd). Presentation only; a room without any
## gets none.
func _give_room_life(instance: Node) -> void:
	var life := RoomLife.new()
	life.name = "RoomLife"
	if not life.setup(String(instance.name)):
		life.free()
		return
	instance.add_child(life)
	life.steady = settings != null and settings.steady_camera()
	# The hero layer at the room's density at the establishing zoom.
	HeroLod.dress(instance)


## A person is somewhere: a small solid circle where they stand, so the
## player walks round them rather than through them. In the room, not under
## the sprite - a physics body should not inherit the sprite's half scale.
func _give_footprint(instance: Node, sprite: Node2D) -> void:
	var body := StaticBody2D.new()
	body.name = "%sFootprint" % sprite.name
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = FOOTPRINT_RADIUS
	shape.shape = circle
	body.add_child(shape)
	body.position = sprite.position + Vector2(0, FOOTPRINT_DROP)
	instance.add_child(body)


## Every room brings its own Player node, so the connection to it has to be
## remade each time one spawns. _wire_signals cannot do this: it is guarded to
## run exactly once, and the player it wired belonged to the previous room,
## which has since been freed.
##
## Missing this made chapters 2 and 3 unplayable in the shipped build - the
## player could walk but pressing interact did nothing, because the signal went
## to a node that no longer existed. Every test missed it, because every test
## drove InteractionController directly instead of going through the player.

func _wire_player() -> void:
	if player == null or not player.has_signal("interaction_requested"):
		return
	if not player.interaction_requested.is_connected(_on_interaction_requested):
		player.interaction_requested.connect(_on_interaction_requested)
	if player.has_signal("focus_changed") \
			and not player.focus_changed.is_connected(_on_player_focus_changed):
		player.focus_changed.connect(_on_player_focus_changed)
	if player.has_signal("interaction_missed") \
			and not player.interaction_missed.is_connected(_on_interaction_missed):
		player.interaction_missed.connect(_on_interaction_missed)
	_sync_player_controls()


func next_chapter_path() -> String:
	var index := chapter_paths.find(chapter_path)
	if index < 0 or index + 1 >= chapter_paths.size():
		return ""
	return chapter_paths[index + 1]
