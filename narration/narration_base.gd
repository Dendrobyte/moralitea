extends Control
# Base script for the narrative text we want to show
# Yarn file: Narration_All.yarn
# NOTE: Yarn feels unnecessary for the 3 (4) screens we'll need

# We'll just have all the text ready in the control node
# Depending on where we are, we can manually set where we need to be
# The nodes have the same name, and text is labeled numerically
# (We can use this to figure out the centering issue)

# Start of the game
var intro_texts = [
	"Two years after leaving the Vanguard, you once again find yourself entering the Citadel (click to continue).",
	"For over a year now, you've been aiding an Old Man run his tea shop. You've found a certain joy and peace in it.",
	"That is, until familiar signs of unrest and conspiracy begin to show themselves...",
]

# Shows after you serve all the characters on day one
var end_of_day_one_serving_texts = [
	"You have found a flow in serving tea to the various townsfolk, and word of your teas' utility spreads (click to continue).",
	"As the demons gain ground, the plants necessary for important tea are sparse and your town is at the edge of a frontier battle.",
	"You must continue as a resident of the village, yet a person of your nation too.",
]

# Will need to have another one of these, showing alternate endings
var ending_texts = [
	"You failed to listen and ended up helping neither Forg nor the army.",
	"Was it ambivalence? A paralyzation of choice? Inaction has consequences just as actions themselves do",
	"You can try again if you are unhappy with your choice, or move on accepting the consequences of your inaction",
]

# Effectively an iterator?
var all_texts = [intro_texts, end_of_day_one_serving_texts, ending_texts]
var ending_text_arrs = {
	"Forg": [
		"You chose to heal Forg's injured leg for his messenger duties.",
		"The army has lost a critical battle on the northern frontier, but Forg's duty helped save the village.",
		"You were never conscripted so you are not a traitor, but the nation knows never to trust you again.",
	],
	"Army": [
		"You chose to heal all of the wounded soldiers.",
		"The General has bestowed upon you a medal of valor and sponsors your tea shop after winning a critical battle.",
		"However, the townspeople tend to avoid you. Knowing their loss, you are left only to understand.",
	], # TODO: Overworld again
	"": ending_texts, # is this going to have anything?
}
@onready var curr_text_arr_idx = GlobalState.CURRENT_CHAPTER - 1

# Tracks index of the texts array we're in
var curr_text = 0

# List of all the text nodes
# Just doing concrete text counts for now
@onready var text_list = $TextList
@onready var text_node_1 = $TextList/One
@onready var text_node_2 = $TextList/Two
@onready var text_node_3 = $TextList/Three
@onready var cont = $TextList/Cont # TODO: Change to chapter num

var game_scene: GameScene
var final_pref

func _ready():
	_set_font_sizes()
	get_viewport().size_changed.connect(_set_font_sizes)

	if GlobalState.CURRENT_CHAPTER == 4:
		get_tree().quit(0)
		# TODO: End screen needs to be handled since we don't have it in the texts array
		return

	if curr_text_arr_idx == 2: # chapter 3 we need to "update" the text_arr to be the correct ending
		var ending = GlobalState.WHICH_ENDING()
		text_node_1.text = ending_text_arrs[ending][0]
	else:
		text_node_1.text = all_texts[curr_text_arr_idx][0]
	curr_text += 1
	cont.hide()

	text_node_2.text = ""
	text_node_3.text = ""

	if GlobalState.FORG_ENDING:
		final_pref = "Forg"
	elif GlobalState.ARMY_ENDING:
		final_pref = "Army"
	else:
		final_pref = "Ambivalent (no wins)"

	game_scene = get_parent()

func _input(event):
	if event is InputEventMouseButton and event.is_pressed():
		show_next_text_in_array(all_texts[curr_text_arr_idx])

# Once the user clicks through, set "game_stage" to "transition"
# Then for that we can switch to ending or whatever
# NOTE: I hate this. Obviously. But here we are
func show_next_text_in_array(text_arr):
	if curr_text_arr_idx == 3: # no array of texts for this, trigger end screen and just show result uniquely or something
		# TODO: Prior to making the overworld transition return, just transition to a "GAME OVER" screen
		print("game ovah")
		print(get_tree().get_class())
		get_tree().quit(0)
		pass
	elif curr_text_arr_idx == 2: # chapter 3 we need to "update" the text_arr to be the correct ending
		var ending = GlobalState.WHICH_ENDING()
		text_arr = ending_text_arrs[ending]

	if curr_text == 1:
		text_node_2.text = text_arr[1]
	if curr_text == 2:
		text_node_3.text = text_arr[2]
	if curr_text == 3:
		cont.show()
	if curr_text == 4:
		curr_text = -1
		queue_free()

		# These indices are based on the "all_texts" array for unique behavior, probably doesn't need to stick
		# This is all such specific behavior and strays far, far from the collection/creation phase I used to want
		if curr_text_arr_idx == 0:
			game_scene.transition_to_scene("res://overworld/overworld_ch1.tscn")
			GlobalState.set_current_scene("Overworld")
		elif curr_text_arr_idx == 1 or curr_text_arr_idx == 2:
			game_scene.transition_to_scene("res://brewing/brewing_base_scene.tscn")
			GlobalState.set_current_scene("Brewing")
		# This really should not be here. The above lines should use the generic transition function	
		GlobalState.save_state()

		curr_text_arr_idx += 1
	curr_text += 1

func _set_font_sizes():
	var viewport_size = get_viewport_rect()
	var vp_x = viewport_size.size.x
	var font_size = 72
	var separation = 64

	# Loosely using generic screen sizes
	match vp_x:
		_ when vp_x >= 3800:
			font_size = 72
			separation = 64
		_ when vp_x >= 1900:
			font_size = 64
			separation = 48
		_ when vp_x >= 1100:
			font_size = 48
			separation = 32
		_ when vp_x >= 0:
			font_size = 16
			separation = 4
	
	theme.default_font_size = font_size
	text_list.add_theme_constant_override("separation", separation)
	cont.add_theme_font_size_override("font_size", font_size + int(font_size / 10.0))
