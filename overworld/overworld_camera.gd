extends AnimatableBody3D

@export var character: CharacterController

var original_offset: Vector3
var current_offset: Vector3 = Vector3.ZERO
var char_pos: Vector3

func _ready():
	# If this is comment out, I'm experimenting :)
	# var x_rotation = deg_to_rad(-1*GlobalState.ROTATION_ANGLE[GlobalState.GameMode.OVERWORLD])
	# # Set rotation, in case I've modified it in the editor
	# camera.set_global_rotation(Vector3(x_rotation, 0.0, 0.0))
	if character == null:
		push_error("No character node is assigned to the camera!")

	# Save offset from the character and use as our "0 position" to always fix toward
	char_pos = character.global_position
	original_offset = Vector3(global_position.x - char_pos.x, global_position.y - char_pos.y, global_position.z - char_pos.z)
	current_offset = original_offset

var move_bounds = 0.5
var hidden_items = []
func _physics_process(_delta):
	char_pos = character.global_position

	# Always move the camera
	var diff = current_offset - original_offset.abs()
	if abs(diff.x) < move_bounds and abs(diff.z) < move_bounds:
		# global_position = Vector3(char_pos.x + current_offset.x, char_pos.y + current_offset.y, char_pos.z + current_offset.z)
		# For some reason, the global position of the parent being applied to the child doesn't get detected by Area3D
		global_position = Vector3(char_pos.x + current_offset.x, char_pos.y + current_offset.y, char_pos.z + current_offset.z)

	# # Make any obstructing objects (btwn camera and player) transparent
	# var space = get_world_3d().direct_space_state
	# var query = PhysicsRayQueryParameters3D.create(global_position, char_pos)
	# query.exclude = [self, character]
	# # exclude known items in case there are more, simple/dumb way to handle mult items
	# query.exclude += hidden_items
	# var result = space.intersect_ray(query)
	# if result:
	# 	print(result.collider.get_parent().name)
	# 	# hidden_items.append(result.collider)
	# 	result.collider.get_parent().hide()
