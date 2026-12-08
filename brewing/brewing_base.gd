extends Node3D

@onready var seal_poc_scene = preload("res://seal_poc.tscn")
var seal_poc
@export var debug_mode: bool

var narrative_controller: NarrativeController
var active_customer_controller: CustomerActions

# Some fields for each brewing scene, this should be configurable with however I do the dialogue
# For example, a later chapter should have more cups / etc.
func _enter_tree():
	GlobalState.set_gamemode(GlobalState.GameMode.BREWING)

	# Modify environment in custom ways
	# TODO: Should create node groups for each one
	# For now, removing original elements and then creating new ones
	# TODO: Iteration for diff elements, now it's done manually to find a pattern
	var brewing_env = get_node("brewing_env")
	# Access via group? Or brewing base can just have an explicit reference set in the editor?
	narrative_controller = get_tree().get_root().get_node("Main").get_node("NarrativeController")

	narrative_controller.dialogue_controller.dialogue_controller_dialogue_finished.connect(brewing_dialogue_finished)

	# Wire up dialogue signals that eventually hit narrative (and thus dialogue) controller
	# We load the current chapter within this for the dialogues
	active_customer_controller = get_node("ActiveCustomer")
	active_customer_controller.char_dialogue_action.connect(trigger_character_dialogue)

	# Programmatically load nodes and attach their scripts via map ref
	# The keys are the names from Blender, the value is the script path to attach and special behavior
	var brewing_dir = "res://brewing/"
	var item_to_script = {
		"TeaCup1": brewing_dir + "teacup.gd",
		"Kettle": brewing_dir + "kettle.gd",
		"TeaCont1": brewing_dir + "tea_container.gd",
		"TeaPrep": brewing_dir + "tea_prep.gd",
		"ServeTray": brewing_dir + "tea_serve_tray.gd",
		"Burner": brewing_dir + "burner.gd",
	}

	# A lot of items have unique behavior (TeaCup gets duplicated, Kettle timer, etc.) so those are treated as exceptions
	# TODO: Why the fuck don't I do this in each item's _ready() function? Bruh
	# The order of ops is that the brewing base enters the tree, and then we call the ready function
	# on all these items. ggwp
	for item_name in item_to_script:
		var script_path = item_to_script[item_name]
		var item_script = load(script_path)
		# NOTE: This errors atm because TeaCont doesn't exist.
		var item_node = brewing_env.get_node(item_name)

		# NOTE: I'd love to move this dupe stuff into the respective ready funcs
		# but not a prio for now
		if item_name == "TeaCup1":
			var cup_node = brewing_env.get_node(item_name)
			# Generate the cup reference
			var cup_ref = cup_node.duplicate()
			cup_ref.name = cup_node.name.rstrip("0123456789")
			cup_node.queue_free()

			# Create all the cups
			var cup_x_offset = 0.8
			for i in range(0, 9):
				var new_cup = cup_ref.duplicate()
				new_cup.name = cup_ref.name + str(i)
				new_cup.position = Vector3(cup_ref.position.x + cup_x_offset * i, cup_ref.position.y, cup_ref.position.z)
				new_cup.set_script(item_script)
				add_child(new_cup)

		elif item_name == "TeaCont1":
			# Give it the 'ol cup treatment
			# TODO: Could functionize...?
			var cont_node = brewing_env.get_node(item_name)
			var cont_ref = cont_node.duplicate()
			cont_ref.name = cont_node.name.rstrip("0123456789")
			cont_node.queue_free()


			var cont_z_offset = 0.6
			var cont_y_offset = -0.9
			# second shelf is bottom shelf, primary model is middle shelf
			var shelf = 0
			var cont_on_shelf = 0
			for i in range(1, 7):
				var new_cont = cont_ref.duplicate()
				new_cont.name = cont_ref.name + str(i)
				new_cont.position = Vector3(cont_ref.position.x, cont_ref.position.y + cont_y_offset * shelf, cont_ref.position.z + cont_z_offset * cont_on_shelf)
				new_cont.set_script(item_script)
				add_child(new_cont)
				cont_on_shelf += 1

				# I'm feeling lazy
				if cont_on_shelf == 3:
					shelf += 1
					cont_on_shelf = 0
		else:
			item_node.set_script(item_script)
		# TODO: Script when interacting with the medal to zoom in?

		var medal_stand = brewing_env.get_node("MedalStand")
		if GlobalState.WHICH_ENDING() != "Army":
			medal_stand.hide()

		# For specific items, wire up signals here
		if item_name == "ServeTray":
			var tea_tray = item_node as TeaServeTray
			tea_tray.tea_served_on_tray.connect(active_customer_controller.trigger_current_customer_served)

	print("Finished loading brewing base")

# In theory, brewing base shouldn't have to change based on chapters
# That loading is done elsewhere
var brewing_player_controller: BrewingPlayer
func _ready():
	brewing_player_controller = get_node("Character")
	change_debug_text("Boil the kettle to begin serving")

	# All seal drawing is whatever
	# seal_poc = seal_poc_scene.instantiate() as SealDrawingUI
	# add_child(seal_poc)
	# seal_poc.seal_complete.connect(_seal_drawing_complete)
	# seal_poc.seal_drawing_exit.connect(brewing_player_controller.overlay_hidden)

func change_debug_text(new_text):
	get_node("Character").debug_text_label.text = new_text

