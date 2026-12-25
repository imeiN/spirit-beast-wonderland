extends Control
class_name SanctuaryPanelController
# RD01 潮汐星锚三层秘境室内现场机关交互栏（配合 3D 室内场景与 HUD 右上折叠剖面卡）。
# 1F 门廊水钟室：调 3 枚水阀跨层联动 3F 水位
# 2F 七龛声呐暗廊（EP05/EP06）：勾选二元探测集合、实测 2 组撞箱盲区 vs 3 组精准锁定
# 3F 跨层虹吸观测台：插代理桩、查看跨层水位、对齐 6/6 点亮古星锚

const UiFontScript = preload("res://scripts/core/ui_font.gd")
const SanctuaryScript = preload("res://scripts/sanctuary/sanctuary_controller.gd")

const INK = Color("153c45")
const SEA = Color("155d60")
const PAPER = Color("fff9e6")
const GOLD = Color("ffce68")
const MINT = Color("a4f4ce")
const CORAL = Color("e77965")

signal anchor_completed(sanctuary_id: String)

var sanctuary: SanctuaryScript = null
var built: bool = false
var sonar_probes: Array = [[1, 3, 5, 7], [2, 3, 6, 7], []]
var active_probe_idx: int = 2

var panel_box: PanelContainer
var room_title_lbl: Label
var room_status_lbl: Label
var proximity_btn: Button
var body_box: VBoxContainer
var nav_row: HBoxContainer

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_ensure_built()

func _style_box(bg: Color, radius: int = 16, border: Color = Color("ffffff55")) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(radius)
	if border.a > 0.0:
		s.border_color = border
		s.set_border_width_all(2)
	s.content_margin_left = 12
	s.content_margin_right = 12
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	return s

func _btn(caption: String, bg: Color, fg: Color, on_press: Callable, min_sz: Vector2 = Vector2(88, 52), font_sz: int = 17) -> Button:
	var b := Button.new()
	b.text = caption
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(maxf(min_sz.x, 52.0), maxf(min_sz.y, 52.0))
	b.add_theme_font_override("font", UiFontScript.get_font())
	b.add_theme_font_size_override("font_size", font_sz)
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_disabled_color"]:
		b.add_theme_color_override(k, fg)
	for k in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(k, _style_box(bg.lightened(0.08) if k == "hover" else bg, 14))
	b.pressed.connect(on_press)
	return b

func _lbl(txt: String, col: Color = PAPER, sz: int = 18) -> Label:
	var l := Label.new()
	l.text = txt
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_override("font", UiFontScript.get_font())
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", col)
	return l

func _ensure_built():
	if built:
		return
	built = true

	panel_box = PanelContainer.new()
	panel_box.anchor_left = 0.5
	panel_box.anchor_right = 0.5
	panel_box.anchor_top = 1.0
	panel_box.anchor_bottom = 1.0
	panel_box.offset_left = -390
	panel_box.offset_right = 390
	panel_box.offset_top = -318
	panel_box.offset_bottom = -96
	panel_box.add_theme_stylebox_override("panel", _style_box(Color("103440ee"), 22, GOLD))
	add_child(panel_box)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	panel_box.add_child(vbox)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 16)
	vbox.add_child(head)

	room_title_lbl = _lbl("RD01 室内三层秘境", GOLD, 20)
	room_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(room_title_lbl)

	proximity_btn = _btn("靠近机关按 F 交互", MINT, INK, _on_trigger_proximity, Vector2(210, 52), 16)
	proximity_btn.visible = false
	head.add_child(proximity_btn)

	head.add_child(_btn("撤回上一步", PAPER, INK, _on_undo_step, Vector2(118, 52), 16))
	head.add_child(_btn("复原本室初态", SEA, PAPER, _on_reset_room, Vector2(128, 52), 16))

	room_status_lbl = _lbl("", MINT, 17)
	vbox.add_child(room_status_lbl)

	body_box = VBoxContainer.new()
	body_box.add_theme_constant_override("separation", 16)
	vbox.add_child(body_box)

	nav_row = HBoxContainer.new()
	nav_row.add_theme_constant_override("separation", 16)
	vbox.add_child(nav_row)

func bind_sanctuary(sanc: SanctuaryScript):
	_ensure_built()
	sanctuary = sanc
	visible = sanc != null
	if sanctuary != null:
		if not sanctuary.room_changed.is_connected(_on_room_changed):
			sanctuary.room_changed.connect(_on_room_changed)
		if not sanctuary.proximity_changed.is_connected(_on_proximity_changed):
			sanctuary.proximity_changed.connect(_on_proximity_changed)
		_refresh()

