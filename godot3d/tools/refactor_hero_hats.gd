extends SceneTree
# 契约 24 资产管线重构工具（原生 Godot 4.8，零 Chrome/Three.js 依赖）：
# 1. 将 12 个整模复制主角（8.69 MB）拆解为：
#    - 3 套共享基础骨架（hero_fox.scn / hero_panda.scn / hero_bunny.scn），内含 Head/Crown（无帽耳朵头饰）与 Head/HatSocket（帽子挂点）
#    - 3 套轻量化独立帽子挂件（hat_wizard_hat.scn / hat_straw_hat.scn / hat_scholar_cap.scn）并导出标准 glTF 2.0 (.glb)
# 2. 对所有 MeshInstance3D 应用顶点焊接与 Godot 4.8 ARRAY_COMPRESS_DEFAULT 压缩，将主角总包体压至 1.8 MB 以内，同时严格保留全部关节支点坐标。

const HEROES := ["fox", "panda", "bunny"]
const HATS := ["wizard_hat", "straw_hat", "scholar_cap"]

static func _vkey(v: Vector3) -> String:
	return "%d,%d,%d" % [roundi(v.x * 2000.0), roundi(v.y * 2000.0), roundi(v.z * 2000.0)]

static func _tri_key(a: Vector3, b: Vector3, c: Vector3) -> String:
	var ks := [_vkey(a), _vkey(b), _vkey(c)]
	ks.sort()
	return "|".join(ks)

static func _extract_tris(mesh: Mesh) -> Array:
	var arr := mesh.surface_get_arrays(0)
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var norms: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var cols: PackedColorArray = arr[Mesh.ARRAY_COLOR]
	var idxs: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var out := []
	for i in range(0, idxs.size(), 3):
		var i0 := idxs[i]
		var i1 := idxs[i + 1]
		var i2 := idxs[i + 2]
		out.append({
			"key": _tri_key(verts[i0], verts[i1], verts[i2]),
			"v": [verts[i0], verts[i1], verts[i2]],
			"n": [norms[i0], norms[i1], norms[i2]],
			"c": [cols[i0], cols[i1], cols[i2]]
		})
	return out

static func _build_compressed_mesh(tris: Array, mat: Material) -> ArrayMesh:
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var idxs := PackedInt32Array()
	var dedup := {}
	for tri in tris:
		var vs: Array = tri.v
		var ns: Array = tri.n
		var cs: Array = tri.c
		for k in 3:
			var v: Vector3 = vs[k]
			var n: Vector3 = ns[k]
			var c: Color = cs[k]
			# 焊接同位置、同颜色且法线近似的重复顶点以降低文件体积
			var vk := "%d,%d,%d|%d,%d,%d|%02x%02x%02x" % [
				roundi(v.x * 1000.0), roundi(v.y * 1000.0), roundi(v.z * 1000.0),
				roundi(n.x * 20.0), roundi(n.y * 20.0), roundi(n.z * 20.0),
				int(round(c.r * 255.0)), int(round(c.g * 255.0)), int(round(c.b * 255.0))
			]
			var idx: int
			if dedup.has(vk):
				idx = int(dedup[vk])
			else:
				idx = verts.size()
				dedup[vk] = idx
				verts.append(v)
				norms.append(n.normalized())
				cols.append(c)
			idxs.append(idx)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_INDEX] = idxs
	var m := ArrayMesh.new()
	if not verts.is_empty():
		var flags: int = Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES | Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
		# 只启用标准属性压缩（不含多余骨骼属性）
		flags = Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, flags)
		if mat != null:
			m.surface_set_material(0, mat)
	return m

static func _compress_existing_mesh(mesh: Mesh, mat: Material) -> ArrayMesh:
	var tris := _extract_tris(mesh)
	return _build_compressed_mesh(tris, mat)

func _export_glb(node: Node3D, glb_path: String) -> bool:
	var gltf := GLTFDocument.new()
	var state := GLTFState.new()
	var err := gltf.append_from_scene(node, state)
	if err != OK:
		return false
	return gltf.write_to_filesystem(state, glb_path) == OK

