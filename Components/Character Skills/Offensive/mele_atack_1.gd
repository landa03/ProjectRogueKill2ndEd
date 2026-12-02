class_name  CharacterAtack
extends CharacterSkill

#@export var parent: Node3D
var target: Node3D
@export var range: float = 1
@export var hazard: Hazard


func _ready() -> void:
	skill_ready()
	skill_activated_conected_callable = start_atack
	
	
func start_atack():
	if skill_owner.global_position.direction_to(target.global_position):
		print(skill_owner, " atacks ", target)
		for child in target.get_children():
			if child is HealthPoints:
				child.receive_damage(hazard.faction, hazard.damage_type, hazard.dmage_amount)
	

func _physics_process(delta: float) -> void:
	skill_physics_process(delta)
