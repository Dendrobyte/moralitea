extends Node3D

func _ready() -> void:
	# Give all houses, etc. an area so we can disappear them when the camera goes in
	var overworld = get_node("ch1_overworld")
	var incl_lis = ["TeaShop", "MercDorms", "House1", "House2", "House3", "House4"]
	for node in overworld.get_children():
		if node.get_name() in incl_lis:
			add_area_3d_to_structure(node)

func add_area_3d_to_structure(node):
	var area3d = Area3D.new()
	# TODO: Give the nodes to disappear a special child and I can use nodes with that instead of
	# an inclusion list. Then I can also use that collider instead of a box shape
	var area_collider = CollisionShape3D.new()
	var collision_shape = BoxShape3D.new()
	area_collider.shape = collision_shape
	# area3d.global_position = node.global_position
	area3d.add_child(area_collider)

	area3d.body_entered.connect(_structure_area_entered.bind(node))
	area3d.body_exited.connect(_structure_area_exited.bind(node))

	node.add_child(area3d)

func _structure_area_entered(body_entered, node):
	if body_entered.name == "CameraAnimBody3D":
		print("Entered!")
		node.hide()


func _structure_area_exited(body_exited, node):
	if body_exited.name == "CameraAnimBody3D":
		print("Exited!")
		node.show()
