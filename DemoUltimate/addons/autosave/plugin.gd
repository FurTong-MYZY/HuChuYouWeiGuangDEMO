@tool
extends EditorPlugin



const INTERVAL: = 60.0
const BACKUP_DIR: = "res://.godot/autosave_backup"
const MAX_BACKUPS: = 120

var _elapsed: = 0.0

func _ready() -> void :
	set_process(true)

func _process(delta: float) -> void :
	if not Engine.is_editor_hint():
		return
	_elapsed += delta
	if _elapsed < INTERVAL:
		return
	_elapsed = 0.0
	_autosave()

func _autosave() -> void :
	if EditorInterface.has_method("is_playing_scene") and EditorInterface.is_playing_scene():
		return
	var scenes: PackedStringArray = EditorInterface.get_open_scenes()
	if scenes.is_empty():
		return
	_backup_scenes(scenes)
	if EditorInterface.has_method("save_all_scenes"):
		EditorInterface.save_all_scenes()
	elif EditorInterface.get_edited_scene_root() != null:
		EditorInterface.save_scene()
	_cleanup_backups()

func _backup_scenes(scenes: PackedStringArray) -> void :
	var abs_dir: = ProjectSettings.globalize_path(BACKUP_DIR)
	DirAccess.make_dir_recursive_absolute(abs_dir)
	var stamp: = Time.get_datetime_string_from_system(false, true).replace(":", "-")
	var millis: = Time.get_ticks_msec() % 1000
	for path in scenes:
		if not path.ends_with(".tscn") or not FileAccess.file_exists(path):
			continue
		var src: = FileAccess.open(path, FileAccess.READ)
		if src == null:
			continue
		var bytes: = src.get_buffer(src.get_length())
		src.close()
		var out_path: = "%s/%s_%s_%03d.bak" % [abs_dir, path.get_file(), stamp, millis]
		var dst: = FileAccess.open(out_path, FileAccess.WRITE)
		if dst:
			dst.store_buffer(bytes)
			dst.close()

func _cleanup_backups() -> void :
	var abs_dir: = ProjectSettings.globalize_path(BACKUP_DIR)
	var dir: = DirAccess.open(abs_dir)
	if dir == null:
		return
	var files: Array[String] = []
	dir.list_dir_begin()
	var name: = dir.get_next()
	while name != "":
		if not dir.current_is_dir() and name.ends_with(".bak"):
			files.append(abs_dir.path_join(name))
		name = dir.get_next()
	dir.list_dir_end()
	if files.size() <= MAX_BACKUPS:
		return
	files.sort()
	for i in range(files.size() - MAX_BACKUPS):
		DirAccess.remove_absolute(files[i])
