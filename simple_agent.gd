# simple_agent.gd
extends CharacterBody3D
class_name CharacterBot

@export var movement_speed: float = 2.0
@export var rotation_speed: float = 5.0
@onready var navigation_agent: NavigationAgent3D = $NavigationAgent3D
@onready var animation: AnimationPlayer = $Agent2/AnimationPlayer
@onready var area3D: Area3D = $Area3D

var has_box = false
var box: Node3D
var isBoxDelivered = false
var boxes = {}

#TODO
#Возможно необходимо добавить метод 
#поиска коробок во внутрь самого игрока
#дабы тот возвращал true для action под названием
#collect_boxes (объеденение get_box и move_box)
#таким образом он должен начать собирать все коробки.
#Вопрос только будет ли он правильно переключатсья между своими целями
#и будет ли вообще.

func _ready() -> void:
	navigation_agent.velocity_computed.connect(_on_velocity_computed)
	area3D.body_entered.connect(taked_something)
	animation.play("Idle")
	get_all_boxes()
	is_all_boxes_collected()
	
	var agent = GoapAgent.new()
	agent.init(self, [
		DeliverBoxGoal.new()
	])
		
	add_child(agent)
	
#Статус всех ящиков (Подобран/Не подобран)
func get_all_boxes():
	for _box in self.get_tree().get_nodes_in_group("boxes"):
		boxes[str(_box)] = false
		#print(boxes[str(_box)])

func is_all_boxes_collected():
	if boxes.is_empty():
		print("Словарь boxes пустой!")
		return false
	var keys = boxes.keys()
	var last_key = keys[keys.size() - 1]
	#print(boxes[last_key])
	return boxes[last_key]

#Логика столкновений
func taked_something(body: Node3D):
	if body.is_in_group("boxes"):
		has_box = true
		box = body
		boxes[str(body)] = true
		is_all_boxes_collected()
		#WorldState.set_state("has_box", true)
	if body.is_in_group("deliveryPoint"):
		isBoxDelivered = true
		if has_box:
			has_box = false
		box.remove_from_group("boxes")
		box.queue_free()
		

#Логика движения
func set_movement_target(movement_target: Vector3):
	navigation_agent.set_target_position(movement_target)
	

func _physics_process(delta: float):
	
	if has_box:
		box.position = self.position + Vector3(0,1.2,0)
		box.scale = Vector3(0.5,0.5,0.5)
	
	if navigation_agent.is_navigation_finished():
		animation.play("Idle")
		return
	
	var next_path_position: Vector3 = navigation_agent.get_next_path_position()
	var direction: Vector3 = global_position.direction_to(next_path_position)
	var new_velocity: Vector3 = direction * movement_speed
	
	# Плавный поворот в направлении движения
	if direction.length() > 0:
		var target_rotation = atan2(-direction.x, -direction.z)
		rotation.y = lerp_angle(rotation.y, target_rotation, rotation_speed * delta)
	
	if navigation_agent.avoidance_enabled:
		navigation_agent.set_velocity(new_velocity)
	else:
		_on_velocity_computed(new_velocity)
	
	animation.play("Walk")

func go_to_object(target_position: Vector3):
	navigation_agent.set_target_position(target_position) #Конечная точка маршрута

func _on_velocity_computed(safe_velocity: Vector3):
	velocity = safe_velocity
	move_and_slide()
