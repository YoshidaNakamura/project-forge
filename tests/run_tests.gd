extends SceneTree

const SKIP := ["run_tests.gd", "test_assertions.gd"]
const AssertionsScript := preload("res://tests/test_assertions.gd")

## The engine errors the suite expects, by their words: the corrupt-save and
## corrupt-settings fixtures feed garbage JSON on purpose. Anything else an
## engine error, a push_error from game code, a script error - fails the run
## (R4-22: they used to scroll past a TESTS PASSED).
const EXPECTED_ERRORS := [
	"Parse JSON failed.",
	# test_save_failure_told's store refuses every write: the checkpoint
	# failure is logged, as it must be, and only these words are expected.
	"checkpoint failed: storage refused on purpose by test_save_failure_told",
]


## Every error the engine logs while the suites run. Loggers are called from
## any thread, so the list is locked.
class ErrorWatch:
	extends Logger
	var _lock := Mutex.new()
	var errors: Array[String] = []

	func _log_error(_function: String, file: String, line: int, code: String, rationale: String,
			_editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_WARNING:
			return
		var words := rationale if not rationale.is_empty() else code
		_lock.lock()
		errors.append("%s (%s:%d)" % [words, file, line])
		_lock.unlock()

	func _log_message(_message: String, _error: bool) -> void:
		pass


func _initialize() -> void:
	# The suite reads English whatever the machine's own language is: the
	# translations are loaded for the system locale before anything runs.
	TranslationServer.set_locale("en")
	var assertions := AssertionsScript.new()
	var watch := ErrorWatch.new()
	OS.add_logger(watch)
	var tests_dir := DirAccess.open("res://tests")

	if tests_dir == null:
		assertions.failures.append("Could not open res://tests")
	else:
		var files := tests_dir.get_files()
		files.sort()

		for file in files:
			if not file.begins_with("test_") or not file.ends_with(".gd") or file in SKIP:
				continue

			var suite_script := load("res://tests/%s" % file)
			if suite_script == null:
				assertions.failures.append("Could not load test suite: %s" % file)
				continue

			if not suite_script.can_instantiate():
				assertions.failures.append("test script cannot instantiate: %s" % file)
				continue

			var suite: Variant = suite_script.new()
			if not suite.has_method("run"):
				assertions.failures.append("Test suite is missing run: %s" % file)
				continue

			suite.run(assertions)

	OS.remove_logger(watch)
	for logged in watch.errors:
		if not _expected(logged):
			assertions.failures.append("Unexpected engine error: %s" % logged)

	if assertions.failures.is_empty():
		print("TESTS PASSED")
		quit(0)
	else:
		for failure in assertions.failures:
			push_error(failure)
		print("TESTS FAILED: %d" % assertions.failures.size())
		quit(1)


func _expected(logged: String) -> bool:
	for words in EXPECTED_ERRORS:
		if logged.begins_with(String(words)):
			return true
	return false
