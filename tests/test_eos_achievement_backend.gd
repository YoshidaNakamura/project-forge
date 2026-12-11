extends RefCounted

## EOS achievements backend (docs/EOS-BACKEND-DESIGN.md). Written by Claude
## (System Asus, 12/12/2026) before the code; the implementer must not edit it.
## The backend maps a game achievement id to its eos_id and hands it to an SDK
## adapter; anything uncertain answers false so the tracker keeps it pending.

const BACKEND_PATH := "res://scripts/app/eos_achievement_backend.gd"
const AchievementTracker := preload("res://scripts/app/achievement_tracker.gd")


class FakeSdk extends RefCounted:
	var logged_in := true
	var answer := true
	var calls: Array = []

	func is_logged_in() -> bool:
		return logged_in

	func product_user_id() -> String:
		return "puid-test" if logged_in else ""

	func unlock(eos_ids: Array) -> bool:
		calls.append(eos_ids.duplicate())
		return answer


class MuteSdk extends RefCounted:
	pass


func run(a) -> void:
	a.is_true(ResourceLoader.exists(BACKEND_PATH), "eos_achievement_backend.gd exists")
	if not ResourceLoader.exists(BACKEND_PATH):
		_wiring(a)
		return
	var Backend: Script = load(BACKEND_PATH)
	_unit(a, Backend)
	_with_tracker(a, Backend)
	_wiring(a)


func _unit(a, Backend: Script) -> void:
	a.equals(Backend.new(null).unlock("first_commit"), false, "No SDK: false")
	a.equals(Backend.new(MuteSdk.new()).unlock("first_commit"), false, "SDK without the three methods: false, no crash")
	var off := FakeSdk.new()
	off.logged_in = false
	a.equals(Backend.new(off).unlock("first_commit"), false, "Not logged in: false")
	a.equals(off.calls.size(), 0, "Not logged in: SDK unlock never called")
	var sdk := FakeSdk.new()
	var b = Backend.new(sdk)
	a.equals(b.unlock("first_commit"), true, "Logged in, known id: true")
	a.equals(sdk.calls, [["firstCommit"]], "Sends the eos_id from data/achievements.json, once")
	a.equals(b.unlock("no_such_achievement"), false, "Unknown id: false")
	a.equals(sdk.calls.size(), 1, "Unknown id: SDK not called")
	sdk.answer = false
	a.equals(b.unlock("first_commit"), false, "SDK refuses: false (stays pending)")


func _with_tracker(a, Backend: Script) -> void:
	AchievementTracker.forced = 1
	var path := "user://test_eos_backend_%d.json" % Time.get_ticks_usec()
	var tracker = AchievementTracker.new(path)
	var sdk := FakeSdk.new()
	sdk.logged_in = false
	tracker.set_backend(Backend.new(sdk))
	tracker.note_milestone(2)
	a.is_true(tracker.pending().has("first_commit"), "Logged out: first_commit waits in pending")
	sdk.logged_in = true
	tracker.flush_pending()
	a.is_true(not tracker.pending().has("first_commit"), "After login, flush_pending hands it to EOS")
	a.is_true(sdk.calls.has(["firstCommit"]), "EOS received firstCommit")
	AchievementTracker.forced = -1
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _wiring(a) -> void:
	var src: String = FileAccess.get_file_as_string("res://scripts/app/main.gd")
	a.is_true(src.contains("eos_achievement_backend.gd"), "main.gd loads the EOS backend")
	var at: int = src.find("eos_achievement_backend.gd")
	var before: String = src.substr(maxi(0, at - 400), 400) if at >= 0 else ""
	a.is_true(before.contains("AchievementTracker.enabled()"), "main.gd loads it only when AchievementTracker.enabled() (Epic build), never on itch")
