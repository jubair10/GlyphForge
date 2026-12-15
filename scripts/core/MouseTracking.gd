class_name MouseTracking


signal  stroke_finished(data: Dictionary)
var is_drawing = false
var mposes: Array[Vector2]
var timestamps: Array[float]
var stroke_time_start :=0.0
var stroke_time :=0.0

func start_stroke() -> void:
	is_drawing = true
	mposes.clear()
	timestamps.clear()
	stroke_time_start = Time.get_ticks_usec()

func add_points(pos: Vector2, ) -> void:
	if not is_drawing:
		return
	if not mposes.is_empty() and mposes[-1].distance_to(pos) < 3:
		return
		
	var elapsed_time := float(Time.get_ticks_usec() - stroke_time_start) / 1e6
	mposes.append(pos)
	timestamps.append(elapsed_time)


func  finish_stroke() -> void:
	if not is_drawing:
		return

	is_drawing = false
	var raw_points := deduplicate_points(mposes)
	var sampled = resample_points(raw_points)
	var simplified = rdp(sampled)
	var result := {
		"raw_points": mposes.duplicate(),
		"timestamps": timestamps.duplicate(),
		"sampled": sampled.duplicate(),
		"simplified": simplified.duplicate()
	}
	stroke_finished.emit(result)
	

func deduplicate_points(points: Array[Vector2], epsilon: float=0.001) -> Array[Vector2]:
	var result: Array[Vector2] = []
	for point in points:
		if result.is_empty() or result[-1].distance_to(point) > epsilon:
			result.append(point)
	return result


func get_line_equation(p1: Vector2, p2: Vector2):
	var A = p1.y - p2.y
	var B = p2.x - p1.x
	var C = p2.y*p1.x - p1.y*p2.x
	return Vector3(A, B, C)

func resample_points(points: Array[Vector2], spacing: float = 5.0) -> Array[Vector2]:
	if points.size() < 2 or spacing <= 0.0:
		return points.duplicate()

	var out: Array[Vector2] = [points[0]]
	var pos: Vector2 = points[0]
	var need: float = spacing

	for b in points.slice(1):
		var distance := pos.distance_to(b)

		while distance >= need:
			pos = pos.move_toward(b, need)
			out.append(pos)
			distance = pos.distance_to(b)
			need = spacing

		need -= distance
		pos = b
	if out[-1].distance_to(points[-1]) > 0.001:
		out.append(points[-1])
	return out


func rdp(points: Array[Vector2], epsilon: float=2) -> Array[Vector2]:	
	if points.size() <= 2:
		return points.duplicate()
	var start := points[0]
	var end := points[-1]
	var direction := end - start
	
	var pontIdx: int = -1
	var dist: float = 0
	for i in range(1, points.size()-1):
		var dist_:float 
		if direction.length_squared() < 0.000001:
			dist_ = points[i].distance_to(start)
		else:
			dist_ = abs(direction.cross(points[i]-start)) / direction.length()
			
		if dist_ > dist:
			dist = dist_
			pontIdx = i
	if dist <= epsilon:
		return [start, end]
		
	var fseg:Array[Vector2] = rdp(points.slice(0, pontIdx+1), epsilon)
	var sseg: Array[Vector2] = rdp(points.slice(pontIdx), epsilon)
	fseg.append_array(sseg.slice(1))
	return fseg
