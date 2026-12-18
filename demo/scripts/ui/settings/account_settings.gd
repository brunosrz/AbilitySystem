extends VBoxContainer

var _registering := false

@onready var _credentials: VBoxContainer = $Credentials
@onready var _status: Label = $Status
@onready var _registration: VBoxContainer = $Credentials/Registration
@onready var _submit_button: Button = $Credentials/Actions/Submit
@onready var _toggle_button: Button = $Credentials/Actions/Toggle
@onready var _date: LineEdit = $Credentials/Registration/BirthDate


func _ready() -> void:
	GameManager.connection_changed.connect(_refresh)
	_refresh(false)


func _refresh(_connected: bool) -> void:
	var signed_in := GameManager.session != null and not GameManager.username.is_empty()
	_credentials.visible = not signed_in
	$Profile.visible = signed_in
	_status.text = tr("GAME_CONNECTED") % GameManager.username if signed_in else tr("GAME_ONLINE_WELCOME")
	if signed_in:
		$Profile/Name.text = GameManager.username
		var saved: Snapshot = PersistentServer.load_snapshot("match_history")
		var history: Dictionary = saved.snapshot if saved != null else {}
		$Profile/Record.text = tr("GAME_ACCOUNT_RECORD") % [
			int(history.get("matches", 0)), int(history.get("wins", 0)),
			int(history.get("losses", 0)), int(history.get("draws", 0)),
		]


func _toggle() -> void:
	_registering = not _registering
	_registration.visible = _registering
	_submit_button.text = "GAME_CREATE_ACCOUNT" if _registering else "GAME_LOGIN"
	_toggle_button.text = "GAME_HAVE_ACCOUNT" if _registering else "GAME_CREATE_ACCOUNT"
	_status.text = tr("GAME_ONLINE_WELCOME")


func _format_date(value: String) -> void:
	var digits := ""
	for character in value:
		if character >= "0" and character <= "9" and digits.length() < 8:
			digits += character
	var formatted := digits
	if digits.length() > 2:
		formatted = digits.substr(0, 2) + "/" + digits.substr(2)
	if digits.length() > 4:
		formatted = digits.substr(0, 2) + "/" + digits.substr(2, 2) + "/" + digits.substr(4)
	if _date.text != formatted:
		_date.text = formatted
		_date.caret_column = formatted.length()


func _submit() -> void:
	var email: String = $Credentials/Email.text.strip_edges()
	var password: String = $Credentials/Password.text
	var nickname: String = $Credentials/Registration/Nickname.text.strip_edges()
	var pattern := RegEx.new()
	pattern.compile("^[^\\s@]+@[^\\s@]+\\.[^\\s@]+$")
	if pattern.search(email) == null or password.length() < 8:
		_status.text = tr("GAME_INVALID_CREDENTIAL_FIELDS")
		return
	var iso := ""
	if _registering:
		pattern.compile("^[A-Za-z0-9_]{3,24}$")
		var parts := _date.text.split("/")
		if pattern.search(nickname) == null or parts.size() != 3 or _date.text.length() != 10:
			_status.text = tr("GAME_INVALID_REGISTRATION_FIELDS")
			return
		var day := int(parts[0])
		var month := int(parts[1])
		var year := int(parts[2])
		var leap := year % 400 == 0 or (year % 4 == 0 and year % 100 != 0)
		var days := [31, 29 if leap else 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]
		if year < 1 or month < 1 or month > 12 or day < 1 or day > days[month - 1]:
			_status.text = tr("GAME_INVALID_REGISTRATION_FIELDS")
			return
		iso = "%04d-%02d-%02d" % [year, month, day]
	_submit_button.disabled = true
	_toggle_button.disabled = true
	_status.text = tr("GAME_CONNECTING")
	var error: String = await GameManager.authenticate(email, password, nickname, iso, _registering)
	_submit_button.disabled = false
	_toggle_button.disabled = false
	if not error.is_empty():
		_status.text = error
	else:
		_refresh(true)
