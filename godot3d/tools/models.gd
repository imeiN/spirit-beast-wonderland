extends SceneTree
# 一次性转换角色，合并同一支点的颜色批次。SBM 厘米前右上 -> Godot 米右上前。
const SOURCE = ".godot/source/"
func point(f:FileAccess) -> Vector3:
	var forward = f.get_float()
	return Vector3(f.get_float(), f.get_float(), forward)

const JOINTS=["Body","ArmL","ArmR","HipL","HipR","ElbowL","ElbowR","WristL","WristR","KneeL","KneeR","AnkleL","AnkleR","Head","Eyes","Smile","Mantle"]

func articulate(model):
	var chest=Node3D.new()
	chest.name="Chest"
	chest.position.y=model.get_child(3).position.y
	model.add_child(chest)
	chest.owner=model
	for i in JOINTS.size(): model.get_child(i).name=JOINTS[i]
	for pair in [["Eyes","Head"],["Smile","Head"],["Mantle","Chest"],["Head","Chest"],["Body","Chest"]]:
		connect_joint(model,pair[0],pair[1])
	for side in ["L","R"]:
		for pair in [["Wrist","Elbow"],["Elbow","Arm"],["Ankle","Knee"],["Knee","Hip"]]:
			connect_joint(model,pair[0]+side,pair[1]+side)
		connect_joint(model,"Arm"+side,"Chest")
	for part in model.find_children("*","MeshInstance3D",true,false): part.owner=model

func connect_joint(model,child_name,parent_name):
	var child=model.get_node(child_name)
	var parent=model.get_node(parent_name)
	child.owner=null
	child.position-=parent.position
	child.reparent(parent,false)

func _initialize():
	var source = ProjectSettings.globalize_path("res://").path_join(SOURCE)
	var count = 0
	var hero_only=OS.get_environment("HERO_ONLY")=="1"
	var creatures=OS.get_environment("CREATURE_ONLY")=="1"
	for path in DirAccess.get_files_at(source):
		if creatures and not (path.begins_with("pet_") or path.begins_with("npc_")): continue
		if hero_only and not path.begins_with("hero_"): continue
		if not path.ends_with(".sbm"):
			continue
		var f = FileAccess.open(source.path_join(path), FileAccess.READ)
		assert(f.get_32() == 0x314d4253)
		var model = Node3D.new()
		model.name = path.get_basename()
		var mat = StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.vertex_color_is_srgb = true
		mat.roughness = 0.88
		for i in range(f.get_32()):
			var part = MeshInstance3D.new()
			part.name = "Part%d"%i
			part.position = point(f)*0.01
			var vertices = PackedVector3Array()
			var normals = PackedVector3Array()
			var colors = PackedColorArray()
			var indices = PackedInt32Array()
			for j in range(f.get_32()):
				var color = Color.hex((f.get_32()<<8)|255)
				var n = f.get_32()
				var m = f.get_32()
				var start = vertices.size()
				for v in n:
					vertices.append(point(f)*0.01)
					normals.append(point(f))
					colors.append(color)
				for t in m:
					indices.append(f.get_32()+start)
			var arrays = []
			arrays.resize(Mesh.ARRAY_MAX)
			arrays[Mesh.ARRAY_VERTEX] = vertices
			arrays[Mesh.ARRAY_NORMAL] = normals
			arrays[Mesh.ARRAY_COLOR] = colors
			arrays[Mesh.ARRAY_INDEX] = indices
			part.mesh = ArrayMesh.new()
			part.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
			part.material_override = mat
			model.add_child(part)
			part.owner = model
		assert(f.get_position()==f.get_length())
		if str(model.name).begins_with("hero_"): articulate(model)
		if path.begins_with("npc_") or path.begins_with("pet_"):
			assert(model.get_child_count() in [5,7])
			var bottom=INF
			for i in model.get_child_count():
				var piece=model.get_child(i)
				piece.name=["Body","Eyes","Left","Right","Crest","FootL","FootR"][i]
				bottom=minf(bottom,piece.position.y+piece.get_aabb().position.y)
			if path.begins_with("npc_"):
				for piece in model.get_children(): piece.position.y-=bottom
		var packed = PackedScene.new()
		assert(packed.pack(model)==OK)
		assert(ResourceSaver.save(packed,"res://data/"+str(model.name)+".scn",ResourceSaver.FLAG_COMPRESS)==OK)
		model.free()
		count+=1
	print("原生角色资源 ", count)
	quit(0 if count==(12 if hero_only else (21 if creatures else 39)) else 1)
