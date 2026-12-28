extends Node
class_name InventoryController

#### Everything for stored items, converted to different game phases ####

var narrative_controller: NarrativeController
func initialize(narrative_controller_ref: NarrativeController):
	narrative_controller = narrative_controller_ref
	add_to_group("inventory_controller")
# If the strings really won't change that often, why tf do we use this??
# Why am I so wanting to use constants lol
var TEA_TYPES = GlobalState.TEA_TYPES


# Asset link to preload the teabag
# NOTE: Not sure if this is the best place for this, but the inventory does hold all the tea type stuff?
@onready var teabag_model = preload("res://assets/models/brewing/teabag.glb")
@onready var teabag_script = preload("res://brewing/teabag.gd")

# Create a new teabag from the caller, let them deal with adding it to the tree, etc.
func new_teabag(tea_type):
	var teabag_node = teabag_model.instantiate()
	teabag_node.set_script(teabag_script)
	var teabag_entity = teabag_node as Teabag
	teabag_entity.type = tea_type
	teabag_entity.type_str = GlobalState.get_tea_type_str(tea_type)

	return teabag_entity

# Chapter -> list of teas with their quantities
var num_to_info = {
	1: [
		{"type": TEA_TYPES.BULLET_GREEN, "quantity": 8},
		{"type": TEA_TYPES.LAVENDER_MINT, "quantity": 2},
		{"type": TEA_TYPES.OOLONG, "quantity": 2},
		{"type": TEA_TYPES.WHITE, "quantity": 2},
		{"type": TEA_TYPES.LEMON_GINGER, "quantity": 3},
		{"type": TEA_TYPES.ENGLISH_BREAKFAST, "quantity": 2},
		],
	2: [
		{"type": TEA_TYPES.BULLET_GREEN, "quantity": 2},
		{"type": TEA_TYPES.LAVENDER_MINT, "quantity": 27},
		{"type": TEA_TYPES.OOLONG, "quantity": 2},
		{"type": TEA_TYPES.WHITE, "quantity": 3}, # one must be saved for forg for the choice, three wounded soldiers appear
		{"type": TEA_TYPES.LEMON_GINGER, "quantity": 1},
		{"type": TEA_TYPES.ENGLISH_BREAKFAST, "quantity": 3},
		],
	3: [ # TODO: Creating alternatives for the different endings
		{"type": TEA_TYPES.BULLET_GREEN, "quantity": 12},
		{"type": TEA_TYPES.LAVENDER_MINT, "quantity": 4},
		{"type": TEA_TYPES.OOLONG, "quantity": 2},
		{"type": TEA_TYPES.WHITE, "quantity": 19},
		{"type": TEA_TYPES.LEMON_GINGER, "quantity": 14},
		{"type": TEA_TYPES.ENGLISH_BREAKFAST, "quantity": 7},
		],
}

func get_info_for_num(container_num):
	return num_to_info[GlobalState.BREWING_CHAPTER][container_num]

func get_teabag(container_num):
	var curr_info = get_info_for_num(container_num)
	if curr_info.quantity == 0:
		return null
	else:
		# This is not a distributed system
		curr_info.quantity -= 1
		num_to_info[GlobalState.BREWING_CHAPTER][container_num] = curr_info
		return curr_info

# For when old man tutorial loops
# It updates in the system, but the text doesn't update; at least it's not going to zero
func replenish(tea_type):
	var curr_inv = num_to_info[GlobalState.BREWING_CHAPTER]
	for blob in curr_inv:
		if blob["type"] == tea_type:
			blob["quantity"] += 1
			break
	num_to_info[GlobalState.BREWING_CHAPTER] = curr_inv