func _on_proximity_changed(near: Dictionary):
	if proximity_btn == null:
		return
	if near.is_empty():
		proximity_btn.visible = false
	else:
		proximity_btn.text = "交互 [F] · " + str(near.get("label", "机关"))
		proximity_btn.visible = true

func _on_trigger_proximity():
	if sanctuary == null:
		return
	sanctuary.trigger_nearby_interactable()
	_refresh()

func detach_sanctuary():
	sanctuary = null
	visible = false

func _on_room_changed(_rid: String, _fl: int):
	_refresh()

func _on_undo_step():
	if sanctuary == null:
		return
	sanctuary.undo_last_step()
	_refresh()

func _on_reset_room():
	if sanctuary == null:
		return
	sonar_probes = [[], [], []]
	active_probe_idx = 0
	sanctuary.reset_current_room()
	_refresh()

func _clear_container(box: Container):
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()

func _refresh():
	if sanctuary == null or not visible:
		return
	_clear_container(body_box)
	_clear_container(nav_row)

	var rid := sanctuary.current_room_id
	var rdef: Dictionary = sanctuary.rooms_by_id.get(rid, {})
	room_title_lbl.text = "%s（%dF）" % [str(rdef.get("title", rid)), sanctuary.current_floor()]

	match rid:
		"RD01_R01":
			var st: Dictionary = sanctuary.room_states["RD01_R01"]
			var valves: Array = st.valves
			var total_w: int = int(st.get("water_level", 0))
			room_status_lbl.text = "一层水阀总注水：%d 格（实时联动 3F 观测台，目标 6 格）" % total_w
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 16)
			body_box.add_child(row)
			for i in 3:
				var v: int = int(valves[i])
				row.add_child(_btn("阀%d:%d (-)" % [i + 1, v], INK, PAPER, func():
					sanctuary.set_r01_valve(i, v - 1)
					_refresh()
				, Vector2(106, 52), 16))
				row.add_child(_btn("阀%d (+)" % [i + 1], GOLD, INK, func():
					sanctuary.set_r01_valve(i, v + 1)
					_refresh()
				, Vector2(96, 52), 16))
		"RD01_R02":
			var active_probes := sonar_probes.filter(func(p): return not p.is_empty())
			var ev := SanctuaryScript.evaluate_sonar_plan(7, active_probes, 2)
			var st2: Dictionary = sanctuary.room_states["RD01_R02"]
			room_status_lbl.text = "七龛声呐：%d 组探测（容量 2^%d=%d） · %s" % [
				active_probes.size(),
				active_probes.size(),
				int(ev.capacity),
				"已唯一锁定全部 7 龛！" if ev.unique_identifiable else ("存在碰撞盲区 %s" % str(ev.collisions.slice(0, 2)))
			]
			var p_row := HBoxContainer.new()
			p_row.add_theme_constant_override("separation", 16)
			body_box.add_child(p_row)
			for p_i in 3:
				p_row.add_child(_btn(
					"声呐%d(%d龛)" % [p_i + 1, sonar_probes[p_i].size()],
					GOLD if p_i == active_probe_idx else SEA,
					INK if p_i == active_probe_idx else PAPER,
					func():
						active_probe_idx = p_i
						_refresh()
				, Vector2(116, 52), 16))
			p_row.add_child(_btn("验证锁定", MINT, INK, func():
				var used := sonar_probes.filter(func(p): return not p.is_empty())
				sanctuary.solve_r02_sonar(used)
				_refresh()
			, Vector2(104, 52), 16))
			p_row.add_child(_btn("参考二进制编码", PAPER, INK, func():
				sonar_probes = [[1, 3, 5, 7], [2, 3, 6, 7], [4, 5, 6, 7]]
				sanctuary.solve_r02_sonar(sonar_probes)
				_refresh()
			, Vector2(142, 52), 16))

			var n_row := HBoxContainer.new()
			n_row.add_theme_constant_override("separation", 16)
			body_box.add_child(n_row)
			for niche in range(1, 8):
				var picked: bool = niche in sonar_probes[active_probe_idx]
				n_row.add_child(_btn(
					"%s%d龛" % ["✓" if picked else "", niche],
					MINT if picked else INK,
					INK if picked else PAPER,
					func():
						if niche in sonar_probes[active_probe_idx]:
							sonar_probes[active_probe_idx].erase(niche)
						else:
							sonar_probes[active_probe_idx].append(niche)
							sonar_probes[active_probe_idx].sort()
						_refresh()
				, Vector2(68, 52), 16))
			if bool(st2.get("unlocked", false)):
				room_status_lbl.text += " ✓ 暗廊已解锁！"
		"RD01_R03":
			var st3: Dictionary = sanctuary.room_states["RD01_R03"]
			var obs: int = int(st3.get("observed_water_level", 0))
			var tgt: int = int(st3.get("target_water_level", 6))
			var aligned: bool = bool(st3.get("anchor_aligned", false))
			room_status_lbl.text = "三层虹吸观测水位：%d / %d · 代理桩：%s" % [
				obs, tgt,
				"已插在本室（去1F调阀会实时推数到右上卡）" if sanctuary.proxy_stake_room == "RD01_R03" else "未插桩"
			]
			var row3 := HBoxContainer.new()
			row3.add_theme_constant_override("separation", 16)
			body_box.add_child(row3)
			row3.add_child(_btn("在此插代理桩", SEA, GOLD, func():
				sanctuary.place_proxy_stake("RD01_R03")
				_refresh()
			, Vector2(160, 52), 17))
			var light_btn := _btn("确认 3F 水位对齐（前往 R06 启总枢机）" if aligned else "水位未达 6/6", GOLD if aligned else Color("607679"), INK, func():
				if aligned:
					room_status_lbl.text = "✓ 3F 水位 6/6 已稳固！请校准 2F 回声镜后前往 R06 点亮古星锚总枢机。"
			, Vector2(280, 52), 16)
			light_btn.disabled = not aligned
			row3.add_child(light_btn)
		"RD01_R04":
			var st4: Dictionary = sanctuary.room_states["RD01_R04"]
			var bal: bool = bool(st4.get("balanced", false))
			room_status_lbl.text = "西翼压载状态：%s · 北侧捷径梯：%s" % ["已平衡" if bal else "倾斜待校准", "已放下" if ("ladder_north" in sanctuary.opened_shortcuts) else "未开启"]
			body_box.add_child(_btn("校准压载平衡并放下北侧捷径梯", GOLD if not bal else MINT, INK, func():
				sanctuary.solve_r04_ballast()
				_refresh()
			, Vector2(280, 52), 17))
		"RD01_R05":
			var st5: Dictionary = sanctuary.room_states["RD01_R05"]
			var a5: bool = bool(st5.get("aligned", false))
			room_status_lbl.text = "回声镜倾角：%d°（目标 45° 对齐三层枢机）" % int(st5.get("mirror_angle", 0))
			body_box.add_child(_btn("旋至 45° 对齐三层枢机", GOLD if not a5 else MINT, INK, func():
				sanctuary.align_r05_mirror()
				_refresh()
			, Vector2(240, 52), 17))
		"RD01_R06":
			var st6: Dictionary = sanctuary.room_states["RD01_R06"]
			var lit6: bool = bool(st6.get("harmonic_lit", false))
			var r3_ok: bool = bool(sanctuary.room_states.get("RD01_R03", {}).get("anchor_aligned", false))
			var r5_ok: bool = bool(sanctuary.room_states.get("RD01_R05", {}).get("aligned", false))
			room_status_lbl.text = "古星锚枢机：3F水位(%s) + 2F回声镜(%s)" % ["达标" if r3_ok else "待6/6", "已对齐" if r5_ok else "待45°"]
			body_box.add_child(_btn("共鸣启动古星锚总枢机" if not lit6 else "★ 古星锚枢机已点亮", GOLD if (r3_ok and r5_ok) else Color("607679"), INK, func():
				var res: Dictionary = sanctuary.activate_r06_core()
				if bool(res.get("ok", false)):
					anchor_completed.emit(sanctuary.sanctuary_id)
				_refresh()
			, Vector2(260, 52), 17))
		"RD02_R01":
			var d_st: Dictionary = sanctuary.room_states["RD02_R01"]
			var dt_v: int = int(d_st.get("dial_t", 1))
			room_status_lbl.text = "同余风闸 t=%d（t mod 3=%d 需 2，t mod 4=%d 需 1）%s" % [dt_v, dt_v % 3, dt_v % 4, " ✓ 校准完成！" if bool(d_st.get("crt_solved", false)) else ""]
			var r_d1 := HBoxContainer.new()
			r_d1.add_theme_constant_override("separation", 16)
			body_box.add_child(r_d1)
			r_d1.add_child(_btn("刻度 -1", INK, PAPER, func():
				sanctuary.solve_rd02_crt(maxi(1, dt_v - 1))
				_refresh()
			, Vector2(110, 52), 17))
			r_d1.add_child(_btn("刻度 +1", GOLD, INK, func():
				sanctuary.solve_rd02_crt(mini(12, dt_v + 1))
				_refresh()
			, Vector2(110, 52), 17))
		"RD02_R02":
			var p_st: Dictionary = sanctuary.room_states["RD02_R02"]
			var lmps: Array = p_st.lamps
			room_status_lbl.text = "奇偶风灯 %s（每次必翻 2 盏，亮灯数恒为偶数；点亮 4 盏即可过关）" % str(lmps)
			var r_d2 := HBoxContainer.new()
			r_d2.add_theme_constant_override("separation", 16)
			body_box.add_child(r_d2)
			r_d2.add_child(_btn("翻 (1,2) 灯", GOLD, INK, func():
				sanctuary.flip_rd02_lamp_pair(0, 1)
				_refresh()
			, Vector2(126, 52), 16))
			r_d2.add_child(_btn("翻 (3,4) 灯", MINT, INK, func():
				sanctuary.flip_rd02_lamp_pair(2, 3)
				_refresh()
			, Vector2(126, 52), 16))
		"RD02_R03":
			var e_st: Dictionary = sanctuary.room_states["RD02_R03"]
			var e_ok: bool = bool(e_st.get("euler_solved", false))
			room_status_lbl.text = "欧拉风桥：4 岛原为 4 个奇点不可一笔画 · %s" % ("✓ 已在两奇点间架桥降至 2 奇点！" if e_ok else "需在两奇点间新修 1 座风桥")
			body_box.add_child(_btn("在两奇点间架设风桥（4 奇点 → 2 奇点）", GOLD if not e_ok else MINT, INK, func():
				sanctuary.build_rd02_euler_bridge()
				_refresh()
			, Vector2(320, 52), 17))
		"RD02_R04":
			var h_st: Dictionary = sanctuary.room_states["RD02_R04"]
			var lit_h: bool = bool(h_st.get("bell_lit", false))
			var ok1: bool = bool(sanctuary.room_states.get("RD02_R01", {}).get("crt_solved", false))
			var ok3: bool = bool(sanctuary.room_states.get("RD02_R03", {}).get("euler_solved", false))
			room_status_lbl.text = "季风风钟总枢纽：1F同余(%s) + 3F欧拉风桥(%s)" % ["✓" if ok1 else "待t=5", "✓" if ok3 else "待架桥"]
			body_box.add_child(_btn("敲响季风风钟总枢纽" if not lit_h else "★ RD02 风钟已共鸣入网", GOLD if (ok1 and ok3) else Color("607679"), INK, func():
				var res: Dictionary = sanctuary.activate_rd02_hub()
				if bool(res.get("ok", false)):
					anchor_completed.emit(sanctuary.sanctuary_id)
				_refresh()
			, Vector2(260, 52), 17))
		"RD03_R01":
			var t_st: Dictionary = sanctuary.room_states["RD03_R01"]
			var cur_sp: Array = t_st.get("split", [4, 4, 1])
			var t_ok: bool = bool(t_st.get("ternary_solved", false))
			room_status_lbl.text = "九珠无砝码天平分组 %s · 最坏需 %d 称（3²=9 仅 3-3-3 可两称必出）%s" % [str(cur_sp), int(t_st.get("total_weighings", 3)), " ✓ 已解开！" if t_ok else ""]
			var r_t := HBoxContainer.new()
			r_t.add_theme_constant_override("separation", 16)
			body_box.add_child(r_t)
			r_t.add_child(_btn("试分 4-4-1（最坏 3 称）", SEA, PAPER, func():
				sanctuary.solve_rd03_ternary_scale([4, 4, 1])
				_refresh()
			, Vector2(210, 52), 16))
			r_t.add_child(_btn("三分法 3-3-3（2 称必出）", GOLD if not t_ok else MINT, INK, func():
				sanctuary.solve_rd03_ternary_scale([3, 3, 3])
				_refresh()
			, Vector2(220, 52), 16))
		"RD03_R02":
			var s_st: Dictionary = sanctuary.room_states["RD03_R02"]
			var md: int = int(s_st.get("min_distance", 3))
			var s_ok: bool = bool(s_st.get("secded_solved", false))
			room_status_lbl.text = "校验码最小汉明距 d=%d · %s" % [md, "✓ d=4 SECDED 单纠双检绝不误纠！" if s_ok else "d=3 遇双比特错会误纠为错误码字"]
			var r_s := HBoxContainer.new()
			r_s.add_theme_constant_override("separation", 16)
			body_box.add_child(r_s)
			r_s.add_child(_btn("试测 d=3（仅单纠）", SEA, PAPER, func():
				sanctuary.solve_rd03_secded(3)
				_refresh()
			, Vector2(180, 52), 16))
			r_s.add_child(_btn("升级 d=4 SECDED（单纠双检）", GOLD if not s_ok else MINT, INK, func():
				sanctuary.solve_rd03_secded(4)
				_refresh()
			, Vector2(248, 52), 16))
		"RD03_R03":
			var p3_st: Dictionary = sanctuary.room_states["RD03_R03"]
			var lit3: bool = bool(p3_st.get("prism_lit", false))
			var p_ok1: bool = bool(sanctuary.room_states.get("RD03_R01", {}).get("ternary_solved", false))
			var p_ok2: bool = bool(sanctuary.room_states.get("RD03_R02", {}).get("secded_solved", false))
			room_status_lbl.text = "镜海棱镜总枢纽：1F九珠两称(%s) + 2F SECDED(%s)" % ["✓" if p_ok1 else "待3-3-3", "✓" if p_ok2 else "待d=4"]
			body_box.add_child(_btn("点亮镜海折光棱镜枢纽" if not lit3 else "★ RD03 镜海棱镜已点亮", GOLD if (p_ok1 and p_ok2) else Color("607679"), INK, func():
				var res: Dictionary = sanctuary.activate_rd03_hub()
				if bool(res.get("ok", false)):
					anchor_completed.emit(sanctuary.sanctuary_id)
				_refresh()
			, Vector2(260, 52), 17))
		"RD04_R01":
			var b_st: Dictionary = sanctuary.room_states["RD04_R01"]
			var rem: Array = b_st.get("removed_cells", [[0, 0], [3, 3]])
			var pev: Dictionary = SanctuaryScript.evaluate_board_parity(4, rem)
			var b_ok: bool = bool(b_st.get("parity_solved", false))
			room_status_lbl.text = "4×4 棋盘剩余 %d 黑 %d 白 · %s" % [int(pev.black), int(pev.white), "✓ 7黑7白，7块骨牌可完整铺满！" if b_ok else "挖同色两角剩 8黑6白，绝不可能铺满 7 块 1×2 骨牌"]
			var r_b := HBoxContainer.new()
			r_b.add_theme_constant_override("separation", 16)
			body_box.add_child(r_b)
			r_b.add_child(_btn("保持对角 (0,0)+(3,3)", SEA, PAPER, func():
				sanctuary.solve_rd04_parity([[0, 0], [3, 3]])
				_refresh()
			, Vector2(204, 52), 16))
			r_b.add_child(_btn("移冰柱至异色格 (0,0)+(3,2)", GOLD if not b_ok else MINT, INK, func():
				sanctuary.solve_rd04_parity([[0, 0], [3, 2]])
				_refresh()
			, Vector2(246, 52), 16))
		"RD04_R02":
			var ham_st: Dictionary = sanctuary.room_states["RD04_R02"]
			var h_ok: bool = bool(ham_st.get("cycle_verified", false))
			room_status_lbl.text = "4×4 蛇形哈密顿闭环：%s" % ("✓ 已校验 16/16 格不重不漏且首尾相邻！" if h_ok else "点击验证 4×4 偶网格蛇形闭环（每格恰好走 1 次）")
			body_box.add_child(_btn("校验 4×4 蛇形哈密顿闭环（16 格）" if not h_ok else "★ 16 格闭环校验通过", GOLD if not h_ok else MINT, INK, func():
				sanctuary.solve_rd04_hamilton()
				_refresh()
			, Vector2(300, 52), 17))
		"RD04_R03":
			var a4_st: Dictionary = sanctuary.room_states["RD04_R03"]
			var lit4: bool = bool(a4_st.get("anchor_lit", false))
			var f_ok1: bool = bool(sanctuary.room_states.get("RD04_R01", {}).get("parity_solved", false))
			var f_ok2: bool = bool(sanctuary.room_states.get("RD04_R02", {}).get("cycle_verified", false))
			room_status_lbl.text = "冰晶卷终星锚：1F黑白配平(%s) + 2F哈密顿闭环(%s)" % ["✓" if f_ok1 else "待7黑7白", "✓" if f_ok2 else "待16格闭环"]
			body_box.add_child(_btn("点亮冰晶棋盘卷终星锚" if not lit4 else "★ RD04 卷二终章星锚已点亮", GOLD if (f_ok1 and f_ok2) else Color("607679"), INK, func():
				var res: Dictionary = sanctuary.activate_rd04_hub()
				if bool(res.get("ok", false)):
					anchor_completed.emit(sanctuary.sanctuary_id)
				_refresh()
			, Vector2(260, 52), 17))
		"RD05_R01":
			var mp_st: Dictionary = sanctuary.room_states["RD05_R01"]
			var cur_c: int = int(mp_st.get("selected_count", 35))
			var mp_ok: bool = bool(mp_st.get("paths_solved", false))
			room_status_lbl.text = "4×3 含暗礁 (2,1) 格图：全路径 35 − 经暗礁 3×6=18 · 当前提交 %d 条%s" % [cur_c, " ✓ 精准 17 条！" if mp_ok else ""]
			var r_mp := HBoxContainer.new()
			r_mp.add_theme_constant_override("separation", 16)
			body_box.add_child(r_mp)
			r_mp.add_child(_btn("误答 35 条（未扣暗礁）", SEA, PAPER, func():
				sanctuary.solve_rd05_paths(35)
				_refresh()
			, Vector2(210, 52), 16))
			r_mp.add_child(_btn("扣除暗礁：17 条安全路径", GOLD if not mp_ok else MINT, INK, func():
				sanctuary.solve_rd05_paths(17)
				_refresh()
			, Vector2(236, 52), 16))
		"RD05_R02":
			var dw_st: Dictionary = sanctuary.room_states["RD05_R02"]
			var sp_n: int = int(dw_st.get("total_spoons", 14))
			var dw_ok: bool = bool(dw_st.get("dew_solved", false))
			room_status_lbl.text = "三杯等差配露（公差 2，总量=%d 勺）：%s" % [sp_n, "✓ 12 勺可配 [2, 4, 6] 勺！" if dw_ok else "14 不是 3 的倍数，三杯整勺必无解"]
			var r_dw := HBoxContainer.new()
			r_dw.add_theme_constant_override("separation", 16)
			body_box.add_child(r_dw)
			r_dw.add_child(_btn("试配 14 勺（模 3 余 2 无解）", SEA, PAPER, func():
				sanctuary.solve_rd05_dew(14)
				_refresh()
			, Vector2(236, 52), 16))
			r_dw.add_child(_btn("调为 12 勺 → [2, 4, 6]", GOLD if not dw_ok else MINT, INK, func():
				sanctuary.solve_rd05_dew(12)
				_refresh()
			, Vector2(226, 52), 16))
		"RD05_R03":
			var m5_st: Dictionary = sanctuary.room_states["RD05_R03"]
			var lit5: bool = bool(m5_st.get("moss_lit", false))
			var m_ok1: bool = bool(sanctuary.room_states.get("RD05_R01", {}).get("paths_solved", false))
			var m_ok2: bool = bool(sanctuary.room_states.get("RD05_R02", {}).get("dew_solved", false))
			room_status_lbl.text = "雾林苍苔星锚：1F有障路径(%s) + 2F等差配露(%s)" % ["✓" if m_ok1 else "待17条", "✓" if m_ok2 else "待12勺"]
			body_box.add_child(_btn("点亮雾林苍苔星锚总枢纽" if not lit5 else "★ RD05 雾林星锚已点亮", GOLD if (m_ok1 and m_ok2) else Color("607679"), INK, func():
				var res: Dictionary = sanctuary.activate_rd05_hub()
				if bool(res.get("ok", false)):
					anchor_completed.emit(sanctuary.sanctuary_id)
				_refresh()
			, Vector2(260, 52), 17))
		"RD06_R01":
			var pg_st: Dictionary = sanctuary.room_states["RD06_R01"]
			var pr_n: int = int(pg_st.get("probe_rounds", 2))
			var pg_ok: bool = bool(pg_st.get("pigeonhole_solved", false))
			room_status_lbl.text = "10 航槽三态校验：当前 %d 轮（容量 3^%d = %d）· %s" % [pr_n, pr_n, int(round(pow(3.0, float(pr_n)))), "✓ 27 ≥ 10 可唯一锁定！" if pg_ok else "9 < 10 抽屉原则必撞箱"]
			var r_pg := HBoxContainer.new()
			r_pg.add_theme_constant_override("separation", 16)
			body_box.add_child(r_pg)
			r_pg.add_child(_btn("试测 2 轮（3²=9 < 10）", SEA, PAPER, func():
				sanctuary.solve_rd06_pigeonhole(2)
				_refresh()
			, Vector2(216, 52), 16))
			r_pg.add_child(_btn("升至 3 轮（3³=27 ≥ 10）", GOLD if not pg_ok else MINT, INK, func():
				sanctuary.solve_rd06_pigeonhole(3)
				_refresh()
			, Vector2(226, 52), 16))
		"RD06_R02":
			var el_st: Dictionary = sanctuary.room_states["RD06_R02"]
			var e_v: int = int(el_st.get("elastic_e", 5))
			var el_ok: bool = bool(el_st.get("elastic_solved", false))
			room_status_lbl.text = "弹性星潮 T=12+e（当前 e=%d，通航率 12/%d）· %s" % [e_v, 12 + e_v, "✓ 落入完整可行区间 1 ≤ e ≤ 4！" if el_ok else "e=5 时 12/17 < 3/4 违背通航底线"]
			var r_el := HBoxContainer.new()
			r_el.add_theme_constant_override("separation", 16)
			body_box.add_child(r_el)
			r_el.add_child(_btn("试设 e=5（12/17 < 3/4）", SEA, PAPER, func():
				sanctuary.solve_rd06_elastic(5)
				_refresh()
			, Vector2(216, 52), 16))
			r_el.add_child(_btn("校准 e=4（12/16 = 3/4）", GOLD if not el_ok else MINT, INK, func():
				sanctuary.solve_rd06_elastic(4)
				_refresh()
			, Vector2(226, 52), 16))
		"RD06_R03":
			var c6_st: Dictionary = sanctuary.room_states["RD06_R03"]
			var lit6_c: bool = bool(c6_st.get("crystal_lit", false))
			var c_ok1: bool = bool(sanctuary.room_states.get("RD06_R01", {}).get("pigeonhole_solved", false))
			var c_ok2: bool = bool(sanctuary.room_states.get("RD06_R02", {}).get("elastic_solved", false))
			room_status_lbl.text = "晶簇磁极星锚：1F抽屉界(%s) + 2F弹性通式(%s)" % ["✓" if c_ok1 else "待3轮", "✓" if c_ok2 else "待1≤e≤4"]
			body_box.add_child(_btn("点亮晶簇磁极星锚总枢纽" if not lit6_c else "★ RD06 卷三星锚已点亮", GOLD if (c_ok1 and c_ok2) else Color("607679"), INK, func():
				var res: Dictionary = sanctuary.activate_rd06_hub()
				if bool(res.get("ok", false)):
					anchor_completed.emit(sanctuary.sanctuary_id)
				_refresh()
			, Vector2(260, 52), 17))
		"RD07_R01":
			var sp_st: Dictionary = sanctuary.room_states["RD07_R01"]
			var sp_ok: bool = bool(sp_st.get("shortest_solved", false))
			room_status_lbl.text = "有向加权风图：直飞 0→3 逆风 9 拍 · 绕高风坪 0→1→2→3 耗时 2+2+3 = 7 拍 · 当前 %d 拍%s" % [int(sp_st.get("cost", 9)), " ✓ 最短路达标！" if sp_ok else ""]
			var r_sp := HBoxContainer.new()
			r_sp.add_theme_constant_override("separation", 16)
			body_box.add_child(r_sp)
			r_sp.add_child(_btn("直飞逆风 0→3（9 拍）", SEA, PAPER, func():
				sanctuary.solve_rd07_shortest([0, 3])
				_refresh()
			, Vector2(210, 52), 16))
			r_sp.add_child(_btn("高风顺飞 0→1→2→3（7 拍）", GOLD if not sp_ok else MINT, INK, func():
				sanctuary.solve_rd07_shortest([0, 1, 2, 3])
				_refresh()
			, Vector2(246, 52), 16))
		"RD07_R02":
			var gl_st: Dictionary = sanctuary.room_states["RD07_R02"]
			var gl_ok: bool = bool(gl_st.get("glide_solved", false))
			room_status_lbl.text = "12 格跨海滑翔（临界 8 格）：低空逆风 2格/拍=6 拍 vs 爬升 2 拍+高空顺风 4格/拍=5 拍 · %s" % ("✓ 已选高空顺风省 1 拍！" if gl_ok else "当前低空逆风 6 拍")
			var r_gl := HBoxContainer.new()
			r_gl.add_theme_constant_override("separation", 16)
			body_box.add_child(r_gl)
			r_gl.add_child(_btn("低空逆风（6 拍）", SEA, PAPER, func():
				sanctuary.solve_rd07_glide("low")
				_refresh()
			, Vector2(196, 52), 16))
			r_gl.add_child(_btn("升空借顺风（2+3=5 拍）", GOLD if not gl_ok else MINT, INK, func():
				sanctuary.solve_rd07_glide("high")
				_refresh()
			, Vector2(236, 52), 16))
		"RD07_R03":
			var w7_st: Dictionary = sanctuary.room_states["RD07_R03"]
			var lit7: bool = bool(w7_st.get("wind_lit", false))
			var w_ok1: bool = bool(sanctuary.room_states.get("RD07_R01", {}).get("shortest_solved", false))
			var w_ok2: bool = bool(sanctuary.room_states.get("RD07_R02", {}).get("glide_solved", false))
			room_status_lbl.text = "云端风标星锚：1F有向最短路(%s) + 2F高空滑翔(%s)" % ["✓" if w_ok1 else "待7拍", "✓" if w_ok2 else "待8拍"]
			body_box.add_child(_btn("点亮云端风标星锚总枢纽" if not lit7 else "★ RD07 云端星锚已点亮", GOLD if (w_ok1 and w_ok2) else Color("607679"), INK, func():
				var res: Dictionary = sanctuary.activate_rd07_hub()
				if bool(res.get("ok", false)):
					anchor_completed.emit(sanctuary.sanctuary_id)
				_refresh()
			, Vector2(260, 52), 17))
		"RD08_R01":
			var bu_st: Dictionary = sanctuary.room_states["RD08_R01"]
			var sl: int = int(bu_st.get("salt_load", 14))
			var bu_ok: bool = bool(bu_st.get("buoyancy_solved", false))
			room_status_lbl.text = "盐晶浮台：自重 6 + 载重 %d = %d（目标安全排水 18）· %s" % [sl, 6 + sl, "✓ 浮力线性配平！" if bu_ok else "超载吃水过深，需卸下 2 份盐晶"]
			var r_bu := HBoxContainer.new()
			r_bu.add_theme_constant_override("separation", 16)
			body_box.add_child(r_bu)
			r_bu.add_child(_btn("载重 14（总重 20 超载）", SEA, PAPER, func():
				sanctuary.solve_rd08_buoyancy(14)
				_refresh()
			, Vector2(216, 52), 16))
			r_bu.add_child(_btn("配平载重 12（6+12=18）", GOLD if not bu_ok else MINT, INK, func():
				sanctuary.solve_rd08_buoyancy(12)
				_refresh()
			, Vector2(226, 52), 16))
		"RD08_R02":
			var wg_st: Dictionary = sanctuary.room_states["RD08_R02"]
			var wgs: Array = wg_st.get("wings", [4, 4, 4, 2])
			var wg_ok: bool = bool(wg_st.get("wings_solved", false))
			room_status_lbl.text = "零号星锚四翼 [西,东,南,北]=%s（西[2..5] 东[3..6] 南[1..4] 北[2..4]，东西=南北+3 且总和 ≤ 14 恒奇）· %s" % [str(wgs), "✓ 四翼区间与奇偶协同通过！" if wg_ok else "未满足东西=南北+3 且总输出≤14（偶和必无解）"]
			var r_wg := HBoxContainer.new()
			r_wg.add_theme_constant_override("separation", 16)
			body_box.add_child(r_wg)
			r_wg.add_child(_btn("偶和反例 [4,4,4,2]（和14）", SEA, PAPER, func():
				sanctuary.solve_rd08_four_wings([4, 4, 4, 2])
				_refresh()
			, Vector2(236, 52), 16))
			r_wg.add_child(_btn("四翼配平 [4,4,2,3]（和13≤14）", GOLD if not wg_ok else MINT, INK, func():
				sanctuary.solve_rd08_four_wings([4, 4, 2, 3])
				_refresh()
			, Vector2(256, 52), 16))
		"RD08_R03":
			var ab_st: Dictionary = sanctuary.room_states["RD08_R03"]
			var lit8: bool = bool(ab_st.get("abyss_lit", false))
			var a_ok1: bool = bool(sanctuary.room_states.get("RD08_R01", {}).get("buoyancy_solved", false))
			var a_ok2: bool = bool(sanctuary.room_states.get("RD08_R02", {}).get("wings_solved", false))
			room_status_lbl.text = "深海零号星锚：1F浮力配平(%s) + 2F四翼协同(%s)" % ["✓" if a_ok1 else "待12载重", "✓" if a_ok2 else "待四翼奇和≤14"]
			body_box.add_child(_btn("点亮深海零号星锚总枢纽" if not lit8 else "★ RD08 终局零号星锚已点亮", GOLD if (a_ok1 and a_ok2) else Color("607679"), INK, func():
				var res: Dictionary = sanctuary.activate_rd08_hub()
				if bool(res.get("ok", false)):
					anchor_completed.emit(sanctuary.sanctuary_id)
				_refresh()
			, Vector2(280, 52), 17))

	# 跨层通道导航按钮（虹吸梯 / 旋梯 / 单向滑道 / 捷径梯 / 星桥）
	for edge in rdef.get("edges", []):
		var target_id := str(edge.to)
		var kind_txt: String = str({"siphon_lift": "虹吸梯", "spiral_stair": "旋梯", "one_way_chute": "单向滑道", "arch_gate": "廊门", "shortcut_ladder": "北侧捷径梯", "star_bridge": "星桥"}.get(str(edge.kind), "通道"))
		var target_fl := int(sanctuary.rooms_by_id[target_id].get("floor", 1))
		nav_row.add_child(_btn("乘%s → %dF (%s)" % [kind_txt, target_fl, target_id], SEA, PAPER, func():
			sanctuary.move_via_edge(target_id)
		, Vector2(190, 52), 16))
