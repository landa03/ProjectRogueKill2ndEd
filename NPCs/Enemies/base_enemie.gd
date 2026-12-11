class_name NonPlayableCharacter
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
#	HELP and INFORM ALIE
#	ATACK ENEMIE

enum NavegationState {ROAMING, INVESTIGATE, ATACK, DEFEND}
var current_navegation_state: NavegationState = NavegationState.ROAMING

@export var nav_agent: NavigationAgent3D
@export var detection_area: Area3D
@export var roam_range: float = 30
@export var speed = 3
@export var healthpoints: HealthPoints
@export var los_ray_cast: RayCast3D
@export var available_atacks: Array[CharacterAtack]

var atack_range: float = 0
var next_location: Vector3
var new_velosity: Vector3
var entitie_to_atack: Node3D
var last_known_position_to_atack: Vector3
var initial_position: Vector3

var oponent_entities_inside_detection_area: Array[Node3D]
var oponent_entities_in_los: Array[Node3D]
var alied_entities_inside_detection_area: Array[Node3D]
var alied_entities_in_los: Array[Node3D]

@export var roam_time: float = 2
var roam_wait_time: float = 0

@export var investigate_time: float = 20
var investigate_wait_time: float = 0

var is_navegation_timer_mid_cycle: bool = false
@export var is_navegation_timer_one_shot: bool = false
var navegation_timer_time: float = 0
@export var navegation_timer_wait_time: float = 2

func _ready() -> void:
	nav_agent.target_position = Vector3(0,0,0)
	detection_area.body_entered.connect(_on_body_entered_detection_area)
	detection_area.body_exited.connect(_on_body_exited_detection_area)
	initial_position = global_position
	for atack in available_atacks:
		if atack.range > atack_range:
			atack_range = atack.range
	#print("atack range = ", atack_range)
	

func navegation_timer_timeout():
	is_navegation_timer_mid_cycle = false
	
	next_location = nav_agent.get_next_path_position()
	new_velosity = (next_location - global_position).normalized() * speed
	
	linear_velocity.x = new_velosity.x
	linear_velocity.z = new_velosity.z



func _on_body_entered_detection_area(body: Node3D):
	for node in body.get_children():
		if node is HealthPoints:

			if healthpoints.oponent_factions.has(node.parent_faction):
				if !oponent_entities_inside_detection_area.has(body):
					oponent_entities_inside_detection_area.append(body)
					#print("oponent_entities = ",oponent_entities_inside_detection_area)
			elif healthpoints.alied_factions.has(node.parent_faction):
				if !alied_entities_inside_detection_area.has(body) and body != self:
					alied_entities_inside_detection_area.append(body)
					#print("alied_entities = ",alied_entities_inside_detection_area)
					
func _on_body_exited_detection_area(body: Node3D):
	if oponent_entities_inside_detection_area.has(body):
		oponent_entities_inside_detection_area.erase(body)
	if oponent_entities_in_los.has(body):
		oponent_entities_in_los.erase(body)
	if alied_entities_inside_detection_area.has(body):
		alied_entities_inside_detection_area.erase(body)
	if alied_entities_in_los.has(body):
		alied_entities_in_los.erase(body)
	inform_alie(0, false)

func _physics_process(delta: float) -> void:
#	NAVEGATION_TIMER/
	if navegation_timer_time < navegation_timer_wait_time:
		navegation_timer_time = navegation_timer_time + delta
		is_navegation_timer_mid_cycle = true
	elif is_navegation_timer_mid_cycle and is_navegation_timer_one_shot:
		is_navegation_timer_mid_cycle = false
		navegation_timer_timeout()
	else:
		navegation_timer_time = 0
		navegation_timer_timeout()
#	/NAVEGATION_TIMER
	
#	DETECTION_RAY_CASTING/
	
	for alied_entitie in alied_entities_inside_detection_area:
		los_ray_cast.target_position = alied_entitie.global_position - global_position
		if !los_ray_cast.is_colliding():
			if !alied_entities_in_los.has(alied_entitie):
				alied_entities_in_los.append(alied_entitie)
		else:
			if alied_entities_in_los.has(alied_entitie):
				alied_entities_in_los.erase(alied_entitie)
				
	for oponent_entitie in oponent_entities_inside_detection_area:
		los_ray_cast.target_position = oponent_entitie.global_position - global_position
		if !los_ray_cast.is_colliding():
			print("i see enmie")
			if !oponent_entities_in_los.has(oponent_entitie):
				oponent_entities_in_los.append(oponent_entitie)
			inform_alie(delta, true)
		else:
			if oponent_entities_in_los.has(oponent_entitie):
				oponent_entities_in_los.erase(oponent_entitie)
			inform_alie(delta, false)
			
#	/DETECTION_RAY_CASTING

