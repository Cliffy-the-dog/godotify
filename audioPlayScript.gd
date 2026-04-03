extends AudioStreamPlayer

# UI Node References
@onready var file_dialog: FileDialog = %FileDialog
@onready var play_button: TextureButton = %Playbutton
@onready var upload_button: Button = %UploadFile
@onready var progress_bar: ProgressBar = %ProgressBar

# Playlist and State
var playlist: Array[String] = []
var current_song_index: int = 0
var is_paused: bool = false

func _ready() -> void:
	# Connect Signals
	finished.connect(_on_finished)
	play_button.pressed.connect(_on_play_pressed)
	upload_button.pressed.connect(_on_upload_pressed)
	
	# Configure FileDialog for folder selection
	# Documentation: Set file_mode to MODE_OPEN_DIR to only allow selecting a directory[reference:0]
	file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_DIR
	# Documentation: Set access to ACCESS_FILESYSTEM to allow full file system access[reference:1]
	file_dialog.access = FileDialog.ACCESS_FILESYSTEM
	# Documentation: Use the 'dir_selected' signal, emitted when a directory is chosen[reference:2]
	file_dialog.dir_selected.connect(_on_folder_selected)
	
	# Initialize Progress Bar
	progress_bar.min_value = 0
	progress_bar.max_value = 100
	progress_bar.value = 0

func _on_upload_pressed() -> void:
	file_dialog.popup()

# The selected folder path is passed directly by the 'dir_selected' signal
func _on_folder_selected(folder_path: String) -> void:
	print("Selected folder: ", folder_path)
	_load_mp3s_from_folder(folder_path)
	
	if playlist.size() > 0:
		current_song_index = 0
		_play_current()
	else:
		print("No MP3 files found in the selected folder or its subfolders.")

# Recursively scan for MP3 files
func _load_mp3s_from_folder(folder_path: String) -> void:
	playlist.clear()
	# Documentation: Use DirAccess.open() to open a directory[reference:3]
	var dir = DirAccess.open(folder_path)
	if not dir:
		print("Error: Cannot open directory.")
		return

	dir.list_dir_begin()
	var item = dir.get_next()
	while item != "":
		if item != "." and item != "..":
			var full_path = folder_path.path_join(item)
			# Documentation: Use current_is_dir() to check if the item is a directory[reference:4]
			if dir.current_is_dir():
				# Recursively scan subfolders
				_load_mp3s_from_folder(full_path)
			else:
				# Only add files with a .mp3 extension (case-insensitive)
				if item.get_extension().to_lower() == "mp3":
					playlist.append(full_path)
					print("  Found MP3: ", full_path)
		item = dir.get_next()
	dir.list_dir_end()
	
	# Sort the playlist alphabetically for consistent playback order
	playlist.sort()
	print("Total MP3 files found: ", playlist.size())

# Load and play the current song
func _play_current() -> void:
	if current_song_index >= playlist.size():
		return
	
	var song_path = playlist[current_song_index]
	print("Loading: ", song_path)
	
	# Correct method for loading external MP3 files at runtime
	# Documentation: Use AudioStreamMP3.data to load an MP3 file at run-time[reference:5]
	# Documentation: The example code snippet from the official docs shows how to do this[reference:6]
	var file = FileAccess.open(song_path, FileAccess.READ)
	if file:
		var buffer = file.get_buffer(file.get_length())
		var audio_stream = AudioStreamMP3.new()
		audio_stream.data = buffer  # This is the official way to load external MP3s
		stream = audio_stream
		play()
		is_paused = false
		progress_bar.value = 0
		print("Now playing: ", song_path.get_file())
	else:
		print("Error: Could not read file.")
		_on_finished()  # Skip to next song

func _on_finished() -> void:
	progress_bar.value = 100
	current_song_index += 1
	if current_song_index < playlist.size():
		_play_current()
	else:
		print("Playlist finished.")
		progress_bar.value = 0

func _on_play_pressed() -> void:
	if stream:
		is_paused = !is_paused
		stream_paused = is_paused
		print("Pause state: ", is_paused)
	else:
		print("No song loaded. Please select a folder first.")

func _process(_delta: float) -> void:
	if playing and stream:
		var current_position = get_playback_position()
		var total_length = stream.get_length()
		if total_length > 0:
			progress_bar.value = (current_position / total_length) * 100.0
	else:
		if stream == null:
			progress_bar.value = 0
