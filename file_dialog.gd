extends FileDialog
@onready var upload_file: Button = %UploadFile

var hidden = true

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	hide()
	hidden = true





func _on_button_button_down() -> void:
	if hidden == true:
		show()
		hidden == false
	if hidden == false:
		hide()
		hidden == true
