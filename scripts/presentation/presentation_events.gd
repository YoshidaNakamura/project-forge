class_name PresentationEvents
extends Node

signal committed(event: Dictionary)
signal clue_acquired(clue_id: String)
signal threshold_changed(threshold_id: String)
signal caption_requested(text: String)
signal report_ready
signal recovery_notice(source: String)


func publish(event: Dictionary) -> void:
	committed.emit(event)
	for clue_id in event.get("grant_clues", []):
		clue_acquired.emit(clue_id)
	var threshold_id := String(event.get("threshold_id", ""))
	if not threshold_id.is_empty():
		threshold_changed.emit(threshold_id)
