extends RigidBody3D
class_name VoxelBody

var blocks: Array[BlockInstance] = []
var behaviours: Dictionary[Vector3i, BlockBehaviour] = {}

var wheels_joints: Dictionary[Vector3i, HingeJoint3D] = {}

func _ready() -> void:
	
	var cm_sum := Vector3.ZERO
	var total_mass := 0.0
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	
	can_sleep = false
	collision_layer = 1
	collision_mask = 1
	for block: BlockInstance in blocks:
		
		var mesh_inst = MeshInstance3D.new()
		var col_shape = CollisionShape3D.new()
		
		mesh_inst.mesh = block.type.mesh
		col_shape.shape = block.type.collision_shape
		
		var f := Vector3(block.type.footprint)
		var b := Orientation.to_basis(block.orientation)
		var center: Vector3 = Vector3(block.origin) + (b * f).abs() * 0.5
		
		var mesh_t := Transform3D(b, Vector3(block.origin) + (b * f).abs() * 0.5)
		mesh_inst.transform = mesh_t
		var col_t := Transform3D(b * Basis.from_euler(block.type.collider_rotation), Vector3(block.origin) + (b * f).abs() * 0.5)
		col_shape.transform = col_t
		
		add_child(mesh_inst)
		add_child(col_shape)
		
		total_mass += block.type.mass
		cm_sum += center * block.type.mass
		
		if block.type.behaviour_script and block.type.behaviour_script.can_instantiate():
			var behaviour = Node3D.new()
			behaviour.set_script(block.type.behaviour_script)
			behaviour.setup(self, block, mesh_inst, col_shape)
			behaviours[block.origin] = behaviour
			add_child(behaviour)
		
		if block.type is WheelBlockDefinition:
			_create_wheel(block, block.type as WheelBlockDefinition, center, b)
	
	if total_mass > 0.0:
		mass = total_mass
		center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
		center_of_mass = cm_sum / total_mass

func _create_wheel(block: BlockInstance, def: WheelBlockDefinition, center: Vector3, b: Basis) -> void:
	# Offset and axis are in block space, so rotate them with the block
	var local_pos := center + b * def.wheel_offset
	var local_axis := def.wheel_axis.normalized()

	var wheel := RigidBody3D.new()
	wheel.mass = def.wheel_mass
	wheel.can_sleep = false
	wheel.top_level = true # don't inherit the chassis transform every frame
	wheel.collision_layer = 1
	wheel.collision_mask = 1
	if block.type.tire_physics_material:
		wheel.physics_material_override = block.type.tire_physics_material
	
	var mesh_inst := MeshInstance3D.new()
	mesh_inst.mesh = def.wheel_mesh
	wheel.add_child(mesh_inst)

	var col := CollisionShape3D.new()
	col.shape = def.wheel_collision_shape
	# Cylinders point along Y by default, so line them up with the axle
	#if col.shape is CylinderShape3D:
		#col.basis = Basis(Quaternion(Vector3.UP, local_axis))
	wheel.add_child(col)

	add_child(wheel)
	wheel.global_transform = global_transform * Transform3D(b, local_pos)

	# HingeJoint3D rotates around its local Z axis
	var joint := HingeJoint3D.new()
	var joint_axis := (b * local_axis).normalized()
	joint.transform = Transform3D(Basis(Quaternion(Vector3.BACK, joint_axis)), local_pos)
	add_child(joint)
	
	joint.set_param(joint.PARAM_BIAS, 0.01)
	
	# Set the bodies last, once everything is positioned
	joint.node_a = joint.get_path_to(self)
	joint.node_b = joint.get_path_to(wheel)
	
	if behaviours[block.origin] and behaviours[block.origin].has_method("attach_wjoint"):
			behaviours[block.origin].attach_wjoint(joint)
	
	wheels_joints[block.origin] = joint
