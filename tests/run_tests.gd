extends SceneTree

const SKIP := ["run_tests.gd", "test_assertions.gd"]
const AssertionsScript := preload("res://tests/test_assertions.gd")


func _initialize() -> void:
	var assertions := AssertionsScript.new()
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

	if assertions.failures.is_empty():
		print("TESTS PASSED")
		quit(0)
	else:
		for failure in assertions.failures:
			push_error(failure)
		print("TESTS FAILED: %d" % assertions.failures.size())
		quit(1)