# I don't mind this here, but the setup is flawed
# Something better will evolve
# TODO: For the refactor, this little setup should have its own API/script
#		Trusting this single callback func variable is... weird
var seal_match: String = "" # Name of seal to be matched
var seal_callback_func = null # Func to be called if match is success
func show_seal_ui(seal_match_name, callback_func):
	seal_poc.start_new()
	brewing_player_controller.overlay_shown()
	seal_match = seal_match_name
	seal_callback_func = callback_func

# It takes care of its own increments
# This func is also duped from game scene
# NOTE: Chapter incr and text incr are totally independent...
#		Should be combined on game state
func transition_to_narration_scene():
	var scene_path = "res://narration/narration_base.tscn"
	narrative_controller.transition_scenes(scene_path, "Narration")
	# var scene = load(scene_path)
	# var instance = scene.instantiate()
	# get_parent().add_child(instance) # gamescene.add_child(...)
	# queue_free()

# TODO: I think we should eventually move seal recognition into the UI, and have that handle
# any sort of animation, etc. and just deal with the success externally
# Probably easier to retry any sort of "failed" seals instead of opening over and over
# Literally just "if match, close_window() and overlay_hidden()"
func _seal_drawing_complete(seal_name):
	if seal_name == seal_match:
		seal_callback_func.call()
		change_debug_text("Completed seal " + seal_name + " matched expected " + seal_match)
	else:
		change_debug_text("Completed seal " + seal_name + " does not match expected " + seal_match)
	seal_match = ""
	seal_callback_func = null
	seal_poc.close_window()
	brewing_player_controller.overlay_hidden()

# To be triggered from NPC serving, etc.
# We toggle the served variable which will change what dialogue we get from yarnspinner
# Metadata is just a number right now
func trigger_character_dialogue(character_name, is_served, cup_tea_type, pref_tea_type, metadata):
	# Pass along is_served. When that's false, it's the basic dialogue and effectively serving is irrelevant.
	# Tea type is irrelevant if is_served is false
	# A customer cannot go "unserved"
	var curr_chapter_str = "Chapter" + str(GlobalState.CURRENT_CHAPTER)

	print("Triggering dialogue, metadata is: ", metadata)
	if metadata != 0:
		character_name = character_name + str(metadata)

	narrative_controller.dialogue_controller.dialogue_runner.variable_storage.set_value("$is_pref", cup_tea_type == pref_tea_type)
	narrative_controller.dialogue_controller.dialogue_runner.variable_storage.set_value("$is_served", is_served)
	narrative_controller.dialogue_controller.start_dialogue(GlobalState.CURRENT_SCENE + "_" + curr_chapter_str + "_" + character_name)

	# Ensure we can't move around / click on the items around in order to focus on dialogue
	brewing_player_controller.overlay_shown()
	# NOTE: Will need to wire up dialogue finished too

# Triggers a few different things when the dialogue wraps up
func brewing_dialogue_finished():
	# NOTE: Is... is this ok? This is kinda weird. We'll see what happens when I move shit around?
	# Active customer emits dialogue start, and then can listen for the dialogue finish
	active_customer_controller.dialogue_finished()
	brewing_player_controller.overlay_hidden()

	# TODO: This should be a reference. I just don't know if I want to hold references to each object atm?
	# Can wait for a pattern to emerge, but also to be changed when we do the event stuff and
	# maybe that'll just have the reference.
	var serve_tray = get_node("brewing_env/ServeTray") as TeaServeTray
	serve_tray.clear_tray()

func begin_customers():
	active_customer_controller.trigger_next_customer()

#### INPUT FOR DEBUGGING ####
# TODO: Extend the menu UI to "reset cups" or "insta fill cup" etc.
# I can't rely on buttons and creating more buttons
func _input(event):
	# up arrow for now. just triggers respawn, eventually will go down the list
	if event.is_action_pressed("debug_free_mouse"):
		# TODO: Technically, we'll need "escape" to become a menu thing
		if not brewing_player_controller.has_overlay:
			Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	if event.is_action_pressed("del_quit"):
		get_tree().quit()
	if event.is_action_pressed("brewing_skip"):
		print("Triggering skip")
		active_customer_controller.trigger_next_customer()
	if event.is_action_pressed("brewing_chapter_skip_forg_outcome"): # pg up
		# Set chapter to 3
		GlobalState.incr_current_chapter()
		GlobalState.FORG_ENDING = true

		# Reload the entire scene to reset things? Or just reset things?
		narrative_controller.transition_scenes("res://brewing/brewing_base_scene.tscn", "Brewing")
	if event.is_action_pressed("brewing_chapter_skip_army_outcome"): # pg down
		# Set chapter to 3
		GlobalState.incr_current_chapter()
		GlobalState.ARMY_ENDING = true

		# Reload the entire scene to reset things? Or just reset things?
		narrative_controller.transition_scenes("res://brewing/brewing_base_scene.tscn", "Brewing")
	# Just some generic thing, hopefully can be reused idk
	elif event.is_action_pressed("instant_run"):
		if get_node("TeaCup3") == null:
			print("When you're testing, you gotta not use teacup3")
		else:
			var cup_node = get_node("TeaCup3").duplicate() as TeaCup
			cup_node.name = "TeaCup999"
			cup_node.position = Vector3(cup_node.position.x, cup_node.position.y + 2, cup_node.position.z)
			add_child(cup_node)
			cup_node.is_filled = true
			cup_node.has_teabag = true
