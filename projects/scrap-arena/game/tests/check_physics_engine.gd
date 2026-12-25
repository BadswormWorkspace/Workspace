extends SceneTree

# Jolt-only behavior documented in "Using Jolt Physics": a warning is emitted
# when an unsupported joint property (PinJoint3D bias) has a non-default value.

var frames := 0

func _initialize() -> void:
	print("physics_engine setting: ", ProjectSettings.get_setting("physics/3d/physics_engine"))
	var a := RigidBody3D.new()
	a.name = "A"
	var b := RigidBody3D.new()
	b.name = "B"
	b.position = Vector3(1, 0, 0)
	for body in [a, b]:
		var shape := CollisionShape3D.new()
		shape.shape = BoxShape3D.new()
		body.add_child(shape)
		root.add_child(body)
	var joint := PinJoint3D.new()
	root.add_child(joint)
	joint.node_a = joint.get_path_to(a)
	joint.node_b = joint.get_path_to(b)
	joint.set_param(PinJoint3D.PARAM_BIAS, 0.9)
	print("joint created with non-default bias")

func _process(_delta: float) -> bool:
	frames += 1
	return frames > 3
