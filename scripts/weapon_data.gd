extends Resource
class_name WeaponData

@export var weapon_name: String = "Weapon"
@export var damage: float = 10.0
@export var attack_speed: float = 3.0 # rotations per second
@export var orbit_distance: float = 45.0
@export var weapon_color: Color = Color.WHITE
@export var weapon_length: float = 25.0
@export var weapon_width: float = 6.0
@export var knockback_force: float = 200.0
@export var cooldown: float = 0.0 # seconds between hits on same target
