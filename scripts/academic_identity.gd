extends RefCounted

const BUNDLED_PATH := "res://config/academic.cfg"
const OVERRIDE_FILENAME := "academic.cfg"

var _bundled := ConfigFile.new()
var _external := ConfigFile.new()
var _external_directory := ""


func load_identity() -> void:
	var result := _bundled.load(BUNDLED_PATH)
	if result != OK:
		push_error("Academic configuration could not be loaded (%s)." % error_string(result))
	if OS.has_feature("editor") or OS.has_feature("web"):
		return
	_external_directory = OS.get_executable_path().get_base_dir()
	var override_path := _external_directory.path_join(OVERRIDE_FILENAME)
	if FileAccess.file_exists(override_path):
		result = _external.load(override_path)
		if result != OK:
			_external.clear()
			push_warning("Academic configuration beside the executable could not be read (%s)." % error_string(result))


func title(arabic: bool) -> String:
	return _localized("project", "title", arabic)


func subtitle(arabic: bool) -> String:
	return _localized("project", "subtitle", arabic)


func academic_year() -> String:
	return str(_value("project", "academic_year", ""))


func institution(key: String, arabic: bool) -> String:
	return _localized("institution", key, arabic)


func presenter(arabic: bool) -> String:
	return _localized("credits", "presented_to", arabic)


func students(arabic: bool) -> PackedStringArray:
	var names: Variant = _value("credits", "students", PackedStringArray())
	if arabic:
		names = _value("credits", "students_ar", names)
	if names is PackedStringArray or names is Array:
		return PackedStringArray(names)
	return PackedStringArray()


func logo(key: String) -> Texture2D:
	var path := str(_value("institution", key, ""))
	if path.is_empty():
		return null
	if path.begins_with("res://"):
		if ResourceLoader.exists(path, "Texture2D"):
			return ResourceLoader.load(path, "Texture2D") as Texture2D
		return null
	if path.is_relative_path():
		var base_dir := _external_directory
		if base_dir.is_empty():
			base_dir = ProjectSettings.globalize_path(BUNDLED_PATH.get_base_dir())
		path = base_dir.path_join(path)
	var source := Image.new()
	if source.load(path) == OK:
		return ImageTexture.create_from_image(source)
	push_warning("Academic logo could not be loaded from %s." % path)
	return null


func _localized(section: String, key: String, arabic: bool) -> String:
	if arabic:
		var localized := str(_value(section, key + "_ar", ""))
		if not localized.is_empty():
			return localized
	return str(_value(section, key, ""))


func _value(section: String, key: String, fallback: Variant) -> Variant:
	if _external.has_section_key(section, key):
		return _external.get_value(section, key)
	return _bundled.get_value(section, key, fallback)
