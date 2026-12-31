extends Node3D
class_name NPCManager

## Lightweight placeholder NPCManager (old `assets/models/npcs/` removed in favor of `game` pack).
## Preserves public API called by GameManager (`start_boarding`, `reset_all`) with zero missing refs.

func start_boarding(_stop_idx: int) -> void:
	pass

func reset_all() -> void:
	pass
