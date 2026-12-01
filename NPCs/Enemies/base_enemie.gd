extends RigidBody3D

#TODO:
#	DETECTION
#	NAVEGATION
#	SKILLS
#	HP
#	FACTION

#NAVEGATION:
#	ROAMING
#	INVESTIGATE
#	ATACK
#		RANGE
#		MELE
#	DEFEND
#		TAKE COVER
#		GET IN THE WAY (BLOCK / TAKE TANK THE ATAKS)
#		SUPORTIVE SKILLS

#FACTION
#	ENEMY FACTION
#	ALIE FACTIONS
#	HELP ALIE
#	ATACK ENEMIE

enum NavegationState {ROAMING, INVESTIGATE, ATACK, DEFEND}
var current_navegation_state: NavegationState = NavegationState.ROAMING

@export var nav_agent: NavigationAgent3D
@export var detection_area: Area3D
@export var roam_range: float = 30
@export var speed = 3
@export var healthpoints: HealthPoints
@export var atack_range: float = 10
@export var los_ray_cast: RayCast3D

var next_location: Vector3
var new_velosity: Vector3
var entitie_to_atack: Node3D
var last_known_position_to_atack: Vector3
var initial_position: Vector3

var oponent_entities_inside_detection_area: Array[Node3D]
var alied_entities_inside_detection_area: Array[Node3D]
var alie_entities_in_los: Array[Node3D]

var is_navegation_timer_mid_cycle: bool = false
@export var is_navegation_timer_one_shot: bool = false
var navegation_timer_time: float = 0
@export var navegation_timer_wait_time: float = 2

func _ready() -> void:
	nav_agent.target_position = Vector3(0,0,0)
	detection_area.body_entered.connect(_on_body_entered_detection_area)
	initial_position = global_position
	

func navegation_timer_timeout():
	is_navegation_timer_mid_cycle = false
	if entitie_to_atack:
		#nav_agent.target_position = character_to_attack.global_position
		#nav_agent.set_target_position(entitie_to_atack.global_position)
		nav_agent.set_target_position(last_known_position_to_atack)

	else:
		nav_agent.target_position.x = initial_position.x + randf_range(-roam_range, roam_range)
		nav_agent.target_position.z = initial_position.z + randf_range(-roam_range, roam_range)
		nav_agent.target_position.y = initial_position.y + 1
	
	next_location = nav_agent.get_next_path_position()
	new_velosity = (next_location - global_position).normalized() * speed
	
	linear_velocity.x = new_velosity.x
	linear_velocity.z = new_velosity.z
	#print("ring ring", navegation_timer_time)
	#print("nav_agent.target_position = ", nav_agent.target_position)
	#print("nav_agent.get_next_path_position() = ", nav_agent.get_next_path_position())
	#print("global_position = ", global_position)


func _on_body_entered_detection_area(body: Node3D):
	for node in body.get_children():
		if node is HealthPoints:
			#if HealthPoints.Faction == healthpoints.openent_factions.any(HealthPoints.Faction)
			#if healthpoints.oponent_factions.any(func(faction): return faction == node.parent_faction):
			if healthpoints.oponent_factions.has(node.parent_faction):
				if !oponent_entities_inside_detection_area.has(body):
					oponent_entities_inside_detection_area.append(body)
					print("oponent_entities = ",oponent_entities_inside_detection_area)
			#if !enemies_inside_detection_area.has(body) and node.Faction != healthpoints.Faction and openent_factions.any(is_alied_faction):
			#if !faction_entities_inside_detection_area.has(body):
				#faction_entities_inside_detection_area.append(body)
				#print(faction_entities_inside_detection_area)
				#print("it can bleed!!")
			
		
	#if body is RigidBody3D:
		##print("body is RigidBody3D")
##		TODO: make it work based on hp not in group
		#for group in body.get_groups():
			#if group == "Ally":
				##print("body is Ally")
				#character_to_attack = body
				#update_target_location(body.global_position)
		

func _physics_process(delta: float) -> void:
#	NAVEGATION_TIMER/
	if navegation_timer_time < navegation_timer_wait_time:
		#print("navegation_timer_time = ",navegation_timer_time)
		navegation_timer_time = navegation_timer_time + delta
		is_navegation_timer_mid_cycle = true
	elif is_navegation_timer_mid_cycle and is_navegation_timer_one_shot:
		is_navegation_timer_mid_cycle = false
		navegation_timer_timeout()
	else:
		navegation_timer_time = 0
		navegation_timer_timeout()
		
#	/NAVEGATION_TIMER
	
	for oponent_entitie in oponent_entities_inside_detection_area:
		los_ray_cast.target_position = oponent_entitie.global_position - global_position
		if !los_ray_cast.is_colliding():
			entitie_to_atack = oponent_entitie
			last_known_position_to_atack = oponent_entitie.global_position
		else:
			entitie_to_atack = null
	
#	STATE_MATCHER/
	match current_navegation_state:
		NavegationState.ROAMING:
			roam_state(delta)
		NavegationState.INVESTIGATE:
			investigate_state(delta)
		NavegationState.ATACK:
			atack_state(delta)
		NavegationState.DEFEND:
			defend_state(delta)
#	/STATE_MATCHER
var roam_time: float = 2
var roam_wait_time: float = 0
func roam_state(delta: float):
	if entitie_to_atack:
		change_navegation_state(NavegationState.INVESTIGATE)
		investigate_wait_time = 0
	
	if roam_wait_time < roam_time:
		roam_wait_time = roam_wait_time + delta
	else:
		nav_agent.target_position.x = initial_position.x + randf_range(-roam_range, roam_range)
		nav_agent.target_position.z = initial_position.z + randf_range(-roam_range, roam_range)
		nav_agent.target_position.y = initial_position.y + 1
		roam_wait_time = 0
	
	
var investigate_time: float = 5
var investigate_wait_time: float = 0
func investigate_state(delta: float):
	nav_agent.target_position = last_known_position_to_atack
	if entitie_to_atack:
		if global_position.distance_to(entitie_to_atack.global_position) < atack_range:
			change_navegation_state(NavegationState.ATACK)
	else:
		if investigate_wait_time < investigate_time:
			investigate_wait_time = investigate_wait_time + delta
		else:
			change_navegation_state(NavegationState.ROAMING)
			
func atack_state(delta: float):
	pass
	
func defend_state(delta: float):
	pass
	
func change_navegation_state(new_state) -> void:
	if current_navegation_state == new_state:
		return
		
	current_navegation_state = new_state
	print("new_state = ",new_state)
