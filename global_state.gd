extends Node

#### zip -j moraliteas.zip build/current_export/*
#### butler push moraliteas.zip dendrobyte/moraliteas:web --userversion 0.0.2

#### General enums as consts ####
enum GameMode {MENU, ANIMATIC, OVERWORLD, BREWING, NARRATION}
var CURRENT_GAMEMODE = GlobalState.GameMode.MENU

func set_gamemode(new_gamemode):
	CURRENT_GAMEMODE = new_gamemode

enum TEA_TYPES {NONE = -1, BULLET_GREEN, LAVENDER_MINT, OOLONG, WHITE, LEMON_GINGER, ENGLISH_BREAKFAST}
var _tea_types_strs = {
	TEA_TYPES.NONE: "NULL",
	TEA_TYPES.BULLET_GREEN: "Bullet Green",
	TEA_TYPES.LAVENDER_MINT: "Lavendar Mint",
	TEA_TYPES.OOLONG: "Oolong Tea",
	TEA_TYPES.WHITE: "White Tea",
	TEA_TYPES.LEMON_GINGER: "Lemon Ginger",
	TEA_TYPES.ENGLISH_BREAKFAST: "English Breakfast",
}

# Always pass around the type, convert to string if and when need-be
func get_tea_type_str(tea_type: TEA_TYPES):
	return _tea_types_strs[tea_type]

# We hold on to this largely for yarn nodes. This should eventually become chapter or based on how I organize the yarn files.
# Dialogues are prefixed with the scene type, but we should move to using node names
# So Overworld_Ch1 is the name of the level we load, and thus that's the current scene
var CURRENT_SCENE = ""

func set_current_scene(scene_name):
	CURRENT_SCENE = scene_name

#### High level variables for use across scenes ####
var CURRENT_CHAPTER: int = 1
func incr_current_chapter():
	CURRENT_CHAPTER = CURRENT_CHAPTER + 1

var ROTATION_ANGLE = {
	GlobalState.GameMode.OVERWORLD: 0,
	GlobalState.GameMode.BREWING: 0,
}

const BASE_TILE_SIZE = 128

var loading_state = false

# TODO: Can effectively get away with saving current chapter and current scene and ccurrent level
func save_state():
	# Save chapter and scene to file
	var save_file = FileAccess.open("user://moraliteas.save", FileAccess.WRITE)
	var state_to_save = {
		"curr_chapter": CURRENT_CHAPTER,
		"curr_scene": CURRENT_SCENE,
		"ending": WHICH_ENDING(),
	}

	# TODO: Make sure we're not just adding a bunch of lines at some point and it's overwriting the same line
	# I imagine the cursor would reset to 0 but didn't confirm in the docs
	var state_as_str = JSON.stringify(state_to_save)
	save_file.store_string(state_as_str)
	save_file.close()
	print("State saved to ", OS.get_user_data_dir())

# SSUUUPPPPEEERRR detached but I'll take it
var scene_map = {
	"Overworld": "res://overworld/overworld_ch1.tscn",
	"Brewing": "res://brewing/brewing_base_scene.tscn",
	"Narration": "res://narration/narration_base.tscn",
}
func load_state():
	if FileAccess.file_exists("user://moraliteas.save"):
		loading_state = true
		var save_file = FileAccess.open("user://moraliteas.save", FileAccess.READ)
		print(save_file.get_as_text())
		var save_data = JSON.parse_string(save_file.get_as_text())
		CURRENT_CHAPTER = save_data["curr_chapter"]
		CURRENT_SCENE = save_data["curr_scene"]

		# whatevah
		var saved_ending = save_data["ending"]
		if saved_ending == "Forg":
			FORG_ENDING = true
		if saved_ending == "Army":
			ARMY_ENDING = true

		return true
	else:
		return false

func clear_save():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://moraliteas.save"))

# THESE ARE UNUSED
# Could just increment on what's last and whatever, so for now just using CURRENT_CHAPTER
var OVERWORLD_DAY = 1 # i dont think this changes in the prototype
var BREWING_CHAPTER: int = 1 # this changes on the last "event" of brewing scene

