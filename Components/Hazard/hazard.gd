class_name Hazard
extends Node

#enum Faction{ALLY, ENEMY_1, ENVIRONMENT}
enum DamageType{SLASHING, PIERCING, BLUDGEONING}

@export var faction : HealthPoints.Faction #enum
@export var damage_type : DamageType #enum
@export var dmage_amount : float
