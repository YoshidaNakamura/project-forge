extends RefCounted

const SettingsService := preload("res://scripts/app/settings_service.gd")

const KEY_PREFIX := "project_forge.save.v1."


func write(slot: String, text: String) -> bool:
	if not OS.has_feature("web"):
		return false
	var key: String = KEY_PREFIX + slot
	var script := (
		"(function(k,t){try{localStorage.setItem(k,t);"
		+ "return localStorage.getItem(k)===t;}catch(e){return false;}})("
		+ JSON.stringify(key) + "," + JSON.stringify(text) + ")"
	)
	var value: Variant = JavaScriptBridge.eval(script, true)
	return SettingsService.js_true(value)


func read(slot: String) -> String:
	if not OS.has_feature("web"):
		return ""
	var key: String = KEY_PREFIX + slot
	var script := (
		"(function(k){try{var v=localStorage.getItem(k);"
		+ "return v===null?'':v;}catch(e){return '';}})("
		+ JSON.stringify(key) + ")"
	)
	var value: Variant = JavaScriptBridge.eval(script, true)
	if typeof(value) != TYPE_STRING:
		return ""
	return String(value)


func clear(slot: String) -> void:
	if not OS.has_feature("web"):
		return
	var key: String = KEY_PREFIX + slot
	var script := (
		"(function(k){try{localStorage.removeItem(k);}catch(e){}})("
		+ JSON.stringify(key) + ")"
	)
	JavaScriptBridge.eval(script, true)