# The "metadata" is appended if present for different dialogues for the same char images
# TODO (one day): pref list an array depending on tea qualities
var BREWING_CHAPTER_CUSTOMER_ORDER = {
	1: [
		{"name": "OldMan", "pref": TEA_TYPES.BULLET_GREEN},
		{"name": "Mercenary", "pref": TEA_TYPES.LAVENDER_MINT},
		{"name": "Forg", "pref": TEA_TYPES.BULLET_GREEN},
		{"name": "General", "pref": TEA_TYPES.OOLONG},
		{"name": "SoldierHurt", "pref": TEA_TYPES.WHITE},
		{"name": "SoldierFine", "pref": TEA_TYPES.ENGLISH_BREAKFAST}
		],
	2: [
		{"name": "OldMan", "pref": TEA_TYPES.LAVENDER_MINT}, # have him explain that white tea is the best for healing
		{"name": "General", "pref": TEA_TYPES.OOLONG}, # explicit context
		{"name": "SoldierFine", "pref": TEA_TYPES.BULLET_GREEN, "metadata": 1},
		{"name": "SoldierHurt", "pref": TEA_TYPES.WHITE, "metadata": 1},
		{"name": "SoldierHurt", "pref": TEA_TYPES.WHITE, "metadata": 2},
		{"name": "SoldierFine", "pref": TEA_TYPES.OOLONG, "metadata": 2},
		{"name": "SoldierHurt", "pref": TEA_TYPES.WHITE, "metadata": 3},
		{"name": "Forg", "pref": TEA_TYPES.WHITE},
		{"name": "SketchyFarmer", "pref": TEA_TYPES.LEMON_GINGER},
		# have the sketchy farmer come by, say something about choices mattering
		], # and so on for day 2
	3: [ # this is 3 and forg ending, all need the 3 metadata
		{"name": "OldMan", "pref": TEA_TYPES.BULLET_GREEN},
		{"name": "Mercenary", "pref": TEA_TYPES.OOLONG},
		{"name": "Forg", "pref": TEA_TYPES.BULLET_GREEN},
		{"name": "Bystander", "pref": TEA_TYPES.LAVENDER_MINT},
		{"name": "SketchyFarmer", "pref": TEA_TYPES.WHITE},
		].map(func(serve: Dictionary) -> Dictionary: return serve.merged({"metadata": 3}) if !serve.has("metadata") else serve),
	4: [ # this is 3 and army ending (conditional in the customer actions), all need the 4 metadata
		{"name": "OldMan", "pref": TEA_TYPES.ENGLISH_BREAKFAST},
		{"name": "Mercenary", "pref": TEA_TYPES.LAVENDER_MINT},
		{"name": "SoldierFine", "pref": TEA_TYPES.ENGLISH_BREAKFAST, "metadata": 41},
		{"name": "SoldierFine", "pref": TEA_TYPES.BULLET_GREEN},
		{"name": "SketchyFarmer", "pref": TEA_TYPES.OOLONG},
		].map(func(serve: Dictionary) -> Dictionary: return serve.merged({"metadata": 4})),
	5: [ # this is 5 and empty ending
		{"name": "OldMan", "pref": TEA_TYPES.BULLET_GREEN},
		{"name": "SketchyFarmer", "pref": TEA_TYPES.LEMON_GINGER},
		].map(func(serve: Dictionary) -> Dictionary: return serve.merged({"metadata": 5})),
}

# "Now whenever we run any scene in the project, this script will always be loaded."
# But does that mean it also maintains its state...?
# TODO: Just use this instead? Or just keep using big vars like above?
var game_state = {
	current_scene = null,
}

var FORG_ENDING = false
var ARMY_ENDING = false

# We'll make a yarn variable and change dialogue based on this
# For everything else, just make an alternate chapter 3 character order or something
# That would need to change if the game picked up but... well...
func WHICH_ENDING():
	if FORG_ENDING:
		return "Forg"
	if ARMY_ENDING:
		return "Army"
	else:
		return "" # TODO: technically possible?