#	TARGET_PICKING/
	if oponent_entities_in_los.is_empty():
		entitie_to_atack = null
		
	for enemie in oponent_entities_in_los:
		if !entitie_to_atack:
			entitie_to_atack = enemie
			#print("entitie_to_atack = ", entitie_to_atack)
		elif global_position.distance_to(enemie.global_position) < global_position.distance_to(entitie_to_atack.global_position):
			entitie_to_atack = enemie
			#print("entitie_to_atack = ", entitie_to_atack)
			
	if entitie_to_atack:
		last_known_position_to_atack = entitie_to_atack.global_position
		
#	/TARGET_PICKING

	
#	STATE_MATCHER/
	match current_navegation_state:
		NavegationState.ROAMING:
			#print("...")
			roam_state(delta)
		NavegationState.INVESTIGATE:
			#print("!?")
			investigate_state(delta)
		NavegationState.ATACK:
			#print("!!!")
			atack_state(delta)
		NavegationState.DEFEND:
			defend_state(delta)
#	/STATE_MATCHER


func roam_state(delta: float) -> void:
	if entitie_to_atack:
		investigate_wait_time = 0
		#change_navegation_state(NavegationState.INVESTIGATE)
		current_navegation_state = NavegationState.INVESTIGATE
	
	if roam_wait_time < roam_time:
		roam_wait_time = roam_wait_time + delta
	else:
		nav_agent.target_position.x = initial_position.x + randf_range(-roam_range, roam_range)
		nav_agent.target_position.z = initial_position.z + randf_range(-roam_range, roam_range)
		nav_agent.target_position.y = initial_position.y + 1
		roam_wait_time = 0
	
	

func investigate_state(delta: float) -> void:
	nav_agent.target_position = last_known_position_to_atack
	if entitie_to_atack:
		if global_position.distance_to(entitie_to_atack.global_position) <= atack_range:
			#change_navegation_state(NavegationState.ATACK)
			current_navegation_state = NavegationState.ATACK
	else:
		if investigate_wait_time < investigate_time:
			investigate_wait_time = investigate_wait_time + delta
		else:
			print("wellp, back to roaming")
			#change_navegation_state(NavegationState.ROAMING)
			current_navegation_state = NavegationState.ROAMING


func atack_state(delta: float) -> void:
	if !entitie_to_atack:
		#change_navegation_state(NavegationState.INVESTIGATE)
		current_navegation_state = NavegationState.INVESTIGATE
		#if global_position.distance_to(entitie_to_atack.global_position) <= atack.range:
			#if atack.is_skill_available:
	elif global_position.distance_to(entitie_to_atack.global_position) > atack_range:
		#change_navegation_state(NavegationState.INVESTIGATE)
		current_navegation_state = NavegationState.INVESTIGATE
	else:
		for atack in available_atacks:
			nav_agent.target_desired_distance = atack_range
			atack.target = entitie_to_atack
			atack.activate_skill(delta)
	
func defend_state(delta: float) -> void:
	pass
	
#	es como pasar una bola
#	deveria pasar cuando empiesa o deja de detectar a un enemigo
#	cuando deja de detectar un enemigo le pide una revision a su informado para eliminar la entidad de la lista de detectados o agregarlo
#	TODO: averiguar como almacenar y eliminar entidades detectadas por un informante
#	cuando informe a un aliado, debera revisar la info de su aliado
func inform_alie(delta: float, is_informing: bool) -> void:
	for alied_entitie in alied_entities_in_los:
		if alied_entitie is NonPlayableCharacter:
			#print("iwuiwui")
			if is_informing:
				for oponent_entitie in oponent_entities_in_los:
					if !alied_entitie.oponent_entities_in_los.has(oponent_entitie):
						alied_entitie.oponent_entities_in_los.append(oponent_entitie)
			else:
				print("poop")
				for oponent_entitie in alied_entitie.oponent_entities_in_los:
					if !alied_entitie.oponent_entities_inside_detection_area.has(oponent_entitie):
						alied_entitie.oponent_entities_in_los.erase(oponent_entitie)
						
				for oponent_entitie in oponent_entities_in_los:
					if !oponent_entities_inside_detection_area.has(oponent_entitie):
						oponent_entities_in_los.erase(oponent_entitie)
				
				#for oponent_entitie in alied_entitie.oponent_entities_in_los:
					#if !oponent_entities_in_los.has(oponent_entitie):
						#oponent_entities_in_los.append(oponent_entitie)
						#if !alied_entitie.oponent_entities_inside_detection_area.has(oponent_entitie) and alied_entitie.oponent_entities_in_los.has(oponent_entitie):
							#alied_entitie.oponent_entities_in_los.erase(oponent_entitie)
				#for oponent_entitie in oponent_entities_in_los:
					#if !oponent_entities_inside_detection_area.has(oponent_entitie):
						#oponent_entities_in_los.erase(oponent_entitie)
