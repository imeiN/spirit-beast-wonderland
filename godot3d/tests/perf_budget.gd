extends SceneTree
# 契约 24 自动化性能与资产硬预算回归门禁：
# 1. 主角模型 + 独立帽子挂件总包体 <= 1.8 MB（1,887,436 bytes），零重复整模帽子文件
# 2. export_presets.cfg 强制开启移动端纹理压缩与离线 PWA
# 3. 连续 120 帧主循环步进耗时 p95 <= 18.0 ms
# 4. 全屏并发 SubViewport <= 1
# 5. 连续切换 10 次手册与换装预览，零孤儿节点泄漏

const HERO_BUDGET_BYTES := 1887436 # 1.8 MiB

func _initialize():
	call_deferred("run")

func run():
	# 1. 资产包体预算检查
	var data_dir := ProjectSettings.globalize_path("res://data")
	var hero_bytes := 0
	var hero_files := []
	for fname in DirAccess.get_files_at(data_dir):
		if fname.begins_with("hero_") and fname.ends_with(".scn"):
			assert(not fname.contains("_hat") and not fname.contains("_cap"), "检测到未清理的冗余整模帽子文件: " + fname)
			var f := FileAccess.open(data_dir.path_join(fname), FileAccess.READ)
			hero_bytes += f.get_length()
			f.close()
			hero_files.append(fname)
		elif fname.begins_with("hat_") and fname.ends_with(".scn"):
			var f := FileAccess.open(data_dir.path_join(fname), FileAccess.READ)
			hero_bytes += f.get_length()
			f.close()
			hero_files.append(fname)
	assert(hero_files.size() == 6, "应为 3 基础主角 + 3 轻量化帽子挂件，实得 %d" % hero_files.size())
	assert(hero_bytes <= HERO_BUDGET_BYTES, "主角+帽子总包体超 1.8 MB 预算: %d bytes" % hero_bytes)

	# 2. 导出配置硬约束检查
	var preset_txt := FileAccess.get_file_as_string("res://export_presets.cfg")
	assert("vram_texture_compression/for_mobile=true" in preset_txt, "必须开启移动端 VRAM 纹理压缩")
	assert("progressive_web_app/enabled=true" in preset_txt, "必须开启离线 PWA 保活防 Safari 七天清档")

	# 3. 帧耗时 p95 + 并发 SubViewport + 零孤儿节点泄漏检查
	var scene = load("res://main.tscn").instantiate()
	var save_path := "user://perf-budget-%d.json" % OS.get_process_id()
	scene.book.save_path = save_path
	root.add_child(scene)
	scene.set_process(false)
	scene.choose("fox")
	scene.enter()
	await process_frame

	var frame_ms := []
	for i in 120:
		scene.pad.vector = Vector2(sin(i * 0.1), cos(i * 0.1)).limit_length()
		var t0 := Time.get_ticks_usec()
		scene._process(1.0 / 60.0)
		var dt_ms := float(Time.get_ticks_usec() - t0) / 1000.0
		frame_ms.append(dt_ms)
	frame_ms.sort()
	var p95_ms: float = frame_ms[int(frame_ms.size() * 0.95)]
	assert(p95_ms <= 18.0, "主循环单帧 p95 耗时超 18 ms 预算: %.3f ms" % p95_ms)

	# 连续 10 次切换手册 2.0（含 3D 预览页签）与换装，检查单 SubViewport 与孤儿零增长
	await process_frame
	var orphans_start := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var hats := ["none", "wizard_hat", "straw_hat", "scholar_cap"]
	for k in 10:
		scene.models(hats[k % hats.size()])
		scene.open_handbook_v2(1)
		assert(scene.count_active_subviewports() <= 1, "手册预览并发 SubViewport 超过 1")
		scene.handbook_2.close_handbook()
		await process_frame
	await process_frame
	var orphans_end := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	assert(orphans_end <= orphans_start, "连续切换场景存在孤儿节点泄漏: %d -> %d" % [orphans_start, orphans_end])

	for suffix in ["", ".bak", ".backup", ".tmp"]:
		var full := ProjectSettings.globalize_path(save_path + suffix)
		if FileAccess.file_exists(full):
			DirAccess.remove_absolute(full)
	scene.queue_free()
	await process_frame
	print("PASS perf_budget: hero+hats=%.2fMB (<=1.8MB), p95=%.2fms (<=18ms), subvp<=1, orphans=%d->%d" % [
		float(hero_bytes) / 1048576.0, p95_ms, orphans_start, orphans_end
	])
	quit()
