extends Node3D
class_name CustomerActions # CustomerController ...

@onready var brewing_base = get_parent()

# Start is where someone should spawn in, serve is where we serve, end is where they go (and despawn) when done
# TODO: In the future, make them go to a random untaken table position
@onready var start_pos: Vector3 = $Start.position
@onready var serve_pos: Vector3 = $Serve.position
@onready var end_pos: Vector3 = $End.position

@onready var sprite: Sprite3D = $CustomerSprite
var curr_char_idx = -1
var curr_char_obj = {} # {"name": "NAME", "pref": TEA_TYPES.PREF}
var curr_char_name: String = "":
	get():
		return customers[curr_char_idx]["name"]
var curr_char_pref: GlobalState.TEA_TYPES:
	get():
		return customers[curr_char_idx]["pref"]
var curr_char_metadata: int = 0:
	get():
		if customers[curr_char_idx].has("metadata"):
			return customers[curr_char_idx]["metadata"]
		else:
			return 0
var curr_char_being_served = false
var curr_char_served = false

signal char_dialogue_action

var customers
func _ready():
	# TODO: Load the order of customers, this will be self sustaining and we'll run dialogue of the current name, etc.
	var curr_brewing_chapter = GlobalState.CURRENT_CHAPTER
	if curr_brewing_chapter == 3:
		if GlobalState.WHICH_ENDING() == "Forg":
			customers = GlobalState.BREWING_CHAPTER_CUSTOMER_ORDER[curr_brewing_chapter]
		elif GlobalState.WHICH_ENDING() == "Army":
			customers = GlobalState.BREWING_CHAPTER_CUSTOMER_ORDER[4]
		else: # yikes but it should work
			customers = GlobalState.BREWING_CHAPTER_CUSTOMER_ORDER[5]
	else:
		customers = GlobalState.BREWING_CHAPTER_CUSTOMER_ORDER[curr_brewing_chapter]
	hide()

# This is a one-off anyway
var old_man_served_correct_thing = false
var num_hurt_soldiers_served = 0

var tween
func trigger_next_customer():
	# Tutorial loop algorithm /s
	if GlobalState.CURRENT_CHAPTER == 1 and curr_char_name == "OldMan" and old_man_served_correct_thing == false:
		return
	curr_char_idx += 1
	if curr_char_idx > len(customers) - 1:
		# Trigger next narrative screen
		# Not the best but hopefully it works
		print("Hurt soldiers served: ", num_hurt_soldiers_served)
		if GlobalState.CURRENT_CHAPTER == 2 && num_hurt_soldiers_served == 3:
			GlobalState.ARMY_ENDING = true

		GlobalState.incr_current_chapter()
		brewing_base.transition_to_narration_scene()
		return
	curr_char_being_served = true
	curr_char_served = false
	# Spawn in and move
	var img_resource = load("res://assets/drawings/" + curr_char_name + ".png")
	sprite.texture = img_resource if img_resource != null else load("res://assets/drawings/NPC_NoTexture.png")
	sprite.position = start_pos
	show()

	tween = create_tween()
	tween.tween_property(sprite, "position", serve_pos, 1.5)
	await tween.finished
	tween.kill()

	# Trigger this dialogue such that "served" is false
	# Tea type irrelevant here, just show their basic dialogue
	char_dialogue_action.emit(curr_char_name, false, null, null, curr_char_metadata)

#### https://trello.com/c/dfLlErzl ####
#### TODO-IMPORTANT: I don't like these animations here. I think it implies that we'll calculate something here.
#### We need to either pass in the tea information when they are served, and then trigger the dialogue
#### and that's based on their preferences.
#### DO NOT LET THIS GROW! After this current camera stuff at least...
#### It's just to get momentum. I'm partial to using this class to store current NPC prefs
#### I like the idea of using the event controller and having a "serve" type action that will then
#### proceed down the sequence.
#### That makes sense. I think the problem I'm seeing is the amount of back-and-forth between
#### this and the brewing scene and the tea serve tray and blah blah blah
func trigger_current_customer_served(cup_tea_type: GlobalState.TEA_TYPES):
	if curr_char_being_served:
		curr_char_served = true
		# Loop the old man
		if GlobalState.BREWING_CHAPTER == 1 && curr_char_name == "OldMan" && cup_tea_type == curr_char_pref:
			old_man_served_correct_thing = true
		elif GlobalState.BREWING_CHAPTER == 1 && curr_char_name == "OldMan" && cup_tea_type != curr_char_pref:
			# I don't want people to soft lock themselves by not knowing and wasting anything else that was it, despite that taking legitimate effort
			old_man_served_correct_thing = false
			# You hate to see it coming
			var inv_con_group = get_tree().get_nodes_in_group("inventory_controller")
			if inv_con_group.is_empty():
				push_error("NO INVENTORY CONTROLLER FOUND FOR ", self, "!")
			else:
				var inventory_controller = inv_con_group[0]
				inventory_controller.replenish(cup_tea_type)

		# If forg gets the healing (white) tea in chapter 2, we haven't served the whole army
		# A better system built around choices in general, but as this prototype has gone
		# This works :)
		if GlobalState.BREWING_CHAPTER == 2 && curr_char_name == "Forg" && cup_tea_type == curr_char_pref:
			GlobalState.FORG_ENDING = true

		# If any hurt soldier does not get their healing tea, then we solidify ending as false	
		if GlobalState.BREWING_CHAPTER == 2 && curr_char_name == "SoldierHurt" && cup_tea_type == curr_char_pref:
			print("Aided hurt soldier!")
			num_hurt_soldiers_served += 1
		# TODO: If the chapter is 2 and the pref for soldiers match, change outcome
		# If the pref for forg matches, change outcome
		char_dialogue_action.emit(curr_char_name, true, cup_tea_type, curr_char_pref, curr_char_metadata)

# We want to make sure we're only serving someone after they show up, until they leave
# This happens twice, on arrival and when served
# TODO: Don't forg-et to handle prefs here and looping. Lots to redo here.
func dialogue_finished():
	# Tutorial loop algorithm /s
	if GlobalState.BREWING_CHAPTER == 1 and curr_char_name == "OldMan" and old_man_served_correct_thing == false:
		return
	if curr_char_served:
		# TODO: See note above about calculation. We're just going with default served dialogue for current ask
			# Tutorial loop algorithm /s
		tween = create_tween()
		end_pos = get_chair_position()
		tween.tween_property(sprite, "position", end_pos, 1.5)
		await tween.finished
		tween.kill()
		add_child(sprite.duplicate())
		# TODO: Create a sprite copy of the character at this position and put it in the scene
		# Won't be interacted with again, but we can keep the name in it in case I want to do that

		# So here would be an example of using event controller to do this
		# Could think of it like potion craft serving
		# So this script, for example, would load all the NPCs and
		# the link to YarnSpinner just as all their dialogue
		trigger_next_customer()

func get_chair_position():
	var random_chair = $ChairPositions.get_children().pick_random()
	random_chair.queue_free()
	return random_chair.global_position
