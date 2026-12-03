extends BlockBehaviour

var joint : HingeJoint3D

var max_vel    : float = -10.0;
var torque     : float = 20.0;
var smoothing  : float = 0.99;

var target_vel : float = 0.0;

func attach_wjoint(l_joint: HingeJoint3D) -> void:
	joint = l_joint
	joint.set_flag(HingeJoint3D.FLAG_ENABLE_MOTOR, true)
	joint.set_param(HingeJoint3D.PARAM_MOTOR_MAX_IMPULSE, torque) # torque limit, tune this
	#print("Wheel: ", joint)

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	while joint == null:
		if not is_inside_tree():
			return
		await get_tree().process_frame

func _process(delta: float) -> void:
	target_vel = ((max_vel * Input.get_axis("drive_backward", "drive_forward")) * (1-smoothing)) \
					+ (target_vel * smoothing)
	
	if not joint: return
	joint.set_param(HingeJoint3D.PARAM_MOTOR_TARGET_VELOCITY, target_vel) # rad/s
	
