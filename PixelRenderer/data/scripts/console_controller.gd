extends Node
# Shows log messages. The full log is kept in a file, so that it does not fill up memory.

@onready var console: TextEdit = %Console
@onready var console_container: HBoxContainer = %ConsoleContainer
@onready var expand_console: Button = %ExpandConsole

const LOG_FILE_PATH = "user://export.log"
var console_container_expanded = false
var last_message: String = ""

func _ready():
	# Start a new log
	var log_file = FileAccess.open(LOG_FILE_PATH, FileAccess.WRITE)
	if log_file:
		last_message = "--- Export log started at: " + Time.get_datetime_string_from_system() + " ---"
		log_file.store_line(last_message)
		log_file.close()
	_update_console_view()
	expand_console.pressed.connect(_on_expand_log_button_pressed)

func _update(message: String):
	last_message = message
	if CommandLine.is_active():
		print(message)
	var log_file = FileAccess.open(LOG_FILE_PATH, FileAccess.READ_WRITE)
	if log_file:
		log_file.seek_end()
		log_file.store_line(message)
		log_file.close()
	_update_console_view()

func _on_expand_log_button_pressed():
	console_container_expanded = not console_container_expanded
	_update_console_view()

func _update_console_view():
	if console_container_expanded:
		console.text = FileAccess.get_file_as_string(LOG_FILE_PATH)
		console.scroll_vertical = console.get_line_count()
		console_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	else:
		console.text = last_message
		console_container.size_flags_vertical = 0
		console_container.custom_minimum_size.y = 30
