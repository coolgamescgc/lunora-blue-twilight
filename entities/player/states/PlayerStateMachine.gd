class_name PlayerStateMachine
extends Node

@export var initial_state: PlayerState
var current_state: PlayerState

func init(player_ref: Player) -> void:
	for child in get_children():
		if child is PlayerState:
			child.player = player_ref
			child.state_machine = self
	if initial_state:
		transition_to(initial_state.name)

func _unhandled_input(event: InputEvent) -> void:
	if current_state:
		current_state.handle_input(event)

func _physics_process(delta: float) -> void:
	if current_state:
		current_state.physics_update(delta)

func transition_to(target_state_name: String, msg: Dictionary = {}) -> void:
	if not has_node(target_state_name):
		push_warning("[StateMachine] Состояние не найдено: " + target_state_name)
		return
	if current_state:
		current_state.exit()
	current_state = get_node(target_state_name)
	current_state.enter(msg)
