extends Control

signal confirmed
signal cancelled
signal dismissed

var speaker_label: Label
var body_label: RichTextLabel
var awaiting_confirmation := false


func _ready() -> void:
	_resolve_nodes()


## Characters per second for the decorative text reveal. Fast enough that
## the briefing lands in about two seconds; a dismiss skips it entirely.
const REVEAL_SPEED := 300.0
var _revealing := false
var _revealed := 0.0


func _process(delta: float) -> void:
	if not _revealing or body_label == null:
		return
	_revealed += delta * REVEAL_SPEED
	if _revealed >= body_label.get_total_character_count():
		body_label.visible_characters = -1
		_revealing = false
	else:
		body_label.visible_characters = int(_revealed)


func _begin_reveal() -> void:
	if body_label == null:
		return
	_revealed = 0.0
	body_label.visible_characters = 0
	_revealing = true


func present(speaker: String, body: String) -> void:
	_resolve_nodes()
	if speaker_label == null or body_label == null:
		return
	speaker_label.text = speaker
	body_label.text = body
	awaiting_confirmation = false
	show()
	_begin_reveal()
	UiMotion.pop(self)


func present_confirmation(interaction: Dictionary) -> void:
	_resolve_nodes()
	if speaker_label == null or body_label == null:
		return
	speaker_label.text = String(interaction.get("prompt", ""))
	body_label.text = String(interaction.get("confirmation", ""))
	awaiting_confirmation = true
	show()
	_begin_reveal()
	UiMotion.pop(self)


func dismiss() -> void:
	awaiting_confirmation = false
	hide()


func set_text_scale(scale: float) -> void:
	_resolve_nodes()
	if speaker_label != null:
		speaker_label.add_theme_font_size_override("font_size", roundi(16.0 * scale))
	if body_label != null:
		body_label.add_theme_font_size_override("normal_font_size", roundi(16.0 * scale))
		body_label.add_theme_font_size_override("bold_font_size", roundi(16.0 * scale))


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if awaiting_confirmation:
		if event.is_action_pressed("ui_accept"):
			# Clear awaiting before emit so Main sync handlers see a dismissed modal.
			dismiss()
			confirmed.emit()
			_mark_input_handled()
		elif event.is_action_pressed("ui_cancel"):
			dismiss()
			cancelled.emit()
			_mark_input_handled()
	elif event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel"):
		# Free-text / briefing: dismiss without confirming an advancing action.
		dismiss()
		dismissed.emit()
		_mark_input_handled()


func _mark_input_handled() -> void:
	var viewport := get_viewport()
	if viewport != null:
		viewport.set_input_as_handled()


func _resolve_nodes() -> void:
	if speaker_label == null:
		speaker_label = get_node_or_null("SpeakerLabel") as Label
	if body_label == null:
		body_label = get_node_or_null("BodyLabel") as RichTextLabel
