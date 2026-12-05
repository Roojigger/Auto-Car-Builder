# block_behaviour.gd
class_name BlockBehaviour
extends Node3D

var body: VoxelBody
var instance: BlockInstance
var mesh : MeshInstance3D
var collition : CollisionShape3D


func setup(p_body: VoxelBody, p_instance: BlockInstance, p_mesh: MeshInstance3D, p_collition: CollisionShape3D) -> void:
	body = p_body
	instance = p_instance
	mesh = p_mesh
	collition = p_collition
