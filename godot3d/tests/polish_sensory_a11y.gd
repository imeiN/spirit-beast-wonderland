extends SceneTree
# 美术氛围、零包体程序化音效、色觉友好纹样与减少动效回归测试（契约 24 + 25）。

const SanctuaryScript = preload("res://scripts/sanctuary/sanctuary_controller.gd")
const SfxScript = preload("res://scripts/core/sfx_synth.gd")
const BoardBattleScript = preload("res://scripts/core/board_battle_engine.gd")
const BossBoardScene = preload("res://ui/boss_board_layer.tscn")
const WorkbenchScene = preload("res://ui/workbench_layer.tscn")
const BookScript = preload("res://scripts/book.gd")
const UiFontScript = preload("res://scripts/core/ui_font.gd")

func _initialize():
	call_deferred("run")

func run():
	# 1. 验证全部 8 座秘境（RD01–RD08）具备差异化主题色板、室内氛围光、动态雕塑机关与 reduced_motion 冻结 + 零孤儿泄漏
	await process_frame
	var orphans_before: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var seen_themes: Dictionary = {}
	for i in range(1, 9):
		var sid: String = "RD0%d" % i
		var path: String = "res://data/sanctuary_rd0%d.json" % i
		var sc = SanctuaryScript.new()
		root.add_child(sc)
		assert(sc.setup(path, null, {}, "fox", "none"), "%s 初始化失败" % sid)
		var info: Dictionary = sc.get_theme_info()
		var tid: String = str(info.get("theme_id", ""))
		assert(tid != "", "%s 主题 ID 为空" % sid)
		assert(not seen_themes.has(tid), "%s 主题 ID 重复: %s" % [sid, tid])
		seen_themes[tid] = true
		assert(int(info.get("animated_count", 0)) >= 1, "%s 应至少有 1 处动态雕塑机关" % sid)
		var lights: Array = sc.find_children("RoomAtmosphereLight", "OmniLight3D", true, false)
		assert(lights.size() == int(info.get("room_count", 0)), "%s 每个房间应有独立氛围 OmniLight3D" % sid)
		assert(sc.sanctuary_cam != null and sc.sanctuary_cam.environment != null and sc.sanctuary_cam.environment.background_mode == Environment.BG_COLOR, "%s 室内相机应使用独立室内暗色背景" % sid)

		# 验证常态动画运转与 reduced_motion 严格冻结（进入首个室内即有可见动态雕塑）
		sc.set_reduced_motion(false)
		sc._process(0.5)
		var visible_anim: Node3D = null
		for item in sc.animated_props:
			var nd: Node3D = item.node
			if is_instance_valid(nd) and nd.is_visible_in_tree():
				visible_anim = nd
				break
		assert(visible_anim != null, "%s 入口室应有可见动态建筑雕塑" % sid)
		assert(absf(visible_anim.rotation.y) > 0.01, "%s 常态下雕塑应柔和旋转" % sid)
		sc.set_reduced_motion(true)
		assert(is_zero_approx(visible_anim.rotation.y), "%s 开启 reduced_motion 应立即归零冻结" % sid)
		sc._process(0.5)
		assert(is_zero_approx(visible_anim.rotation.y), "%s reduced_motion 下步进不应发生位移/旋转" % sid)

		# 额外验证 RD02_R02 五灯实景灯泡同步点亮，以及 RD03/RD07/RD08 动态 3D 机关响应
		if sid == "RD02":
			assert(sc.rd02_lamp_bulbs.size() == 5, "RD02 应构建 5 枚实景风灯球")
			sc.flip_rd02_lamp_pair(0, 1)
			var b0_mat: StandardMaterial3D = sc.rd02_lamp_bulbs[0].mesh.material
			assert(b0_mat.emission_energy_multiplier > 1.0, "RD02 翻转风灯后 3D 灯泡应实时发亮")
		elif sid == "RD03":
			sc.solve_rd03_ternary_scale([4, 4, 1])
			assert(absf(sc.rd03_scale_beam.rotation.z) > 0.1, "RD03 未解时天平梁应倾斜")
			sc.solve_rd03_ternary_scale([3, 3, 3])
			assert(is_zero_approx(sc.rd03_scale_beam.rotation.z), "RD03 三分法解开后天平梁应归平")
		elif sid == "RD07":
			sc.solve_rd07_glide("low")
			var low_y: float = sc.rd07_glide_vane.position.y
			sc.solve_rd07_glide("high")
			assert(sc.rd07_glide_vane.position.y > low_y + 0.5, "RD07 切换高空滑翔后风翼应显著升高")
		elif sid == "RD08":
			sc.solve_rd08_buoyancy(14)
			var sink_y: float = sc.rd08_buoyancy_dais.position.y
			sc.solve_rd08_buoyancy(12)
			assert(sc.rd08_buoyancy_dais.position.y > sink_y + 0.25, "RD08 浮力配平后盐晶台应上浮")
			sc.solve_rd08_four_wings([4, 4, 2, 3])
			var w0_mat: StandardMaterial3D = sc.rd08_wing_fins[0].mesh.material
			assert(w0_mat.emission_energy_multiplier > 1.0, "RD08 四翼配平后 4 枚晶翼应发金光")

		sc.queue_free()
		await process_frame

	assert(seen_themes.size() == 8, "8 座秘境必须拥有 8 套互异主题，实得 %d" % seen_themes.size())
	await process_frame
	var orphans_after: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	assert(orphans_after <= orphans_before, "8 座秘境切换释放存在孤儿节点泄漏: %d -> %d" % [orphans_before, orphans_after])

	# 2. 验证 SfxSynth 零外部资源程序化波形合成、缓存复用与静音闸门
	SfxScript.clear_cache()
	SfxScript.reset_stats()
	SfxScript.set_enabled(true)
	for cue in SfxScript.ALL_CUES:
		var w1: AudioStreamWAV = SfxScript.build_cue_wav(str(cue), 0)
		assert(w1 != null and w1.format == AudioStreamWAV.FORMAT_16_BITS, "音效 %s 必须生成 16-bit PCM" % cue)
		assert(w1.mix_rate == SfxScript.MIX_RATE and w1.data.size() >= 512, "音效 %s 波形数据异常" % cue)
		var w2: AudioStreamWAV = SfxScript.build_cue_wav(str(cue), 0)
		assert(w1 == w2, "音效 %s 应命中内存缓存" % cue)
	SfxScript.play("beacon_ignite")
	assert(SfxScript.play_count == 1 and SfxScript.last_cue == "beacon_ignite", "开启音效时应触发遥测计数")
	SfxScript.set_enabled(false)
	SfxScript.play("click")
	assert(SfxScript.play_count == 1, "关闭音效后不应触发任何播放")
	SfxScript.set_enabled(true)
	SfxScript.clear_cache()

	# 3. 验证 3×4 首领棋盘与反证台双通道几何图形 + 色觉友好高对比模式
	var bb = BossBoardScene.instantiate()
	root.add_child(bb)
	var eng = BoardBattleScript.new(BoardBattleScript.PRESET_BG01_3X4, [], true)
	bb.open_battle(eng)
	var all_text_std := ""
	for item in bb.cell_buttons:
		all_text_std += str(item.btn.text) + "|"
	assert("★主角" in all_text_std and "◆回声钟" in all_text_std and "○安全格" in all_text_std, "标准模式需具备几何双通道符号")
	bb.set_colorblind_patterns(true)
	var all_text_cb := ""
	for item in bb.cell_buttons:
		all_text_cb += str(item.btn.text) + "|"
	assert("[★主角]" in all_text_cb and "[◆回声钟]" in all_text_cb and "[○安全]" in all_text_cb, "色觉友好模式需显示高对比几何标识")
	bb.queue_free()

	var wb = WorkbenchScene.instantiate()
	root.add_child(wb)
	wb.open_workbench()
	wb.set_colorblind_patterns(true)
	var has_shape := false
	for bc in wb.beat_cells:
		var t: String = str(bc.label.text)
		if "◇暗" in t or "●" in t:
			has_shape = true
			break
	assert(has_shape, "反证台 12 拍圆环格需包含几何符号")
	wb.queue_free()

	# 4. 验证 save-v2 新无障碍偏好（reduced_motion / colorblind_patterns / sfx_enabled）落盘与备份导出/导入无损
	var save_path := "user://polish-a11y-%d.json" % OS.get_process_id()
	var b1 = BookScript.new()
	b1.save_path = save_path
	b1.restore()
	var acc1: Dictionary = b1.accessibility()
	acc1["reduced_motion"] = true
	acc1["colorblind_patterns"] = true
	acc1["sfx_enabled"] = false
	b1.save()

	var b2 = BookScript.new()
	b2.save_path = save_path
	b2.restore()
	var acc2: Dictionary = b2.accessibility()
	assert(bool(acc2.get("reduced_motion", false)) == true, "reduced_motion 落盘丢失")
	assert(bool(acc2.get("colorblind_patterns", false)) == true, "colorblind_patterns 落盘丢失")
	assert(bool(acc2.get("sfx_enabled", true)) == false, "sfx_enabled 落盘丢失")

	var backup_json: String = b2.export_backup_json()
	var b3 = BookScript.new()
	b3.save_path = save_path + ".reimp"
	var imp: Dictionary = b3.import_backup_json(backup_json)
	assert(bool(imp.get("ok", false)), "含新无障碍字段的备份导入失败: %s" % str(imp))
	assert(bool(b3.accessibility().get("colorblind_patterns", false)) == true, "备份导入后 colorblind_patterns 丢失")
	assert(bool(b3.accessibility().get("sfx_enabled", true)) == false, "备份导入后 sfx_enabled 丢失")

	for p in [save_path, save_path + ".reimp"]:
		for suffix in ["", ".bak", ".backup", ".tmp"]:
			var full := ProjectSettings.globalize_path(p + suffix)
			if FileAccess.file_exists(full):
				DirAccess.remove_absolute(full)

	var f_var: FontVariation = UiFontScript.get_font()
	assert(f_var != null and f_var.fallbacks.size() >= 3 and f_var.fallbacks[2] is SystemFont, "UiFont 应挂载 reader_part2 + reader_sym + SystemFont 三级回退字体")
	UiFontScript.clear_cache()

	await process_frame
	print("PASS polish_sensory_a11y: 8 themed sanctuaries (orphans=%d->%d), 9 procedural WAV cues, colorblind dual-channel UI, save-v2 a11y roundtrip" % [
		orphans_before, orphans_after
	])
	quit()
