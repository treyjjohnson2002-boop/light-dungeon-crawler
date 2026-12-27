class_name HUD
extends CanvasLayer
## Minimal Week 1 HUD displaying player HP, cooldowns, controls, and combat events.

@onready var hp_bar: ProgressBar = $MarginContainer/VBoxContainer/StatsPanel/StatsVBox/HpBar
@onready var hp_label: Label = $MarginContainer/VBoxContainer/StatsPanel/StatsVBox/HpLabel
@onready var dash_bar: ProgressBar = $MarginContainer/VBoxContainer/StatsPanel/StatsVBox/DashBar
@onready var ranged_bar: ProgressBar = $MarginContainer/VBoxContainer/StatsPanel/StatsVBox/RangedBar
@onready var event_label: Label = $EventMargin/EventLabel

var _local_peer_id: int = 1


func _ready() -> void:
	GameState.player_health_changed.connect(_on_player_health_changed)
	GameState.combat_event.connect(_on_combat_event)

	var players: Array = GameState.get_all_players()
	if not players.is_empty():
		var player: Player = players[0] as Player
		if player and player.health:
			_on_player_health_changed(player.peer_id, player.health.current_health, player.health.max_health)


func _process(_delta: float) -> void:
	if GameState.players.has(_local_peer_id):
		var player = GameState.players[_local_peer_id]
		if is_instance_valid(player) and player is Player:
			dash_bar.value = player.get_dash_ready_ratio() * 100.0
			ranged_bar.value = player.get_ranged_ready_ratio() * 100.0


func _on_player_health_changed(peer_id: int, current: int, max_hp: int) -> void:
	if peer_id != _local_peer_id:
		return
	hp_bar.max_value = max_hp
	hp_bar.value = current
	hp_label.text = "HP: %d / %d" % [current, max_hp]


func _on_combat_event(message: String) -> void:
	event_label.text = message
