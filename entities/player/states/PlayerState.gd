class_name PlayerState
extends Node

var player: Player = null
var state_machine: PlayerStateMachine = null

func enter(_msg: Dictionary = {}) -> void:
	pass

func exit() -> void:
	pass

func handle_input(_event: InputEvent) -> void:
	pass

func physics_update(_delta: float) -> void:
	pass