func _initialize():
	var hats_dir := ProjectSettings.globalize_path("res://assets_glb/hats")
	DirAccess.make_dir_recursive_absolute(hats_dir)

	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.88

	# 1. 从 hero_fox_<hat>.scn 提取三顶独立帽子挂件（并导出标准 glTF 2.0 .glb）
	var ref_base = load("res://data/hero_fox.scn").instantiate()
	var ref_head_tris := _extract_tris(ref_base.get_node("Chest/Head").mesh)
	var ref_head_set := {}
	for t in ref_head_tris:
		ref_head_set[t.key] = true
	ref_base.free()

	for hat_id in HATS:
		var src_path := "res://data/hero_fox_%s.scn" % hat_id
		if not ResourceLoader.exists(src_path):
			print("SKIP missing ", src_path)
			continue
		var h_scene = load(src_path).instantiate()
		var h_head: MeshInstance3D = h_scene.get_node("Chest/Head")
		var h_tris := _extract_tris(h_head.mesh)
		var only_hat := []
		for t in h_tris:
			if not ref_head_set.has(t.key):
				only_hat.append(t)
		h_scene.free()

		var hat_root := Node3D.new()
		hat_root.name = "Hat_" + hat_id
		var hat_mesh_inst := MeshInstance3D.new()
		hat_mesh_inst.name = "HatMesh"
		hat_mesh_inst.mesh = _build_compressed_mesh(only_hat, mat)
		hat_mesh_inst.material_override = mat
		hat_root.add_child(hat_mesh_inst)
		hat_mesh_inst.owner = hat_root

		var packed := PackedScene.new()
		assert(packed.pack(hat_root) == OK)
		var out_scn := "res://data/hat_%s.scn" % hat_id
		assert(ResourceSaver.save(packed, out_scn, ResourceSaver.FLAG_COMPRESS) == OK)
		var glb_ok := _export_glb(hat_root, "res://assets_glb/hats/hat_%s.glb" % hat_id)
		print("Extracted hat %s: tris=%d glb=%s" % [hat_id, only_hat.size(), str(glb_ok)])
		hat_root.free()

	# 2. 重构 3 个基础主角：分离 Head 公共头部 + Head/Crown 无帽耳朵头饰 + Head/HatSocket 挂点，并压缩所有网格
	for hero_id in HEROES:
		var base_path := "res://data/hero_%s.scn" % hero_id
		var hat_ref_path := "res://data/hero_%s_wizard_hat.scn" % hero_id
		if not ResourceLoader.exists(hat_ref_path):
			print("Already refactored ", hero_id)
			continue
		var base_scene = load(base_path).instantiate()
		var hat_scene = load(hat_ref_path).instantiate()

		var base_head: MeshInstance3D = base_scene.get_node("Chest/Head")
		var hat_head: MeshInstance3D = hat_scene.get_node("Chest/Head")
		var base_head_tris := _extract_tris(base_head.mesh)
		var hat_head_tris := _extract_tris(hat_head.mesh)
		var hat_head_set := {}
		for t in hat_head_tris:
			hat_head_set[t.key] = true
		hat_scene.free()

		var common_head_tris := []
		var crown_tris := []
		for t in base_head_tris:
			if hat_head_set.has(t.key):
				common_head_tris.append(t)
			else:
				crown_tris.append(t)

		# 压缩全部部位网格（绝不改变任何节点 position / 关节坐标）
		for node in base_scene.find_children("*", "MeshInstance3D", true, false):
			var mi: MeshInstance3D = node
			if mi == base_head:
				mi.mesh = _build_compressed_mesh(common_head_tris, mat)
			else:
				mi.mesh = _compress_existing_mesh(mi.mesh, mat)
			mi.material_override = mat

		# 挂载 Crown（原版耳朵/头饰，戴帽子时自动隐藏防穿模）与 HatSocket
		if not base_head.has_node("Crown"):
			var crown := MeshInstance3D.new()
			crown.name = "Crown"
			crown.mesh = _build_compressed_mesh(crown_tris, mat)
			crown.material_override = mat
			base_head.add_child(crown)
			crown.owner = base_scene

		if not base_head.has_node("HatSocket"):
			var socket := Node3D.new()
			socket.name = "HatSocket"
			base_head.add_child(socket)
			socket.owner = base_scene

		var packed := PackedScene.new()
		assert(packed.pack(base_scene) == OK)
		assert(ResourceSaver.save(packed, base_path, ResourceSaver.FLAG_COMPRESS) == OK)
		print("Refactored %s: common_head_tris=%d crown_tris=%d" % [hero_id, common_head_tris.size(), crown_tris.size()])
		base_scene.free()

	print("DONE refactor_hero_hats")
	quit()
