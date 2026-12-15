extends RigidBody2D
class_name StrokeBody


@onready var line: Line2D = $Line2D

func initialize(display_points: PackedVector2Array) -> void:
	line.points = display_points
