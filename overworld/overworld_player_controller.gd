extends CharacterBody3D
class_name CharacterController

# Assigned in-engine
@export var speed = 10
@export var run_speed = 20
@export var offset_const = .5
@export var sprite: Sprite3D
# @export var camera: Camera3D # I don't think the character controller needs to know about the camera

# Assigned in _ready func
var narrative_controller: NarrativeController
var dialogue_runner: Node

var target_velocity = Vector3.ZERO

var bottom_center = 0 # y value representing bottom of the image
@export var popup_menu: Node3D

func _ready():
	sprite.frame = 1

	# Get the "game scene" and narrative controller nodes and quit if it fails while testing
	# TODO: If this is a pattern... constants... but rn it's just the two places
	# Or a function to attach this since the errors follow a pattern
	var game_scene: GameScene = null
	var game_scene_group = get_tree().get_nodes_in_group("game_scene")
	if game_scene_group.is_empty():
		push_error("NO GAME SCENE FOUND IN ", self, "!")
	else:
		game_scene = game_scene_group[0]
		game_scene.character_is_loaded(self)

	var narrative_controller_group = get_tree().get_nodes_in_group("narrative_controller")
	if narrative_controller_group.is_empty():
		push_error("NO NARRATIVE CONTROLLER FOUND FOR ", self, "!")
	else:
		narrative_controller = narrative_controller_group[0]

# Nullify character ref instead of errors when a node is queue_free'd
func _exit_tree():
	narrative_controller.CHARACTER_REF = null
		
var gravity = 8
func _physics_process(_delta):
	# TODO: I can apparently set_process_input(false) and set_physics_process(false)
	# to do this on the engine level? But it has to be done on a node, obviously not global
	if narrative_controller.is_in_dialogue or narrative_controller.is_in_cutscene:
		return

	var direction = Vector3.ZERO

	# I don't think I need falling logic, we don't jump
	# if not is_on_floor():
	# 	target_velocity.y -= gravity * delta

	# We want to cast the floor collision ray where they're going, not where they are, to avoid getting stuck
	var ray_offset = {
		x = 0,
		z = 0,
	}

	# TODO: Support both movements to go diagonally
	if Input.is_action_pressed("move_up"):
		direction.z -= 1
		ray_offset.z = offset_const * -1
		sprite.frame = 0
	if Input.is_action_pressed("move_down"):
		direction.z += 1
		ray_offset.z = offset_const # Moving "down" is positive in the Z direction, toward the camera
		sprite.frame = 1
	if Input.is_action_pressed("move_right"):
		direction.x += 1
		ray_offset.x = offset_const
		sprite.frame = 3
	if Input.is_action_pressed("move_left"):
		direction.x -= 1
		ray_offset.x = offset_const * -1
		sprite.frame = 2

	# If you ever need to debug without the floor
	# direction = direction.normalized()
	# target_velocity.x = direction.x * speed
	# target_velocity.z = direction.z * speed
	# velocity = target_velocity
	# move_and_slide()

	# Snap y level to ground mesh
	var space_state = get_world_3d().direct_space_state
	var ray_start = Vector3(global_position.x + ray_offset.x, global_position.y + 5, global_position.z + ray_offset.z) # Start above the player?
	var ray_end = Vector3(global_position.x + ray_offset.x, global_position.y - 10, global_position.z + ray_offset.z) # I don't think we need to go too far down?
	var query = PhysicsRayQueryParameters3D.create(ray_start, ray_end)
	query.exclude = [self]
	var result = space_state.intersect_ray(query)
	# If no result, player is attempting to walk off something
	# TODO: Mess with vector length, potentially "float" players down if not high up
	if result:
		global_position.y = result.position.y

	if direction != Vector3.ZERO and result:
		popup_menu.get_node("SubViewport/UI/Move").hide()
		direction = direction.normalized()
		# TODO: Update the sprite shown here based on direction
		# Sprint key | TODO: Change to an action (for controller support, if ever)
		if Input.is_key_pressed(KEY_SHIFT):
			popup_menu.get_node("SubViewport/UI/Run").hide()
			target_velocity.x = direction.x * run_speed
			target_velocity.z = direction.z * run_speed
		else:
			target_velocity.x = direction.x * speed
			target_velocity.z = direction.z * speed
		velocity = target_velocity
		move_and_slide()

		# Let's check to see if we're hitting something
		# Declaring here because imported envs from Blender are scenes we don't wanna change
		var last_col = get_last_slide_collision()
		if last_col:
			var last_col_name = last_col.get_collider().name
			if last_col_name == "TeaShopEnter":
				narrative_controller.transition_scenes("res://brewing/brewing_base_scene.tscn", "Brewing")
