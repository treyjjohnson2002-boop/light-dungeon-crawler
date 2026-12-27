class_name HUD
extends CanvasLayer
## Minimal HUD displaying player HP, XP/level, active spell, cooldowns, and level-up choices.

@onready var hp_bar: ProgressBar = $MarginContainer/VBoxContainer/StatsPanel/StatsVBox/HpBar
@onready var hp_label: Label = $MarginContainer/VBoxContainer/StatsPanel/StatsVBox/HpLabel
@onready var xp_label: Label = $MarginContainer/VBoxContainer/StatsPanel/StatsVBox/XpLabel
@onready var xp_bar: ProgressBar = $MarginContainer/VBoxContainer/StatsPanel/StatsVBox/XpBar
@onready var dash_bar: ProgressBar = $MarginContainer/VBoxContainer/StatsPanel/StatsVBox/DashBar
@onready var ranged_label: Label = $MarginContainer/VBoxContainer/StatsPanel/StatsVBox/RangedLabel
@onready var ranged_bar: ProgressBar = $MarginContainer/VBoxContainer/StatsPanel/StatsVBox/RangedBar
@onready var event_label: Label = $EventMargin/EventLabel

@onready var level_up_overlay: CenterContainer = $LevelUpOverlay
@onready var level_up_title: Label = $LevelUpOverlay/LevelUpPanel/LevelUpVBox/TitleLabel
@onready var choice_btn_1: Button = $LevelUpOverlay/LevelUpPanel/LevelUpVBox/ChoiceButton1
@onready var choice_btn_2: Button = $LevelUpOverlay/LevelUpPanel/LevelUpVBox/ChoiceButton2
@onready var choice_btn_3: Button = $LevelUpOverlay/LevelUpPanel/LevelUpVBox/ChoiceButton3

var _local_peer_id: int = 1
var _current_choices: Array = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	level_up_overlay.visible = false

	choice_btn_1.pressed.connect(func() -> void: _select_choice(0))
	choice_btn_2.pressed.connect(func() -> void: _select_choice(1))
	choice_btn_3.pressed.connect(func() -> void: _select_choice(2))

	GameState.player_health_changed.connect(_on_player_health_changed)
	GameState.player_xp_changed.connect(_on_player_xp_changed)
	GameState.player_leveled_up.connect(_on_player_leveled_up)
	GameState.player_element_changed.connect(_on_player_element_changed)
	GameState.combat_event.connect(_on_combat_event)

	var player: Player = _get_local_player()
	if player:
		if player.health:
			_on_player_health_changed(player.peer_id, player.health.current_health, player.health.max_health)
		if player.progression:
			_on_player_xp_changed(player.peer_id, player.progression.current_xp, player.progression.xp_to_next, player.progression.level)
			var spell: Dictionary = player.progression.get_active_spell_info()
			_on_player_element_changed(player.peer_id, str(spell["id"]), str(spell["label"]), spell["color"])


func _process(_delta: float) -> void:
	var player: Player = _get_local_player()
	if player:
		dash_bar.value = player.get_dash_ready_ratio() * 100.0
		ranged_bar.value = player.get_ranged_ready_ratio() * 100.0


func _unhandled_input(event: InputEvent) -> void:
	if not level_up_overlay.visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_1:
			_select_choice(0)
		elif event.keycode == KEY_2:
			_select_choice(1)
		elif event.keycode == KEY_3:
			_select_choice(2)


func _get_local_player() -> Player:
	if GameState.players.has(_local_peer_id):
		var node = GameState.players[_local_peer_id]
		if is_instance_valid(node) and node is Player:
			return node as Player
	return null


func _on_player_health_changed(peer_id: int, current: int, max_hp: int) -> void:
	if peer_id != _local_peer_id:
		return
	hp_bar.max_value = max_hp
	hp_bar.value = current
	hp_label.text = "HP: %d / %d" % [current, max_hp]


func _on_player_xp_changed(peer_id: int, current_xp: int, xp_to_next: int, level: int) -> void:
	if peer_id != _local_peer_id:
		return
	xp_bar.max_value = xp_to_next
	xp_bar.value = current_xp
	xp_label.text = "Lv %d  |  XP: %d / %d" % [level, current_xp, xp_to_next]


func _on_player_element_changed(peer_id: int, _element_id: String, label: String, color: Color) -> void:
	if peer_id != _local_peer_id:
		return
	ranged_label.text = "Spell: %s (RMB / Q swap)" % label
	ranged_label.add_theme_color_override("font_color", color.lerp(Color.WHITE, 0.25))


func _on_player_leveled_up(peer_id: int, _new_level: int) -> void:
	if peer_id != _local_peer_id:
		return
	_open_level_up_menu()


func _open_level_up_menu() -> void:
	var player: Player = _get_local_player()
	if player == null or player.progression == null:
		return
	if player.progression.pending_level_ups <= 0:
		level_up_overlay.visible = false
		get_tree().paused = false
		return

	_current_choices = player.progression.get_upgrade_choices()
	level_up_title.text = "LEVEL %d — CHOOSE AN UPGRADE" % player.progression.level

	var buttons: Array = [choice_btn_1, choice_btn_2, choice_btn_3]
	for i in range(mini(buttons.size(), _current_choices.size())):
		var choice: Dictionary = _current_choices[i]
		var btn: Button = buttons[i]
		btn.text = "[%d] %s — %s" % [i + 1, choice["title"], choice["description"]]

	level_up_overlay.visible = true
	get_tree().paused = true


func _select_choice(index: int) -> void:
	if index < 0 or index >= _current_choices.size():
		return
	var player: Player = _get_local_player()
	if player:
		player.apply_upgrade(_current_choices[index])

	if player and player.progression and player.progression.pending_level_ups > 0:
		_open_level_up_menu()
	else:
		level_up_overlay.visible = false
		get_tree().paused = false


func _on_combat_event(message: String) -> void:
	event_label.text = message
