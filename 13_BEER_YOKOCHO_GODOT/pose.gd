extends RefCounted
## 骨の「向き」を指定してポーズを作る小さなソルバ。
## 収録アニメに無い姿勢（いーさんの完全土下座、そば屋のドロップキック、寝転び）をコードで作るために使う。
## dirs = { 骨の名前: [先端側の子の骨の名前, モデル空間での向き(Vector3)] }
## 指定した骨は「休止姿勢での骨の向き」から目標の向きへ最小の回転で回す（ひねりは休止姿勢のまま）。
## 指定していない骨は、いまのローカル姿勢（アニメの結果）のまま親に付いていく。


## 2つのポーズ（dirs）を割合 k で混ぜる。片方にしか無い骨はそのまま使う
static func blend(a: Dictionary, b: Dictionary, k: float) -> Dictionary:
	var out := a.duplicate()
	for bone: String in b:
		if a.has(bone):
			var da: Vector3 = a[bone][1]
			var db: Vector3 = b[bone][1]
			out[bone] = [b[bone][0], da.normalized().lerp(db.normalized(), k).normalized()]
		else:
			out[bone] = b[bone]
	return out


## root_offset はルート骨（腰より上の親）の休止位置からのずらし量（モデル空間）
static func apply(sk: Skeleton3D, dirs: Dictionary, root_offset := Vector3.ZERO, root_bone := "") -> void:
	var count := sk.get_bone_count()
	var globals: Array[Transform3D] = []
	globals.resize(count)
	for i in count:
		var parent := sk.get_bone_parent(i)
		var local := Transform3D(Basis(sk.get_bone_pose_rotation(i)), sk.get_bone_pose_position(i))
		var g: Transform3D
		if parent < 0:
			g = local
		else:
			g = globals[parent] * Transform3D(Basis(), sk.get_bone_rest(i).origin if dirs.has(sk.get_bone_name(i)) else local.origin)
			g.basis = (globals[parent] * local).basis
		var name := sk.get_bone_name(i)
		if name == root_bone:
			g.origin = sk.get_bone_global_rest(i).origin + root_offset
		if dirs.has(name):
			var child := sk.find_bone(dirs[name][0])
			var rest_g := sk.get_bone_global_rest(i)
			var d0 := (sk.get_bone_global_rest(child).origin - rest_g.origin).normalized()
			var d1: Vector3 = (dirs[name][1] as Vector3).normalized()
			g.basis = Basis(_arc(d0, d1)) * rest_g.basis
		globals[i] = g
		var pl := globals[parent].affine_inverse() * g if parent >= 0 else g
		sk.set_bone_pose_position(i, pl.origin)
		sk.set_bone_pose_rotation(i, pl.basis.get_rotation_quaternion())


static func _arc(a: Vector3, b: Vector3) -> Quaternion:
	var d := a.dot(b)
	if d > 0.99999:
		return Quaternion.IDENTITY
	if d < -0.99999:
		var axis := a.cross(Vector3.RIGHT)
		if axis.length() < 0.01:
			axis = a.cross(Vector3.UP)
		return Quaternion(axis.normalized(), PI)
	return Quaternion(a.cross(b).normalized(), acos(clampf(d, -1.0, 1.0)))
