extends Area2D
@onready var lvl_1: Node2D = $".."

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("Enemys"):
		pass
		
