extends AudioStreamPlayer

@onready var file_dialog: FileDialog = %FileDialog
@onready var playbutton: TextureButton = %Playbutton
@onready var progress_bar: ProgressBar = %ProgressBar

var playlist: Array[String] = []
var current_song_index: int = 0
var paused: bool = false

func _ready() -> void:
	finished.connect(_on_song_finished)
	playbutton.pressed.connect(_on_playbutton_pressed)

	file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_DIR
	file_dialog.access = FileDialog.ACCESS_FILESYSTEM
	file_dialog.use_native_dialog = false
	file_dialog.title = "Select Music Folder"

	progress_bar.min_value = 0
	progress_bar.max_value = 100
	progress_bar.value = 0

# Prefix unused parameter with underscore to silence warning
func _process(_delta: float) -> void:
	if playing and not stream_paused and stream:
		var current_pos = get_playback_position()
		var total_length = stream.get_length()
		if total_length > 0:
			progress_bar.value = (current_pos / total_length) * 100.0
	else:
		if stream == null:
			progress_bar.value = 0

func _on_file_dialog_confirmed() -> void:
	# Get the selected folder
	var selected_folder = file_dialog.current_dir
	if selected_folder.is_empty():
		selected_folder = file_dialog.current_path

	print("=====================================")
	print("CONFIRMED: Selected folder = ", selected_folder)
	print("=====================================")

	if selected_folder.is_empty():
		print("ERROR: No folder selected!")
		return

	# Clear the playlist and load songs recursively
	playlist.clear()
	_scan_folder_recursive(selected_folder)

	print("Total MP3 files found: ", playlist.size())
	if playlist.size() > 0:
		current_song_index = 0
		_play_current_song()
	else:
		print("No MP3 files found anywhere inside the selected folder.")

# Recursive function to scan a folder and all subfolders for .mp3 files
func _scan_folder_recursive(folder_path: String) -> void:
	var dir = DirAccess.open(folder_path)
	if not dir:
		print("ERROR: Cannot open directory: ", folder_path)
		return

	dir.list_dir_begin()
	var item = dir.get_next()
	while item != "":
		if item != "." and item != "..":
			var full_path = folder_path.path_join(item)
			if dir.current_is_dir():
				# It's a subfolder – scan it recursively
				_scan_folder_recursive(full_path)
			else:
				# It's a file – check if it's an MP3
				if item.get_extension().to_lower() == "mp3":
					playlist.append(full_path)
					print("  Found MP3: ", full_path)
		item = dir.get_next()
	dir.list_dir_end()

func _play_current_song() -> void:
	if current_song_index >= playlist.size():
		print("Playlist finished.")
		return

	var song_path = playlist[current_song_index]
	print("Loading: ", song_path)

	var file = FileAccess.open(song_path, FileAccess.READ)
	if file:
		var buffer = file.get_buffer(file.get_length())
		var audio_stream = AudioStreamMP3.new()
		audio_stream.data = buffer
		stream = audio_stream
		play()
		paused = false
		progress_bar.value = 0
		print("Now playing: ", song_path.get_file())
	else:
		print("ERROR: Could not read file: ", song_path)
		_on_song_finished()

func _on_song_finished() -> void:
	progress_bar.value = 100
	current_song_index += 1
	if current_song_index < playlist.size():
		_play_current_song()
	else:
		print("Playlist finished.")
		progress_bar.value = 0

func _on_playbutton_pressed() -> void:
	if stream:
		paused = not paused
		stream_paused = paused
		print("Pause state: ", paused)
	else:
		print("No song loaded. Select a folder first.")
