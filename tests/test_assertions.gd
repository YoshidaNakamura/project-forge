class_name TestAssertions
extends RefCounted

var failures: Array[String] = []


func is_true(value: bool, message: String) -> void:
	if not value:
		failures.append(message)


func equals(actual: Variant, expected: Variant, message: String) -> void:
	if actual != expected:
		failures.append("%s (expected: %s, actual: %s)" % [message, expected, actual])


func has_key(value: Dictionary, key: String, message: String) -> void:
	if not value.has(key):
		failures.append("%s (missing key: %s)" % [message, key])
