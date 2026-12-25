extends Node3D
const Book=preload("res://scripts/book.gd")
const Land=preload("res://scripts/land.gd")
const Task=preload("res://scripts/challenge.gd")
const Pad=preload("res://scripts/pad.gd")
const GameRootScript=preload("res://scripts/core/game_root.gd")
const InputArbiterScript=preload("res://scripts/core/input_arbiter.gd")
const SanctuaryScript=preload("res://scripts/sanctuary/sanctuary_controller.gd")
const BoardBattleScript=preload("res://scripts/core/board_battle_engine.gd")
const PackLoaderScript=preload("res://scripts/core/pack_loader.gd")
const TransitionScript=preload("res://scripts/ui/paper_boat_transition.gd")
const SfxScript=preload("res://scripts/core/sfx_synth.gd")
const UiFontScript=preload("res://scripts/core/ui_font.gd")
const HudScene=preload("res://ui/hud_layer.tscn")
const HandbookScene=preload("res://ui/handbook_2.tscn")
const WorkbenchScene=preload("res://ui/workbench_layer.tscn")
const BossBoardScene=preload("res://ui/boss_board_layer.tscn")
const SanctuaryPanelScene=preload("res://ui/sanctuary_panel_layer.tscn")
const BlindAssessmentScene=preload("res://ui/blind_assessment_layer.tscn")
const EcologyObserveScene=preload("res://ui/ecology_observe_layer.tscn")
const ProfessionWorkshopScene=preload("res://ui/profession_workshop_layer.tscn")
const CampaignScene=preload("res://ui/campaign_layer.tscn")
const LivingWorldScene=preload("res://ui/living_world_layer.tscn")
const PortfolioStudioScene=preload("res://ui/portfolio_studio_layer.tscn")
const WorldAdventureScene=preload("res://ui/world_adventure_layer.tscn")
const PwaComfortScene=preload("res://ui/pwa_comfort_layer.tscn")
const HomesteadWellScene=preload("res://ui/homestead_well_layer.tscn")
const ChronicleGuildScene=preload("res://ui/chronicle_guild_layer.tscn")
const AllAgeAcademyScene=preload("res://ui/all_age_academy_layer.tscn")
const GrowthEngineScript=preload("res://scripts/core/world_encounter_growth_engine.gd")
const ReadAloudScript=preload("res://scripts/core/read_aloud_bridge.gd")
const TieredVoyageScript=preload("res://scripts/core/tiered_voyage_engine.gd")
const INK=Color("153c45")
const SEA=Color("155d60")
const PAPER=Color("fff9e6")
const GOLD=Color("ffce68")
const MINT=Color("a4f4ce")
const FONT=preload("res://data/reader.ttf")
const START=Vector3(-12,0,-21)
var book=Book.new()
var land
var hero
var pet
const Creature=preload("res://scripts/creature.gd")
var portrait
var pet_preview=""
var cam=Camera3D.new()
var audio=AudioStreamPlayer.new()
var ui=Control.new()
var pad
var selected="fox"
var screen=""
var pos=START
var yaw=0.0
var jump_speed=0.0
var altitude=0.0
var path=[]
var visiting=false
var day_cycle
var time_button
var encounters
var replay_button
var selected_step=0
var level_button
var chat_button
var speaker
var enter_house
var elapsed=0.0
var motion
var distance=0.0
var launch=0.0
var landing=0.0
var compression=0.0
var goal
var info
var counter
var action
var game
var field
var rail
var grove
var expedition
var flight_from:Vector3
var flight_to:Vector3
var flight_t=0.
var sunbird
var speed=0.0
var heading=PI
var flight_velocity=Vector3.ZERO
var rewards=[]
var companion_side=1.
var camera_lift=0.
var camera_ratio=1.
var camera_zoom=1.
var orbit_velocity=0.

var save_error=false
var orbit=-1
var game_root=null
var input_arbiter=null
var ui_v2_layer:CanvasLayer=null
var hud_layer=null
var handbook_2=null
var workbench_layer=null
var boss_board_layer=null
var sanctuary_panel_layer=null
var blind_assessment_layer=null
var ecology_observe_layer=null
var profession_workshop_layer=null
var campaign_layer=null
var living_world_layer=null
var portfolio_studio_layer=null
var world_adventure_layer=null
var pwa_comfort_layer=null
var homestead_well_layer=null
var chronicle_guild_layer=null
var all_age_academy_layer=null
var world_interact_btn:Button=null
var active_world_prompt:Dictionary={}
var pack_loader=null
var boat_transition=null
var sanctuary_ctrl=null
var board_battle=null
var boss_waiting_workbench:bool=false
var active_boss_id:String="BG01"
var handbook_v2_button=null
var active_preview_frame:Control=null
var use_hud_v2:bool=false
var w:float:
	get: return ui.size.x
var h:float:
	get: return ui.size.y

func _ready():
	book.restore()
	var env=Environment.new()
	env.background_mode=Environment.BG_SKY
	env.sky=Sky.new()
	var sky=ProceduralSkyMaterial.new()
	sky.sky_top_color=Color("3286ce")
	sky.sky_horizon_color=Color("ffefc8")
	sky.sky_curve=.29
	sky.ground_horizon_color=Color("ffefc8")
	sky.ground_bottom_color=Color("8ddbe5")
	env.sky.sky_material=sky
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("fff5ed")
	env.ambient_light_energy=.37
	env.fog_enabled=true
	env.fog_light_color=Color("b6e5ed")
	env.fog_density=.0085
	cam.environment=env
	cam.far=220
	add_child(cam)
	var sun=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-46,-52,0)
	sun.light_energy=.31
	sun.shadow_enabled=true
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_split_1=.42
	sun.directional_shadow_max_distance=32.
	sun.shadow_bias=.045
	sun.shadow_normal_bias=.84
	sun.shadow_blur=1.25
	add_child(sun)
	day_cycle=preload("res://scripts/day_cycle.gd").new(env,sun)
	add_child(audio)
	var layer=CanvasLayer.new()
	add_child(layer)
	layer.add_child(ui)
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var theme=Theme.new()
	theme.default_font=UiFontScript.get_font()
	ui.theme=theme
	_setup_modular_v2()
	build_land()
	if book.state.hero!="": selected=book.state.hero
	models()
	if book.state.hero=="": show_select()
	else: explore()
	ui.resized.connect(redraw)

func _setup_modular_v2():
	game_root=GameRootScript.new()
	game_root.name="GameRoot"
	add_child(game_root)
	game_root.bind_book(book)
	SfxScript.bind_host(self)
	input_arbiter=InputArbiterScript.new()
	pack_loader=PackLoaderScript.new()
	pack_loader.mount_volume_pack("vol1")
	pack_loader.mount_volume_pack("vol2")
	pack_loader.mount_volume_pack("vol3")
	pack_loader.mount_volume_pack("vol4")

	ui_v2_layer=CanvasLayer.new()
	ui_v2_layer.name="UiV2Layer"
	ui_v2_layer.layer=2
	add_child(ui_v2_layer)

	hud_layer=HudScene.instantiate()
	ui_v2_layer.add_child(hud_layer)
	hud_layer.bind_game_root(game_root)
	hud_layer.visible=false
	hud_layer.handbook_requested.connect(open_handbook_v2)
	hud_layer.workbench_requested.connect(func(_wid): open_workbench())
	hud_layer.guide_requested.connect(guide)
	hud_layer.jump_requested.connect(jump)
	hud_layer.talk_requested.connect(talk)
	hud_layer.house_requested.connect(house)
	hud_layer.flight_requested.connect(flight_menu)
	hud_layer.clock_requested.connect(clock_menu)
	hud_layer.sanctuary_bookmark_requested.connect(exit_sanctuary_with_bookmark)
	hud_layer.sanctuary_floor_selected.connect(func(fl):
		if sanctuary_ctrl!=null:
			var prefix:String=sanctuary_ctrl.sanctuary_id
			sanctuary_ctrl.enter_room("%s_R0%d"%[prefix,clampi(fl,1,3)])
	)
	hud_layer.boss_mode_toggled.connect(func(step_mode):
		if board_battle!=null: board_battle.set_step_by_step(step_mode)
	)
	hud_layer.boss_drawer_toggled.connect(func(opened):
		if board_battle!=null: board_battle.set_paused(opened)
	)

	handbook_2=HandbookScene.instantiate()
	ui_v2_layer.add_child(handbook_2)
	handbook_2.closed.connect(_on_handbook_2_closed)
	handbook_2.chapter_selected.connect(func(ci):
		handbook_2.close_handbook()
		travel(ci)
	)
	handbook_2.pet_equipped.connect(func(pid):
		handbook_2.close_handbook()
		equip(pid)
	)
	handbook_2.talent_adjusted.connect(func(i,d):
		if book.adjust(i,d): persist()
	)
	handbook_2.accessibility_toggled.connect(func(k,v):
		game_root.update_accessibility({k:v})
		_apply_accessibility_prefs()
		persist()
		_sync_input_arbiter_zones()
	)
	handbook_2.profile_switched.connect(func(pid):
		if book.switch_profile(pid):
			selected=book.state.hero if book.state.hero!="" else "fox"
			_apply_accessibility_prefs()
			models()
			build_land()
			persist()
	)
	handbook_2.vertical_slice_requested.connect(_on_vertical_slice_requested)
	handbook_2.blind_assessment_requested.connect(func(cid):
		handbook_2.close_handbook()
		open_blind_assessment(cid)
	)
	handbook_2.hud_mode_toggled.connect(func(use_v2):
		enable_hud_v2(use_v2)
	)

	workbench_layer=WorkbenchScene.instantiate()
	ui_v2_layer.add_child(workbench_layer)
	workbench_layer.submitted.connect(_on_workbench_submitted)
	workbench_layer.dismissed.connect(_on_workbench_dismissed)

	boss_board_layer=BossBoardScene.instantiate()
	ui_v2_layer.add_child(boss_board_layer)
	boss_board_layer.workbench_requested.connect(func(wid):
		boss_waiting_workbench=true
		open_workbench()
		if wid=="WB_WE02_DISPATCH" and workbench_layer:
			workbench_layer.open_we02_tight_bound()
		elif wid=="WB_WE03_SECDED" and workbench_layer:
			workbench_layer.open_we03_secded_bound()
		elif wid=="WB_WE04_DUAL" and workbench_layer:
			workbench_layer.open_we04_dual_bound()
	)
	boss_board_layer.hud_update_requested.connect(func(snap):
		if game_root: game_root.publish_hud_snapshot(snap)
	)
	boss_board_layer.closed.connect(_on_boss_board_closed)

	sanctuary_panel_layer=SanctuaryPanelScene.instantiate()
	ui_v2_layer.add_child(sanctuary_panel_layer)
	sanctuary_panel_layer.anchor_completed.connect(_on_sanctuary_anchor_lit)

	blind_assessment_layer=BlindAssessmentScene.instantiate()
	ui_v2_layer.add_child(blind_assessment_layer)
	blind_assessment_layer.closed.connect(func():
		if game_root: game_root.close_overlay()
		if screen=="explore": _set_web_journey_tag("探索")
		_sync_input_arbiter_zones()
	)

	ecology_observe_layer=EcologyObserveScene.instantiate()
	ui_v2_layer.add_child(ecology_observe_layer)
	ecology_observe_layer.closed.connect(func(formed,bid):
		if formed:
			book.grant_badge("PACT_"+bid)
			persist()
		if game_root: game_root.close_overlay()
		if screen=="explore": _set_web_journey_tag("探索")
		_sync_input_arbiter_zones()
	)

	profession_workshop_layer=ProfessionWorkshopScene.instantiate()
	ui_v2_layer.add_child(profession_workshop_layer)
	profession_workshop_layer.closed.connect(func():
		if game_root: game_root.close_overlay()
		if screen=="explore": _set_web_journey_tag("探索")
		_sync_input_arbiter_zones()
	)

	campaign_layer=CampaignScene.instantiate()
	ui_v2_layer.add_child(campaign_layer)
	campaign_layer.closed.connect(func():
		if game_root: game_root.close_overlay()
		if screen=="explore": _set_web_journey_tag("探索")
		_sync_input_arbiter_zones()
	)
	campaign_layer.launch_slice_requested.connect(func(sid):
		_on_vertical_slice_requested(sid)
	)

	living_world_layer=LivingWorldScene.instantiate()
	ui_v2_layer.add_child(living_world_layer)
	living_world_layer.closed.connect(func():
		persist()
		if land and land.weather_atmosphere_3d:
			land.weather_atmosphere_3d.sync_from_book(book)
		if game_root: game_root.close_overlay()
		if screen=="explore": _set_web_journey_tag("探索")
		_sync_input_arbiter_zones()
	)

	portfolio_studio_layer=PortfolioStudioScene.instantiate()
	ui_v2_layer.add_child(portfolio_studio_layer)
	portfolio_studio_layer.closed.connect(func():
		persist()
		if game_root: game_root.close_overlay()
		if screen=="explore": _set_web_journey_tag("探索")
		_sync_input_arbiter_zones()
	)
	portfolio_studio_layer.blind_assessment_requested.connect(func(cid):
		open_blind_assessment(cid)
	)

	world_adventure_layer=WorldAdventureScene.instantiate()
	ui_v2_layer.add_child(world_adventure_layer)
	world_adventure_layer.closed.connect(func():
		persist()
		if land and land.world_landmarks_3d:
			land.world_landmarks_3d.refresh_dynamic_landmarks(book)
		if game_root: game_root.close_overlay()
		if screen=="explore": _set_web_journey_tag("探索")
		_sync_input_arbiter_zones()
	)
	world_adventure_layer.hero_scale_changed.connect(func(_st):
		_apply_hero_body_scale()
		if land and land.world_landmarks_3d:
			land.world_landmarks_3d.refresh_dynamic_landmarks(book)
		persist()
	)

	pwa_comfort_layer=PwaComfortScene.instantiate()
	ui_v2_layer.add_child(pwa_comfort_layer)
	pwa_comfort_layer.closed.connect(func():
		persist()
		if game_root: game_root.close_overlay()
		if screen=="explore": _set_web_journey_tag("探索")
		_sync_input_arbiter_zones()
	)
	pwa_comfort_layer.accessibility_changed.connect(func(k,v):
		game_root.update_accessibility({k:v})
		_apply_accessibility_prefs()
		persist()
	)
	pwa_comfort_layer.weather_changed.connect(func(_w):
		if land and land.weather_atmosphere_3d:
			land.weather_atmosphere_3d.sync_from_book(book)
		persist()
	)
	pwa_comfort_layer.backup_imported.connect(func(_res):
		selected=book.state.hero if book.state.hero!="" else "fox"
		_apply_accessibility_prefs()
		models()
		build_land()
		persist()
	)

	homestead_well_layer=HomesteadWellScene.instantiate()
	ui_v2_layer.add_child(homestead_well_layer)
	homestead_well_layer.closed.connect(func():
		persist()
		if game_root: game_root.close_overlay()
		if screen=="explore": _set_web_journey_tag("探索")
		_sync_input_arbiter_zones()
	)

	chronicle_guild_layer=ChronicleGuildScene.instantiate()
	ui_v2_layer.add_child(chronicle_guild_layer)
	chronicle_guild_layer.closed.connect(func():
		persist()
		if game_root: game_root.close_overlay()
		if screen=="explore": _set_web_journey_tag("探索")
		_sync_input_arbiter_zones()
	)

	all_age_academy_layer=AllAgeAcademyScene.instantiate()
	ui_v2_layer.add_child(all_age_academy_layer)
	all_age_academy_layer.closed.connect(func():
		persist()
		if game_root: game_root.close_overlay()
		if screen=="explore": _set_web_journey_tag("探索")
		_sync_input_arbiter_zones()
	)
	all_age_academy_layer.blind_launch_requested.connect(func(cid:String, lvl:String, beh:String):
		open_blind_assessment(cid, lvl, beh)
	)

	world_interact_btn=Button.new()
	world_interact_btn.visible=false
	world_interact_btn.focus_mode=Control.FOCUS_NONE
	world_interact_btn.custom_minimum_size=Vector2(300,54)
	world_interact_btn.add_theme_font_override("font",UiFontScript.get_font())
	world_interact_btn.add_theme_font_size_override("font_size",18)
	var wsb:=StyleBoxFlat.new()
	wsb.bg_color=GOLD
	wsb.set_corner_radius_all(22)
	wsb.border_color=INK
	wsb.set_border_width_all(2)
	wsb.content_margin_left=18
	wsb.content_margin_right=18
	for sk in ["normal","hover","pressed"]:
		world_interact_btn.add_theme_stylebox_override(sk,wsb)
	for ck in ["font_color","font_hover_color","font_pressed_color"]:
		world_interact_btn.add_theme_color_override(ck,INK)
	world_interact_btn.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	world_interact_btn.offset_left=-175
	world_interact_btn.offset_right=175
	world_interact_btn.offset_top=-118
	world_interact_btn.offset_bottom=-62
	world_interact_btn.pressed.connect(_trigger_world_landmark_prompt)
	ui_v2_layer.add_child(world_interact_btn)

	boat_transition=TransitionScript.new()
	ui_v2_layer.add_child(boat_transition)
	_apply_accessibility_prefs()

func _apply_accessibility_prefs():
	var acc:Dictionary=book.accessibility()
	SfxScript.set_enabled(bool(acc.get("sfx_enabled",true)))
	ReadAloudScript.sync_from_book(book)
	var cb:bool=bool(acc.get("colorblind_patterns",false))
	var rm:bool=bool(acc.get("reduced_motion",false))
	if boss_board_layer!=null: boss_board_layer.set_colorblind_patterns(cb)
	if workbench_layer!=null: workbench_layer.set_colorblind_patterns(cb)
	if sanctuary_ctrl!=null and is_instance_valid(sanctuary_ctrl):
		sanctuary_ctrl.set_reduced_motion(rm)
	if land!=null and land.weather_atmosphere_3d!=null:
		land.weather_atmosphere_3d.sync_from_book(book)
	if hud_layer!=null:
		hud_layer.set_left_handed(bool(acc.get("left_handed",false)))

func _set_web_journey_tag(tag:String):
	if OS.has_feature("web"):
		var doc=JavaScriptBridge.get_interface("document")
		var caption="灵兽奇境 · %s · %s · %d/22"%[book.ch.name,tag,book.progress]
		doc.body.setAttribute("data-journey",caption)
		get_window().title=caption

func _sync_input_arbiter_zones():
	if input_arbiter==null: return
	var acc:Dictionary=book.accessibility()
	var card_rect:Rect2=hud_layer.get_profile_card_rect() if hud_layer and hud_layer.visible else Rect2()
	input_arbiter.configure_zones(Vector2(maxf(w,1024.0),maxf(h,768.0)),bool(acc.get("left_handed",false)),card_rect)
	input_arbiter.modal_active=(
		(handbook_2 and handbook_2.visible)
		or (workbench_layer and workbench_layer.visible)
		or (boss_board_layer and boss_board_layer.visible)
		or (blind_assessment_layer and blind_assessment_layer.visible)
		or (ecology_observe_layer and ecology_observe_layer.visible)
		or (profession_workshop_layer and profession_workshop_layer.visible)
		or (campaign_layer and campaign_layer.visible)
		or (living_world_layer and living_world_layer.visible)
		or (portfolio_studio_layer and portfolio_studio_layer.visible)
		or (world_adventure_layer and world_adventure_layer.visible)
		or (pwa_comfort_layer and pwa_comfort_layer.visible)
		or (homestead_well_layer and homestead_well_layer.visible)
		or (chronicle_guild_layer and chronicle_guild_layer.visible)
		or (all_age_academy_layer and all_age_academy_layer.visible)
	)

func enable_hud_v2(enabled:bool):
	use_hud_v2=enabled
	if handbook_2: handbook_2.hud_v2_enabled=enabled
	if ui: ui.visible=not (enabled and screen=="explore")
	if hud_layer:
		hud_layer.visible=enabled and screen=="explore"
		if enabled:
			hud_layer.set_left_handed(bool(book.accessibility().get("left_handed",false)))
	_sync_input_arbiter_zones()

func open_handbook_v2(tab_idx:int=0):
	if handbook_2==null or game_root==null: return
	_release_active_preview()
	handbook_2.hud_v2_enabled=use_hud_v2
	game_root.transition_to(GameRootScript.UiState.HANDBOOK_OPEN,{"tab":tab_idx},true)
	handbook_2.open_handbook(book,tab_idx)
	_set_web_journey_tag("万象手册2.0")
	_sync_input_arbiter_zones()

func _on_handbook_2_closed():
	if game_root: game_root.close_overlay()
	if screen=="explore": _set_web_journey_tag("探索")
	_sync_input_arbiter_zones()

func open_workbench(dsl:Dictionary={}):
	if workbench_layer==null or game_root==null: return
	_release_active_preview()
	game_root.transition_to(GameRootScript.UiState.WORKBENCH_OPEN,{"workbench_id":dsl.get("workbench_id","WB_WE01_PARITY")},true)
	workbench_layer.open_workbench(dsl)
	_set_web_journey_tag("实验反证台")
	_sync_input_arbiter_zones()

func _on_workbench_submitted(wid:String,res:Dictionary):
	if game_root:
		game_root.submit_workbench_result(wid,res)
	var passed:bool=bool(res.get("passed",false))
	if passed:
		if wid=="WB_WE04_DUAL":
			book.set_quest_state("WE04","completed")
			book.record_evidence({
				"cluster_id":"MATH_OPT_LP",
				"item_id":wid+"_"+str(res.get("mode","")),
				"family_id":"FAM_WE04_DUAL",
				"variant_root":"V_WE04_DUAL_36",
				"exposure":"public_story",
				"independent":true
			})
		elif wid=="WB_WE03_SECDED":
			book.set_quest_state("WE03","completed")
			book.record_evidence({
				"cluster_id":"LOG_CODING_VERIFY",
				"item_id":wid+"_"+str(res.get("mode","")),
				"family_id":"FAM_WE03_SECDED",
				"variant_root":"V_WE03_SECDED",
				"exposure":"public_story",
				"independent":true
			})
		elif wid=="WB_WE02_DISPATCH":
			book.set_quest_state("WE02","completed")
			book.record_evidence({
				"cluster_id":"MATH_OPT_LP",
				"item_id":wid+"_"+str(res.get("mode","")),
				"family_id":"FAM_WE02_DISPATCH",
				"variant_root":"V_WE02_DISPATCH",
				"exposure":"public_story",
				"independent":true
			})
		else:
			book.set_quest_state("WE01","stage_3_coordinating")
			book.record_evidence({
				"cluster_id":"MATH_MOD_CYCLE",
				"item_id":wid+"_"+str(res.get("mode","")),
				"family_id":"FAM_WE01_12BEAT",
				"variant_root":"V_WE01_BEACON",
				"exposure":"public_story",
				"independent":true
			})
		persist()
	if boss_waiting_workbench:
		boss_waiting_workbench=false
		if boss_board_layer:
			boss_board_layer.on_workbench_completed(passed)
	elif screen=="explore":
		_set_web_journey_tag("探索")
	_sync_input_arbiter_zones()

func _on_workbench_dismissed(_wid:String,_draft:Dictionary):
	var was_boss_wb:bool=boss_waiting_workbench
	boss_waiting_workbench=false
	if game_root: game_root.close_overlay()
	if was_boss_wb and boss_board_layer:
		boss_board_layer.on_workbench_completed(false)
	if screen=="explore": _set_web_journey_tag("探索")
	_sync_input_arbiter_zones()

func open_blind_assessment(cluster_id:String="MATH_PART_WHOLE", target_level:String="", target_behavior:String=""):
	if blind_assessment_layer==null or game_root==null: return
	_release_active_preview()
	if world_interact_btn: world_interact_btn.visible=false
	game_root.transition_to(GameRootScript.UiState.WORKBENCH_OPEN,{"blind_cluster":cluster_id},true)
	blind_assessment_layer.open_cluster(book,cluster_id,target_level,target_behavior)
	_set_web_journey_tag("隔离盲测")
	_sync_input_arbiter_zones()

func open_ecology_observe(species_id:String="EC09"):
	if ecology_observe_layer==null or game_root==null: return
	_release_active_preview()
	if world_interact_btn: world_interact_btn.visible=false
	game_root.transition_to(GameRootScript.UiState.WORKBENCH_OPEN,{"ecology":species_id},true)
	ecology_observe_layer.open_observation(book,species_id)
	_set_web_journey_tag("灵兽生态观察")
	_sync_input_arbiter_zones()

func open_profession_workshop(project_id:String="CX01"):
	if profession_workshop_layer==null or game_root==null: return
	_release_active_preview()
	if world_interact_btn: world_interact_btn.visible=false
	game_root.transition_to(GameRootScript.UiState.WORKBENCH_OPEN,{"workshop":project_id},true)
	profession_workshop_layer.open_workshop(book,project_id)
	_set_web_journey_tag("双职筹码工坊")
	_sync_input_arbiter_zones()

func open_campaign_vol1(vol_id:String="VOL1"):
	if campaign_layer==null or game_root==null: return
	_release_active_preview()
	if world_interact_btn: world_interact_btn.visible=false
	game_root.transition_to(GameRootScript.UiState.WORKBENCH_OPEN,{"campaign":vol_id},true)
	campaign_layer.open_campaign(book,vol_id)
	var vtag:String="第二部Vol4剧场" if vol_id=="VOL4" else ("第二部Vol3剧场" if vol_id=="VOL3" else ("第二部Vol2剧场" if vol_id=="VOL2" else "第二部Vol1剧场"))
	_set_web_journey_tag(vtag)
	_sync_input_arbiter_zones()

func open_living_world(tab_idx:int=0):
	if living_world_layer==null or game_root==null: return
	_release_active_preview()
	if world_interact_btn: world_interact_btn.visible=false
	game_root.transition_to(GameRootScript.UiState.WORKBENCH_OPEN,{"living_world":tab_idx},true)
	living_world_layer.open_living_world(book,tab_idx)
	_set_web_journey_tag("活态群岛日常")
	_sync_input_arbiter_zones()

func open_portfolio_studio(tab_idx:int=0):
	if portfolio_studio_layer==null or game_root==null: return
	_release_active_preview()
	if world_interact_btn: world_interact_btn.visible=false
	game_root.transition_to(GameRootScript.UiState.WORKBENCH_OPEN,{"portfolio_studio":tab_idx},true)
	portfolio_studio_layer.open_studio(book,tab_idx)
	_set_web_journey_tag("学习档案与盲试工坊")
	_sync_input_arbiter_zones()

func open_world_adventure(tab_idx:int=0,focus_id:String=""):
	if world_adventure_layer==null or game_root==null: return
	_release_active_preview()
	if world_interact_btn: world_interact_btn.visible=false
	game_root.transition_to(GameRootScript.UiState.WORKBENCH_OPEN,{"world_adventure":tab_idx},true)
	world_adventure_layer.open_world_adventure(book,tab_idx,focus_id)
	_set_web_journey_tag("大世界实体冒险")
	_sync_input_arbiter_zones()

func open_pwa_comfort():
	if pwa_comfort_layer==null or game_root==null: return
	_release_active_preview()
	if world_interact_btn: world_interact_btn.visible=false
	game_root.transition_to(GameRootScript.UiState.WORKBENCH_OPEN,{"pwa_comfort":true},true)
	pwa_comfort_layer.open_panel(book)
	_set_web_journey_tag("语音天气与离线助手")
	_sync_input_arbiter_zones()

func open_homestead_well(tab_idx:int=0):
	if homestead_well_layer==null or game_root==null: return
	_release_active_preview()
	if world_interact_btn: world_interact_btn.visible=false
	# 契约 25：可写面板使用 WORKBENCH_OPEN，切后台不按只读跳过落盘
	game_root.transition_to(GameRootScript.UiState.WORKBENCH_OPEN,{"homestead_well":tab_idx},true)
	homestead_well_layer.open_panel(book,tab_idx)
	_set_web_journey_tag("旧风井家园与伙伴深度")
	_sync_input_arbiter_zones()

func open_chronicle_guild(tab_idx:int=0):
	if chronicle_guild_layer==null or game_root==null: return
	_release_active_preview()
	if world_interact_btn: world_interact_btn.visible=false
	game_root.transition_to(GameRootScript.UiState.WORKBENCH_OPEN,{"chronicle_guild":tab_idx},true)
	chronicle_guild_layer.open_panel(book,tab_idx)
	_set_web_journey_tag("长篇支线与带徒远足")
	_sync_input_arbiter_zones()

func open_all_age_academy(tab_idx:int=0):
	if all_age_academy_layer==null or game_root==null: return
	_release_active_preview()
	if world_interact_btn: world_interact_btn.visible=false
	# 契约 25：可写业务面板使用 WORKBENCH_OPEN（非只读 HANDBOOK_OPEN），切后台不丢写入
	game_root.transition_to(GameRootScript.UiState.WORKBENCH_OPEN,{"all_age_academy":tab_idx},true)
	all_age_academy_layer.open_panel(book,tab_idx)
	_set_web_journey_tag("全龄学坊与分层回访")
	_sync_input_arbiter_zones()

func _apply_hero_body_scale():
	if hero!=null and is_instance_valid(hero):
		hero.scale=Vector3.ONE*.92*GrowthEngineScript.get_hero_body_scale(book)

func _trigger_world_landmark_prompt():
	if active_world_prompt.is_empty(): return
	var kind:String=str(active_world_prompt.get("kind",""))
	var target_id:String=str(active_world_prompt.get("id",""))
	if world_interact_btn: world_interact_btn.visible=false
	if kind=="portal":
		enter_sanctuary_slice(target_id)
	elif kind=="wild":
		open_world_adventure(1,target_id)
	elif kind=="flower_cart":
		open_world_adventure(0,target_id)

func _on_vertical_slice_requested(slice_id:String):
	if handbook_2 and handbook_2.visible:
		handbook_2.close_handbook()
	match slice_id:
		"LIVING_WORLD":
			open_living_world(0)
		"PORTFOLIO_STUDIO":
			open_portfolio_studio(0)
		"PATTERN_STUDIO":
			open_portfolio_studio(2)
		"WISHBOOK":
			open_portfolio_studio(3)
		"WORLD_ADVENTURE":
			open_world_adventure(0)
		"WILD_TRACKING":
			open_world_adventure(1)
		"PWA_COMFORT":
			open_pwa_comfort()
		"WIND_WELL":
			open_homestead_well(0)
		"HOMESTEAD_LEDGER":
			open_homestead_well(1)
		"COMPANION_GROWTH":
			open_homestead_well(2)
		"CHRONICLE_GUILD":
			open_chronicle_guild(0)
		"APPRENTICE_GUILD":
			open_chronicle_guild(1)
		"SEASONAL_RELAY":
			open_chronicle_guild(2)
		"GRASS_EXCURSION":
			open_chronicle_guild(3)
		"ALL_AGE_ACADEMY":
			open_all_age_academy(0)
		"VOL1":
			open_campaign_vol1("VOL1")
		"VOL2":
			open_campaign_vol1("VOL2")
		"VOL3":
			open_campaign_vol1("VOL3")
		"VOL4":
			open_campaign_vol1("VOL4")
		"WE01":
			open_workbench()
		"WE02":
			open_workbench()
			if workbench_layer: workbench_layer.open_we02_tight_bound()
		"WE03":
			open_workbench()
			if workbench_layer: workbench_layer.open_we03_secded_bound()
		"WE04":
			open_workbench()
			if workbench_layer: workbench_layer.open_we04_dual_bound()
		"RD01":
			enter_sanctuary_slice("RD01")
		"RD02":
			enter_sanctuary_slice("RD02")
		"RD03":
			enter_sanctuary_slice("RD03")
		"RD04":
			enter_sanctuary_slice("RD04")
		"RD05":
			enter_sanctuary_slice("RD05")
		"RD06":
			enter_sanctuary_slice("RD06")
		"RD07":
			enter_sanctuary_slice("RD07")
		"RD08":
			enter_sanctuary_slice("RD08")
		"BG01":
			enter_boss_board_slice("BG01")
		"BG02":
			enter_boss_board_slice("BG02")
		"BG03":
			enter_boss_board_slice("BG03")
		"BG04":
			enter_boss_board_slice("BG04")
		"BG05":
			enter_boss_board_slice("BG05")
		"BG06":
			enter_boss_board_slice("BG06")
		"BG07":
			enter_boss_board_slice("BG07")
		"BG08":
			enter_boss_board_slice("BG08")
		"EP01":
			open_ecology_observe("EC09")
		"EP02":
			open_ecology_observe("EC34")
		"EP03":
			open_ecology_observe("EC10")
		"EP04":
			open_ecology_observe("EC36")
		_:
			if slice_id.begins_with("CX"):
				open_profession_workshop(slice_id)
			else:
				open_workbench()

func enter_sanctuary_slice(sanctuary_id:String="RD01"):
	var dsl_path:String="res://data/sanctuary_%s.json"%sanctuary_id.to_lower()
	if pack_loader!=null:
		var vol_key:String="vol4" if sanctuary_id in ["RD07","RD08"] else ("vol3" if sanctuary_id in ["RD05","RD06"] else ("vol2" if sanctuary_id in ["RD03","RD04"] else "vol1"))
		pack_loader.mount_volume_pack(vol_key)
		pack_loader.preload_scene_async([dsl_path])
	var do_enter:=func():
		if sanctuary_ctrl!=null and is_instance_valid(sanctuary_ctrl):
			sanctuary_ctrl.restore_camera(cam)
			sanctuary_ctrl.restore_outdoor_vegetation()
			sanctuary_ctrl.queue_free()
		sanctuary_ctrl=SanctuaryScript.new()
		sanctuary_ctrl.name="Sanctuary_"+sanctuary_id
		add_child(sanctuary_ctrl)
		var bmk:Dictionary=book.get_sanctuary_bookmark(sanctuary_id)
		sanctuary_ctrl.setup(dsl_path,self,bmk,selected,book.state.hat)
		sanctuary_ctrl.set_reduced_motion(bool(book.accessibility().get("reduced_motion",false)))
		sanctuary_ctrl.activate_camera(cam)
		sanctuary_ctrl.room_changed.connect(func(rid,fl):
			if game_root:
				game_root.update_sanctuary_snapshot(sanctuary_ctrl.export_bookmark())
				game_root.publish_hud_snapshot({"sanctuary_floor":fl,"info_text":"室内三层秘境 · "+rid})
		)
		sanctuary_ctrl.proxy_reading_updated.connect(func(txt,_val):
			if game_root:
				game_root.update_sanctuary_snapshot(sanctuary_ctrl.export_bookmark())
				game_root.publish_hud_snapshot({"proxy_reading":txt})
		)
		if sanctuary_ctrl.has_signal("anchor_lit"):
			sanctuary_ctrl.anchor_lit.connect(_on_sanctuary_anchor_lit)
		var outdoor_pose:Dictionary={"pos":[pos.x,pos.y,pos.z],"yaw":yaw,"heading":heading}
		game_root.enter_sanctuary(sanctuary_id,outdoor_pose,sanctuary_ctrl.export_bookmark())
		if ui: ui.visible=false
		if hud_layer: hud_layer.visible=true
		if sanctuary_panel_layer: sanctuary_panel_layer.bind_sanctuary(sanctuary_ctrl)
		game_root.publish_hud_snapshot({"sanctuary_floor":sanctuary_ctrl.current_floor(),"info_text":"已进入 %s 三层秘境，右上剖面卡可挂签暂离"%sanctuary_id})
		_set_web_journey_tag("三层秘境"+sanctuary_id)
		_sync_input_arbiter_zones()
	if boat_transition!=null:
		boat_transition.play_transition("正在驶入 %s 三层秘境……"%sanctuary_id,do_enter,bool(book.accessibility().get("reduced_motion",false)))
	else:
		do_enter.call()

func exit_sanctuary_with_bookmark():
	if sanctuary_ctrl==null or not is_instance_valid(sanctuary_ctrl): return
	SfxScript.play("bookmark")
	var snap:Dictionary=sanctuary_ctrl.export_bookmark()
	if sanctuary_panel_layer: sanctuary_panel_layer.detach_sanctuary()
	sanctuary_ctrl.restore_camera(cam)
	sanctuary_ctrl.restore_outdoor_vegetation()
	sanctuary_ctrl.queue_free()
	sanctuary_ctrl=null
	var pose:Dictionary=game_root.bookmark_and_exit_sanctuary(snap)
	if pose.has("pos") and pose.pos is Array and pose.pos.size()==3:
		pos=Vector3(float(pose.pos[0]),float(pose.pos[1]),float(pose.pos[2]))
	if pose.has("yaw"): yaw=float(pose.yaw)
	if pose.has("heading"): heading=float(pose.heading)
	if ui: ui.visible=not use_hud_v2
	if hud_layer: hud_layer.visible=use_hud_v2 and screen=="explore"
	if screen=="explore": _set_web_journey_tag("探索")
	_sync_input_arbiter_zones()

func enter_boss_board_slice(boss_id:String="BG01"):
	active_boss_id=boss_id
	var squad:Array=book.profile().ecology.get("active_squad",[])
	var step_mode:bool=bool(book.accessibility().get("step_by_step_boss",true))
	var preset:Dictionary=BoardBattleScript.PRESET_BG01_3X4
	match boss_id:
		"BG02": preset=BoardBattleScript.PRESET_BG02_3X4
		"BG03": preset=BoardBattleScript.PRESET_BG03_3X4
		"BG04": preset=BoardBattleScript.PRESET_BG04_3X4
		"BG05": preset=BoardBattleScript.PRESET_BG05_3X4
		"BG06": preset=BoardBattleScript.PRESET_BG06_3X4
		"BG07": preset=BoardBattleScript.PRESET_BG07_3X4
		"BG08": preset=BoardBattleScript.PRESET_BG08_3X4
	board_battle=BoardBattleScript.new(preset,squad,step_mode)
	boss_waiting_workbench=false
	game_root.transition_to(GameRootScript.UiState.BOSS_BOARD,{"battle_id":boss_id},true)
	if ui: ui.visible=false
	if hud_layer: hud_layer.visible=false
	if boss_board_layer:
		boss_board_layer.bind_book(book)
		boss_board_layer.set_colorblind_patterns(bool(book.accessibility().get("colorblind_patterns",false)))
		boss_board_layer.open_battle(board_battle)
	_set_web_journey_tag("节拍棋盘"+boss_id)
	_sync_input_arbiter_zones()

func _on_sanctuary_anchor_lit(sid:String):
	# 幂等结算秘境星锚点亮奖励，严禁重复点击刷取星航职阶，且仅 RD01 结算 WJ01
	var badge_id:String=sid+"_ANCHOR_LIT"
	var already_lit:bool=badge_id in book.profile().adventure.badges
	if not already_lit:
		book.grant_badge(badge_id)
		book.add_star_rank(1)
	if sid=="RD01":
		book.set_quest_state("WJ01","completed")
	if game_root and sanctuary_ctrl!=null and is_instance_valid(sanctuary_ctrl):
		game_root.update_sanctuary_snapshot(sanctuary_ctrl.export_bookmark())
	persist()

func _on_boss_board_closed(won:bool,_summary:Dictionary):
	boss_waiting_workbench=false
	if won:
		var badge_id:String=active_boss_id+"_CLEARED"
		if not (badge_id in book.profile().adventure.badges):
			book.grant_badge(badge_id)
			book.add_star_rank(1)
		persist()
	if game_root:
		game_root.transition_to(GameRootScript.UiState.EXPLORE_CALM,{},true)
	if ui: ui.visible=not use_hud_v2
	if hud_layer: hud_layer.visible=use_hud_v2 and screen=="explore"
	if screen=="explore": _set_web_journey_tag("探索")
	_sync_input_arbiter_zones()

func _release_active_preview():
	if active_preview_frame!=null and is_instance_valid(active_preview_frame):
		active_preview_frame.queue_free()
	active_preview_frame=null
	portrait=null

func count_active_subviewports() -> int:
	return find_children("*","SubViewport",true,false).size()

func build_land():
	rewards.clear()
	heading=PI
	camera_lift=0.
	flight_velocity=Vector3.ZERO
	if land: land.queue_free()
	land=Land.new()
	add_child(land)
	land.build(book)
	day_cycle.attach(land)
	encounters=preload("res://scripts/encounters.gd").new(self)
	pos=land.spawn
	camera_lift=land.floor_height(pos)
	camera_ratio=1.
	camera_zoom=1.
	orbit_velocity=0.
	yaw=0.0
	altitude=0.0
	jump_speed=0.0
	speed=0.
	launch=0.
	landing=0.
	compression=0.
	visiting=false
	path.clear()

func models(hat=book.state.hat):
	if hero: hero.queue_free()
	if pet: pet.queue_free()
	# 契约 24：3 套共享基础骨架 + 轻量化独立帽子挂件（总包体 <= 1.8 MB）
	hero=load("res://data/hero_"+selected+".scn").instantiate()
	var head_node=hero.get_node_or_null("Chest/Head")
	if head_node!=null:
		var crown=head_node.get_node_or_null("Crown")
		if crown!=null:
			crown.visible=(hat=="none")
		var socket=head_node.get_node_or_null("HatSocket")
		if socket!=null:
			for c in socket.get_children():
				socket.remove_child(c)
				c.queue_free()
			if hat!="none":
				var hat_path="res://data/hat_"+hat+".scn"
				if ResourceLoader.exists(hat_path):
					var hat_inst=load(hat_path).instantiate()
					socket.add_child(hat_inst)
	var silk=ShaderMaterial.new()
	silk.shader=preload("res://scripts/porcelain.gdshader")
	for part in hero.find_children("*","MeshInstance3D"): part.material_override=silk
	motion=preload("res://scripts/motion.gd").new(hero)
	add_child(hero)
	var buddy=book.data.catalogs.HERO_CATALOG[selected].starterPet if screen=="select" or book.state.pet=="" else book.state.pet
	pet=Creature.make(buddy,true)
	add_child(pet)
	pet.scale=Vector3.ONE*.323
	pet.position=pos+Vector3(1,1.55,0)
	hero.rotation.y=-.34
	_apply_hero_body_scale()

func persist():
	save_error=not book.save()

func voice(phrase):
	if DisplayServer.get_name()=="headless": return
	for line in book.data.voices:
		if line.begins_with(phrase):
			audio.stream=load("res://data/"+book.data.voices[line])
			audio.play()
			return

func style(bg,r=23,edge=Color.TRANSPARENT,shadow=0):
	var s=StyleBoxFlat.new()
	s.bg_color=bg
	s.set_corner_radius_all(r)
	if edge.a>0:
		s.border_color=edge
		s.set_border_width_all(2)
	s.shadow_size=shadow
	s.shadow_color=Color("112d3940")
	s.shadow_offset=Vector2(0,shadow*.45)
	return s

func put(node,x,y,sx,sy):
	ui.add_child(node)
	node.position=Vector2(x,y)
	node.size=Vector2(sx,sy)
	return node

func rect(x,y,sx,sy,bg,r=24,edge=Color.TRANSPARENT):
	var box=Panel.new()
	box.mouse_filter=Control.MOUSE_FILTER_IGNORE
	box.add_theme_stylebox_override("panel",style(bg,r,edge,8 if r else 0))
	return put(box,x,y,sx,sy)

func label(text,x,y,sx,sy,sz=24,color=INK,left=false):
	var l=Label.new()
	l.clip_text=true
	l.text=text
	l.add_theme_font_size_override("font_size",sz)
	l.add_theme_color_override("font_color",color)
	l.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT if left else HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter=Control.MOUSE_FILTER_IGNORE
	put(l,x,y,sx,sy)
	l.set_deferred("size",Vector2(sx,sy))
	return l

func button(text,x,y,sx,sy,call,bg=PAPER,fg=INK,sz=23):
	var b=Button.new()
	b.text=text
	b.focus_mode=Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size",sz)
	for key in ["font_color","font_hover_color","font_pressed_color","font_disabled_color"]:
		b.add_theme_color_override(key,fg)
	for key in ["normal","hover","pressed","disabled"]:
		var tint=bg.lightened(.09) if key=="hover" else (bg.darkened(.12) if key=="pressed" else bg)
		b.add_theme_stylebox_override(key,style(tint,mini(23,int(sy/2)),Color("ffffff55"),4))
	b.pressed.connect(call)
	return put(b,x,y,sx,sy)

func clear(mode):
	if encounters: encounters.detach()
	if mode=="house": day_cycle.environment_light(0.,0.)
	elif screen=="house": day_cycle.update_light()
	if expedition:
		expedition=null
		land.ground_shadow.show()
		cam.fov=49
	if grove:
		grove=null
		land.ground_shadow.show()
		cam.fov=49
	if rail:
		rail=null
		cam.fov=49
	if field:
		field=null
		land.ground_shadow.show()
		cam.fov=49
	_release_active_preview()
	if room:
		room.queue_free()
		room=null
	land.visible=mode!="house"
	hero.visible=land.visible
	pet.visible=land.visible
	if mode!="house": furnishing=""
	screen=mode
	if game_root!=null:
		if mode=="explore":
			game_root.transition_to(GameRootScript.UiState.EXPLORE_CALM,{},true)
		elif mode in ["journal","pets","talents","study","chapters","outfit","clock","side","flight"]:
			game_root.transition_to(GameRootScript.UiState.HANDBOOK_OPEN,{"legacy_screen":mode},true)
	if hud_layer!=null:
		hud_layer.visible=use_hud_v2 and mode=="explore"
	_sync_input_arbiter_zones()
	if mode!="talk": speaker=null
	if OS.has_feature("web"):
		var names={"talents":"主角成长","clock":"岛上时间","talk":"交谈","soar":"飞越群岛","flight":"金乌飞行","select":"选择探险家","explore":"探索","journal":"主线","pets":"伙伴","side":"副本","intro":"关卡","play":"挑战","result":"结算","chapters":"星图","house":"树屋","study":"学习册","outfit":"试衣间"}
		var doc=JavaScriptBridge.get_interface("document")
		var caption="灵兽奇境 · %s · %s · %d/22"%[book.ch.name,names[mode],book.progress]
		doc.body.setAttribute("data-journey",caption)
		get_window().title=caption
	orbit=-1
	for child in ui.get_children():
		ui.remove_child(child)
		child.queue_free()
	if land:
		land.gate.visible=mode!="select" and book.progress<22
		for t in land.trail: t.visible=false

func redraw():
	match screen:
		"select": show_select()
		"explore": explore(false)
		"journal": journal()
		"pets": pets(pet_preview)
		"clock": clock_menu()
		"talents": talents()
		"talk": converse(speaker)
		"side": side()
		"intro": intro()
		"play": draw_game()
		"result": result()
		"chapters": chapters()
		"flight": flight_menu()
		"house": house()
		"study": study(page)
		"outfit": outfit(preview)

func title(t,x,y,sx,sz):
	label(t,x+2,y+5,sx,sz*1.5,sz,Color("103948a6"),true)
	label(t,x,y,sx,sz*1.5,sz,PAPER,true)

func show_select():
	clear("select")
	var narrow=w/h<1
	var meta=book.data.catalogs.HERO_CATALOG[selected]
	var x=w*.062
	var top=h*.14 if not narrow else h*.07
	var grad=Gradient.new()
	grad.set_color(0,Color("092e48ca"))
	grad.set_color(1,Color("12345700"))
	var tex=GradientTexture2D.new()
	tex.gradient=grad
	tex.fill_to=Vector2(.68,0) if not narrow else Vector2(0,.5)
	var wash=TextureRect.new()
	wash.texture=tex
	wash.mouse_filter=Control.MOUSE_FILTER_IGNORE
	put(wash,0,0,w,h)
	label("★   万  象  岛  大  冒  险",x+6,top-26,470,46,26,GOLD,true)
	title("灵兽奇境",x,top+12,620,94)
	label("第%d章    /    %s"%[book.state.chapter+1,book.ch.name],x+6,top+158,520,55,29,PAPER,true)
	var y=h-395
	rect(x,y,516,337,Color("103d47f2"),34,Color("ffe5ab8a"))
	label("选择探险家",x+28,y+17,265,49,24,MINT,true)
	for i in 3:
		var id=["fox","panda","bunny"][i]
		var on=id==selected
		button(book.data.catalogs.HERO_CATALOG[id].name,x+26+158*i,y+80,145,65,choose.bind(id),PAPER if on else Color("2e5961"),INK if on else PAPER)
	label(meta.title+"   ·   "+book.data.catalogs.SPIRIT_CATALOG[meta.starterPet].name,x+25,y+154,470,65,23,PAPER)
	button("出发探险    →",x+26,y+230,464,78,enter,GOLD,INK,30)
	if book.state.hero!="": button("返回",w-166,40,130,62,resume)

func choose(id):
	selected=id
	models()
	show_select()

func resume():
	selected=book.state.hero
	screen="explore"
	models()
	explore()

func enter():
	book.select(selected)
	persist()
	voice("欢迎来到")
	explore()

func explore(reset=true):
	clear("explore")
	if reset:
		visiting=false
		path.clear()
		camera_lift=land.floor_height(pos)
		cam.fov=49
		hero.rotation.y=heading
		motion.reset_direction()
		pet.position=pos+Vector3(1.3,1.55+camera_lift,0).rotated(Vector3.UP,yaw)
	var n=book.progress
	button("★  "+book.data.catalogs.HERO_CATALOG[selected].name,32,30,150,75,pets,INK,PAPER,25)
	counter=button("",196,30,186,75,side,INK,GOLD)
	button("学习册",536,30,135,75,study,INK,MINT)
	button("换装",685,30,126,75,outfit,INK,GOLD)
	button("树屋",396,30,126,75,house,INK,MINT)
	button("村庄",825,30,92,75,visit_village,INK,MINT,23)
	if land.dawn:
		time_button=button(day_cycle.caption(),32,128,223,69,clock_menu,INK,GOLD,23)
	level_button=button("",w-243,128,211,69,talents,INK,GOLD,22)
	handbook_v2_button=button("万象手册 2.0",w-243,214,211,62,open_handbook_v2.bind(0),SEA,GOLD,21)
	chat_button=button("",w*.5-162,h-211,324,78,talk,SEA,PAPER,24)
	enter_house=button("进入树屋",w*.5-114,h-208,228,76,house,GOLD,INK)
	action=button("主线  %d/22"%n,w-350,30,176,75,journal,INK,PAPER)
	button("星图",w-160,30,130,75,chapters,INK,MINT)
	goal=button("",w*.5-237,128,474,72,guide,GOLD,INK,23)
	pad=put(Pad.new(),55,h-242,194,194)
	if land.dawn and book.state.flags.has("boss_defeated"):
		button("金乌飞行",w-209,h-284,163,74,flight_menu,INK,GOLD,23)
	button("跳跃",w-189,h-187,127,127,jump,Color("fff7dedd"),INK,27)
	info=label("",w/2-310,h-108,620,70,20,PAPER)
	info.add_theme_color_override("font_outline_color",INK)
	info.add_theme_constant_override("outline_size",6)
	encounters.bind()
	refresh_hud()

func talents():
	preload("res://scripts/talents.gd").panel(self)

func distribute(i,delta):
	if screen=="talents" and book.adjust(i,delta):
		persist()
		talents()

func refresh_hud():
	level_button.text="成长  Lv.%d"%book.level()+("   +%d"%book.points() if book.points()>0 else "")
	counter.text="橡果  %d  ·  副本"%int(book.state.nuts)
	enter_house.visible=land.near_door(pos) and altitude<=0 and path.is_empty()
	var current_title=stage_title(book.progress) if book.progress<22 else ""
	var who=land.nearby(pos) if altitude<=0 and path.is_empty() else null
	chat_button.visible=who!=null
	if who:
		chat_button.text="交谈    ·    "+who.title
		chat_button.position.y=h-(300 if enter_house.visible else 211)
	if visiting:
		goal.text="前往村庄    ·    停止"
	elif book.progress>=22:
		goal.text=book.ch.name+"  ·  章节完成，打开星图"
	elif not path.is_empty(): goal.text="前往 "+current_title+"    ·    停止"
	else:
		var dist=pos.distance_to(land.sites[book.progress])
		goal.text=("进入  " if dist<3.4 else "寻路  ")+current_title+("    ›" if dist<3.4 else "    %d 米"%ceili(dist))
	info.text="存档未写入，请检查存储空间" if save_error else ("移动摇杆可以随时接管" if path.size() else "拖动画面转向   ·   点击金色任务开始寻路")
	if not save_error and path.is_empty():
		var p1_tier:=TieredVoyageScript.get_part1_tier(book)
		if p1_tier!="standard":
			info.text="当前第一部分层：%s   ·   拖动画面转向"%str(TieredVoyageScript.TIER_LABELS.get(p1_tier,p1_tier))

	if land.dawn and not save_error:
		var notice=land.dawn.message(pos)
		if not notice.is_empty(): info.text=notice

	if encounters.active:
		goal.text=encounters.ACTION[encounters.kind]+"   ·   "+current_title
		chat_button.hide()
		enter_house.hide()
		info.text="移动收集金色星火    %d / 3"%encounters.count if encounters.kind=="f" else "走远可取消，随时回来重试"
	elif book.progress<22 and path.is_empty() and pos.distance_to(land.sites[book.progress])<3.4:
		goal.text=encounters.ACTION[encounters.kind]+"   ·   "+current_title
	if game_root!=null and hud_layer!=null and hud_layer.visible:
		game_root.publish_hud_snapshot({
			"goal_text":goal.text,
			"clock_text":day_cycle.caption() if land.dawn else "09:00",
			"info_text":info.text,
			"talk_visible":chat_button.visible,
			"talk_text":chat_button.text,
			"house_visible":enter_house.visible
		})

func clock_menu():
	modal("clock","岛上时间    ·    "+day_cycle.caption(),explore)
	label("早上六点出门，傍晚六点收工。夜里也能继续主线。",w/2-465,h/2-218,930,64,26)
	var slots=["清晨   05:56     等村民出门","白天   10:00     看村民工作","黄昏   17:56     陪村民回家","夜晚   21:00     逛灯火村庄"]
	for i in 4:
		button(slots[i],w/2-378,h/2-128+i*103,756,84,set_time.bind([356.,600.,1076.,1260.][i]),[MINT,GOLD,SEA,INK][i],INK if i<2 else PAPER,26)

func set_time(minutes):
	day_cycle.skip(minutes)
	explore(false)

func talk():
	if screen!="explore" or not chat_button.visible: return
	var who=land.nearby(pos)
	if who: converse(who)

func converse(who):
	speaker=who
	modal("talk",who.title,explore)
	show_creature(who.actor.species,false,w/2-464,h/2-178,284)
	label(who.words(),w/2-140,h/2-179,598,232,29,INK,true)
	var current=book.progress<22 and book.stage(book.progress).flag==who.flag
	if who.actor.species=="mechcoon" and who.done():
		button("矿车试玩",w/2-192,h/2+170,384,87,try_rail,GOLD)
	elif current and who.actor.species in ["beaver","mechcoon"]:
		button("一起帮忙",w/2-192,h/2+170,384,87,intro,GOLD)
	else:
		button("继续探索",w/2-192,h/2+170,384,87,explore,MINT)

func visit_village():
	if land.near_door(pos):
		house()
		return
	var door=land.village_doors[0]
	var best=INF
	for d in land.village_doors:
		var distance=pos.distance_to(d)
		if land.inside(d)!=land.inside(pos): distance+=500.
		if distance<best:
			door=d
			best=distance
	path=land.route(pos,door)
	visiting=not path.is_empty()

func guide():
	if encounters.active and encounters.kind=="d":
		encounters.act()
	elif not path.is_empty():
		path.clear()
		visiting=false
	elif book.progress>=22: chapters()
	elif pos.distance_to(land.sites[book.progress])<3.4: encounters.start()
	else: path=land.route(pos,land.sites[book.progress])

func jump():
	if altitude<=0 and launch<=0 and landing<.10:
		launch=.112
		SfxScript.play("jump_whoosh")

func modal(mode,name,close_action):
	clear(mode)
	rect(0,0,w,h,Color("092b40aa"),0)
	rect(w*.5-538,h*.5-345,1076,690,PAPER,36,Color.WHITE)
	label(name,w*.5-475,h*.5-320,802,66,33,INK,true)
	button("返回",w*.5+352,h*.5-318,141,60,close_action,INK,PAPER)

func flight_menu():
	modal("flight","金乌飞行    ·    选择落脚点",explore)
	for i in land.world.islands.size():
		var isle=land.world.islands[i]
		var open=i==0 or land.dawn.unlocked(isle.id)
		var text=isle.name if open else isle.name+"    ·    "+land.dawn.CLUES[isle.id]
		button(text,w/2-410,h/2-215+i*98,820,81,fly.bind(i),GOLD if open else Color("d4e1d8")).disabled=not open

func fly(index):
	if not land.dawn or not book.state.flags.has("boss_defeated"): return
	var isle=land.world.islands[index]
	if index!=0 and not land.dawn.unlocked(isle.id): return
	var at=land.spawn
	if index!=0:
		for span in land.world.spans:
			if span.island==isle.id:
				var b=land.end(span.b)
				at=b+(land.point(isle)-b).normalized()*3.
	flight_from=hero.position
	flight_to=at
	flight_t=0.
	clear("soar")
	sunbird=Creature.make("sunbird",true)
	room=sunbird
	add_child(sunbird)
	sunbird.scale=Vector3.ONE*1.35
	pet.hide()
	land.gate.hide()
	land.ground_shadow.hide()
	button("直接落地",w-211,42,174,72,land_flight,INK,PAPER)
	land.dawn.alert="金乌已送达    ·    "+isle.name
	soar(0.)

func soar(dt):
	flight_t=minf(1.,flight_t+dt/3.2)
	var t=flight_t
	var arc=sin(t*PI)
	var dest=flight_to+Vector3.UP*land.floor_height(flight_to)
	var p=flight_from.lerp(dest,smoothstep(0.,1.,t))+Vector3.UP*(arc*23.)
	var dir=flight_to-Vector3(flight_from.x,0,flight_from.z)
	dir=dir.normalized() if dir.length_squared()>.01 else Vector3.FORWARD
	sunbird.position=p+Vector3.UP*.56
	sunbird.rotation.y=atan2(dir.x,dir.z)
	sunbird.animate(dt,1.)
	hero.position=p+Vector3.UP*1.19
	hero.rotation.y=sunbird.rotation.y
	motion.pose(dt,0.,1.,0.,0.,false,land.floor_height)
	cam.position=p-dir*(8.+arc*5.)+Vector3.UP*(5.+arc*7.)
	cam.look_at(p+Vector3.UP*1.65)
	land.set_focus(hero.position+Vector3.UP*1.26)
	if t>=1.: land_flight()

func land_flight():
	if screen!="soar": return
	sunbird=null
	land.ground_shadow.show()
	pos=flight_to
	speed=0.
	launch=0.
	landing=0.
	jump_speed=0.
	altitude=0.
	flight_velocity=Vector3.ZERO
	heading=PI
	yaw=0.
	camera_ratio=1.
	explore()
	land.dawn.alert_time=2.5

func chapters():
	modal("chapters","万象星图",explore)
	for i in 3:
		var c=book.data.chapters[i]
		var done=c.mainline.filter(func(m):return book.state.flags.has(m.flag)).size()
		button("第 %d 章     %s     ·     %d / 22     ›"%[i+1,c.name,done],w/2-425,h/2-177+i*145,850,114,travel.bind(i),GOLD if i==book.state.chapter else SEA,INK if i==book.state.chapter else PAPER,29)

func travel(i):
	book.state.chapter=i
	persist()
	build_land()
	explore()

func stage_title(i):
	return "森林引水" if land.dawn and i==1 else book.ch.mainline[i].title

func journal():
	modal("journal",book.ch.name+"    ·    主线旅程",explore)
	for i in 22:
		var done=i<book.progress
		var b=button(("✓ " if done else "")+str(i+1),w/2-470+(i%8)*118,h/2-202+floori(i/8.0)*85,105,72,step_info.bind(i),MINT if done else GOLD if i==book.progress else Color("e0e8dd"))
		b.tooltip_text=stage_title(i)
	info=label("",w/2-462,h/2+72,924,106,24)
	replay_button=button("",w/2-412,h/2+205,396,84,replay_stage,INK,PAPER)
	button("前往当前任务" if book.progress<22 else "打开星图",w/2+16,h/2+205,396,84,start_route,GOLD)
	step_info(mini(21,book.progress))

func start_route():
	explore()
	guide()

func step_info(i):
	var m=book.stage(i)
	selected_step=i
	var done=book.state.flags.has(m.flag)
	info.text=m.title+"    ·    "+(m.story if done else m.hint)
	replay_button.disabled=not done
	replay_button.text="重玩第 %d 关"%[i+1] if done else "选择已完成的关卡重玩"
	replay_button.modulate=Color.WHITE if done else Color("adbdbe")

func replay_stage():
	if screen!="journal": return
	var task=book.stage(selected_step)
	if not book.state.flags.has(task.flag): return
	task.replay=true
	begin(task)

func dungeon(i):
	var task=book.ch.dungeons[i].duplicate(true)
	task.tier=1+int(book.progress>=7)+int(book.progress>=14)+int(book.progress>=19)
	return task

func side():
	modal("side","林间副本    ·    "+book.ch.name,explore)
	for i in 5:
		var task=dungeon(i)
		var done=book.state.flags.has(task.id)
		button(task.name+"    ·    "+encounters.EVENTS[i]+("    已完成" if done else "    ›"),w/2-400,h/2-213+(89 if land.dawn else 99)*i,800,79,begin.bind(task),MINT if done else SEA,INK if done else PAPER,26)

	if land.dawn:
		button("矿车试玩",w/2-400,h/2+244,388,75,try_rail,GOLD,INK)
		button("森林引水    ·    试玩",w/2+12,h/2+244,388,75,try_grove,MINT,INK)

func try_grove():
	if not land.dawn: return
	var task=book.stage(1)
	task.demo=true
	begin(task)

func try_rail():
	if not land.dawn: return
	var task=book.stage(12)
	task.demo=true
	begin(task)

func show_creature(id,companion,x,y,side):
	# 契约 24：全屏严格至多 1 个按需渲染 3D 预览 SubViewport，关闭额外 MSAA
	_release_active_preview()
	var frame=SubViewportContainer.new()
	frame.mouse_filter=Control.MOUSE_FILTER_IGNORE
	put(frame,x,y,side,side)
	frame.stretch=true
	active_preview_frame=frame
	var stage=SubViewport.new()
	stage.own_world_3d=true
	stage.transparent_bg=true
	stage.msaa_3d=Viewport.MSAA_DISABLED
	stage.render_target_update_mode=SubViewport.UPDATE_ALWAYS if screen=="play" else SubViewport.UPDATE_WHEN_VISIBLE
	frame.add_child(stage)
	portrait=Creature.make(id,companion)
	stage.add_child(portrait)
	portrait.pulse=1.
	var lens=Camera3D.new()
	stage.add_child(lens)
	lens.projection=Camera3D.PROJECTION_ORTHOGONAL
	var extent=portrait.bounds
	lens.size=maxf(extent.size.x,extent.size.y)*1.24
	var center=extent.get_center()
	lens.position=center+Vector3(0,.47,6.)
	lens.look_at(center)
	var sun=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-46,-52,0)
	stage.add_child(sun)

func pets(id=book.state.pet):
	modal("pets","灵兽伙伴    ·    "+str(book.state.pets.size())+" / 5",explore)
	pet_preview=id
	var catalog=book.data.catalogs.SPIRIT_CATALOG
	var i=0
	var x=w/2-478
	for key in catalog:
		var status="同行中" if key==book.state.pet else "已结识" if key in book.state.pets else "未相遇"
		button(catalog[key].name+"    ·    "+status,x,h/2-219+i*81,384,68,pets.bind(key),GOLD if key==id else MINT if key in book.state.pets else Color("dfe7de"),INK,22)
		i+=1
	label("经验 %d    ·    星尘 %d"%[int(book.state.xp),int(book.state.dust)],x,h/2+172,384,57,22)
	button("更换探险家",x,h/2+239,384,68,show_select,SEA,PAPER)
	var item=catalog[id]
	rect(w/2-54,h/2-225,535,526,INK,30)
	show_creature(id,true,w/2+78,h/2-220,270)
	label(item.name+"    ·    "+item.element,w/2-40,h/2+39,507,53,26,GOLD)
	label(item.lore,w/2-24,h/2+91,475,106,21,PAPER)
	var unlocked=id in book.state.pets
	button("正在同行" if id==book.state.pet else "一起出发" if unlocked else "探索中结识",w/2+46,h/2+210,337,67,equip.bind(id),MINT if unlocked else Color("c3cfc8")).disabled=not unlocked or id==book.state.pet

func equip(id):
	if not id in book.state.pets: return
	book.state.pet=id
	voice(book.data.catalogs.SPIRIT_CATALOG[id].name+"。")
	persist()
	models()
	explore()

func intro():
	var spec=book.stage(book.progress)
	modal("intro","第 %d 关    ·    "%(book.progress+1)+spec.name,explore)
	var lines=spec.get("lines",spec.get("intro",{}).get("lines",[spec.hint]))
	var body="\n".join(lines).replace("{hero}",book.data.catalogs.HERO_CATALOG[selected].name)
	if spec.has("speaker"): label(spec.speaker,w/2-300,h/2-225,600,59,25,SEA)
	if spec.has("npc"):
		show_creature(spec.npc,false,w/2-480,h/2-171,243)
		label(body,w/2-207,h/2-175,665,239,26,INK,true)
	else: label(body,w/2-433,h/2-185,866,240,30)
	label(spec.get("verse",spec.get("puzzle",{}).get("goal","")),w/2-435,h/2+53,870,115,23,SEA)
	button("开始挑战    →",w/2-215,h/2+203,430,88,begin.bind(spec),GOLD,INK,28)
	if spec.has("puzzle"):
		voice({"classify":"古人照着","complete":"细长的河","tune":"一声平"}[spec.motif])
	elif spec.motif=="battle": voice("小云兽")

func begin(spec):
	audio.stop()
	game=Task.new(book,spec)
	draw_game()

func draw_game():
	if game.status!="play":
		if grove and grove.settle>0.: finish()
		else: result()
		return
	if game.mode in ["quiz","battle","memory"] and not game.spec.has("practice"):
		clear("play")
		expedition=preload("res://scripts/expedition.gd").new()
		room=expedition
		add_child(room)
		expedition.setup(self)
		return
	if game.mode=="grove":
		clear("play")
		grove=preload("res://scripts/grove.gd").new()
		room=grove
		add_child(grove)
		grove.setup(self)
		return
	if game.mode=="rail":
		clear("play")
		rail=preload("res://scripts/rail.gd").new()
		room=rail
		add_child(rail)
		rail.setup(self)
		return
	if game.mode in ["classify","complete","bridge","tune","constellation"]:
		clear("play")
		field=put(preload("res://scripts/field.gd").new(),0,0,w,h)
		field.setup(self)
		button("伙伴提示",35,124,178,57,field.assist,INK,MINT,22)
		show_creature(book.state.pet,true,57,1,134)
		button("返回",w-179,39,139,70,leave_task,INK,PAPER)
		return
	modal("play",game.spec.name,leave_task)
	# 学习册保留直接练习，不走冒险操作，也不消耗培养能力。
	counter=label("",w/2-473,h/2-254,660,47,22,SEA,true)
	label(game.prompt,w/2-471,h/2-208,942,104,29)
	var sx=954./game.choices.size()
	for i in game.choices.size():
		var txt=game.choices[i]
		var x=w/2-477+i*sx
		button("",x,h/2-81,sx-12,290,pick.bind(i),Color("f7c6ac") if i in game.wrong else INK)
		label(txt,x+9,h/2-75,sx-30,278,22 if txt.length()>9 else 26,INK if i in game.wrong else PAPER)
	label(game.hint if game.hint!="" else "轻触卡片作答",w/2-470,h/2+223,940,94,23,SEA)

func pick(i,interactive=false):
	if screen!="play" or game.delay>0 or game.status!="play": return
	var previous=game.prompt
	game.pick(i)
	if game.mode=="battle" and game.skill!="" and game.prompt!=previous and game.wrong.is_empty() and game.hint=="" and not game.prompt.begins_with("点选或拖入"):
		voice(game.prompt)
	save_answer()
	if game.status!="play": finish(interactive)
	elif expedition: expedition.refresh()
	elif rail: rail.refresh()
	elif field: field.refresh()
	else: draw_game()

var award={}
func finish(interactive=false):
	if screen!="play": return
	award={}
	if game.status=="won" and not game.spec.has("practice") and not game.spec.has("demo") and not game.spec.has("replay"):
		award=book.reward(game.spec)
		land.mark_complete(game.spec.get("flag",""))
		persist()
	if interactive and field and game.status=="won":
		field.celebrate()
	else: result()

func result():
	var won=game.status=="won"
	var heading_text=game.spec.name
	if award.has("up"): heading_text+="    ·    等级 %d    能力点 +%d"%[book.level(),award.up]
	modal("result",heading_text,leave_task)
	if game.spec.has("replay"):
		label("挑战完成" if won else "再试一次吧",w/2-432,h/2-164,864,92,45,SEA)
		label("重玩不消耗资源，不改变存档和主线奖励。",w/2-452,h/2-44,904,91,26)
		button("返回主线",w/2-376,h/2+145,344,88,journal,INK,PAPER)
		button("再玩一次",w/2+32,h/2+145,344,88,begin.bind(game.spec),GOLD)
		return
	if game.mode=="grove":
		label("八轮引水完成",w/2-454,h/2-208,908,88,44,SEA)
		label("独立一次完成 %d / 8 轮    ·    未达标 %d 次"%[game.grove.clean,game.grove.mistakes],w/2-449,h/2-100,898,75,26)
		var note="试玩不发奖励，不改变主线进度" if game.spec.has("demo") else game.spec.story
		if not award.is_empty(): note+="\n橡果 +%d    经验 +%d    星尘 +%d"%[award.nuts,award.xp,award.dust]
		if save_error: note="存档未写入，请检查存储空间"
		label(note,w/2-412,h/2-16,824,116,25,SEA)
		button("返回探索",w/2-375,h/2+162,345,87,explore,INK,PAPER)
		var demo=game.spec.has("demo")
		button("再来一轮" if demo else "前往下一站",w/2+30,h/2+162,345,87,try_grove if demo else start_route,GOLD)
		return
	if game.spec.has("demo"):
		label("星晶收集完成！" if won else "矿车到站了",w/2-415,h/2-176,830,84,45,SEA)
		label("星晶  %d / 6    ·    试玩不发放奖励，不改变主线进度"%game.index,w/2-449,h/2-56,898,109,26)
		button("返回探索",w/2-372,h/2+155,330,87,explore,INK,PAPER)
		button("再跑一趟",w/2+42,h/2+155,330,87,try_rail,GOLD)
		return
	if game.spec.has("practice"):
		var q=game.questions[0]
		var again=q.id in book.state.mistakes
		label("再巩固一次" if again else "★   答对了   ★",w/2-440,h/2-211,880,72,38,SEA)
		label(q.quiz.q+"    →    "+q.quiz.opts[int(q.quiz.a)],w/2-450,h/2-130,900,90,26)
		label(q.text,w/2-450,h/2-31,900,166,25,SEA)
		button("回学习册",w/2-375,h/2+192,330,86,leave_task,INK,PAPER)
		button("重新练习" if again else "下一题",w/2+45,h/2+192,330,86,begin.bind(game.spec) if again else practice.bind(q.topicId,q.id),GOLD)
		return
	label("★    挑战成功    ★" if won else "再试一次吧",w/2-460,h/2-180,920,87,50,SEA)
	label(game.spec.get("story","灵兽伙伴和你一起完成了挑战。") if won else game.hint,w/2-445,h/2-80,890,130,26)
	var text="已完成练习" if won else "休息一下，再出发"
	if game.base_count>0:
		label("首答正确 %d / %d    ·    涉及 %d 个知识点"%[game.first_pass,mini(game.index+int(not won),game.rounds.size()),unique_topics()],w/2-446,h/2-256,892,58,23,SEA)
	if not award.is_empty():
		text="橡果 +%d    经验 +%d    星尘 +%d"%[award.nuts,award.xp,award.dust]
		if award.has("pet"): text+="    结识 "+award.pet
	label("写档失败，请检查可用空间" if save_error else text,w/2-467,h/2+67,934,89,25,SEA)
	if won and game.spec.has("flag") and book.progress<22:
		button("自由探索",w/2-379,h/2+200,296,86,explore,INK,PAPER)
		button("前往下一站",w/2-55,h/2+200,429,86,start_route,GOLD,INK,27)
	else:
		button("继续探险" if won else "重新挑战",w/2-196,h/2+200,392,86,explore if won else begin.bind(game.spec),GOLD,INK,27)

func unique_topics():
	var seen={}
	for q in game.questions.slice(0,game.index+1): seen[q.topicId]=true
	return seen.size()

func _unhandled_input(e):
	if screen=="house" and furnishing!="" and e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
		var point=Plane(Vector3.UP,0).intersects_ray(cam.project_ray_origin(e.position),cam.project_ray_normal(e.position))
		if point!=null: place_item(point)
	if screen=="explore" and e is InputEventMouseButton and e.pressed and (input_arbiter==null or not input_arbiter.modal_active):
		if e.button_index==MOUSE_BUTTON_WHEEL_UP:
			camera_zoom=clampf(camera_zoom-.07,.74,1.28)
		elif e.button_index==MOUSE_BUTTON_WHEEL_DOWN:
			camera_zoom=clampf(camera_zoom+.07,.74,1.28)
	if input_arbiter!=null:
		_sync_input_arbiter_zones()
		var cmd:Dictionary=input_arbiter.process_event(e)
		match str(cmd.get("action","none")):
			"escape":
				if workbench_layer and workbench_layer.visible:
					workbench_layer.dismiss_keep_draft()
				elif blind_assessment_layer and blind_assessment_layer.visible:
					blind_assessment_layer.close_panel()
				elif ecology_observe_layer and ecology_observe_layer.visible:
					ecology_observe_layer._on_close()
				elif profession_workshop_layer and profession_workshop_layer.visible:
					profession_workshop_layer.close_workshop()
				elif campaign_layer and campaign_layer.visible:
					campaign_layer.close_campaign()
				elif living_world_layer and living_world_layer.visible:
					living_world_layer.close_panel()
				elif portfolio_studio_layer and portfolio_studio_layer.visible:
					portfolio_studio_layer.close_panel()
				elif world_adventure_layer and world_adventure_layer.visible:
					world_adventure_layer.close_panel()
				elif pwa_comfort_layer and pwa_comfort_layer.visible:
					pwa_comfort_layer.close_panel()
				elif homestead_well_layer and homestead_well_layer.visible:
					homestead_well_layer.close_panel()
				elif chronicle_guild_layer and chronicle_guild_layer.visible:
					chronicle_guild_layer.close_panel()
				elif all_age_academy_layer and all_age_academy_layer.visible:
					all_age_academy_layer.close_panel()
				elif boss_board_layer and boss_board_layer.visible:
					boss_board_layer._on_exit_pressed()
				elif handbook_2 and handbook_2.visible:
					handbook_2.close_handbook()
				return
			"blocked":
				return
			"key":
				if screen=="explore":
					match str(cmd.get("key","")):
						"jump":
							if sanctuary_ctrl!=null and is_instance_valid(sanctuary_ctrl):
								sanctuary_ctrl.move_indoor_hero(0.016,Vector2.ZERO,true)
							else: jump()
						"guide": guide()
						"interact":
							if sanctuary_ctrl!=null and is_instance_valid(sanctuary_ctrl):
								sanctuary_ctrl.trigger_nearby_interactable()
								if sanctuary_panel_layer: sanctuary_panel_layer._refresh()
							elif encounters.active: encounters.act()
							elif chat_button!=null and chat_button.visible: talk()
							elif not active_world_prompt.is_empty(): _trigger_world_landmark_prompt()
							elif land and land.interaction_juice_3d: land.interaction_juice_3d.pet_companion(self)
						"companion":
							if land and land.interaction_juice_3d:
								land.interaction_juice_3d.pet_companion(self)
						"handbook": open_handbook_v2(0)
				return
			"orbit":
				if screen=="explore":
					var dyaw:float=float(cmd.get("delta_yaw",0.0))
					yaw+=dyaw
					orbit_velocity=clampf(dyaw*16.,-2.4,2.4)
				return
			"ground_tap":
				# 自由探索空闲时：轻点 3D 灵兽伙伴即可抚摸互动并寻宝指路；轻点地面出现金色涟漪并自动避障寻路
				if screen=="explore" and path.is_empty() and not visiting and not encounters.active and not (handbook_2 and handbook_2.visible):
					var tap_pos:Vector2=cmd.get("position",Vector2.ZERO)
					if pet!=null and pet.visible and not cam.is_position_behind(pet.global_position):
						var pet_2d:Vector2=cam.unproject_position(pet.global_position+Vector3.UP*.15)
						if tap_pos.distance_to(pet_2d)<56. and land and land.interaction_juice_3d:
							land.interaction_juice_3d.pet_companion(self)
							return
					if use_hud_v2 or (not chat_button.visible and not enter_house.visible):
						var hit=Plane(Vector3.UP,land.floor_height(pos)).intersects_ray(cam.project_ray_origin(tap_pos),cam.project_ray_normal(tap_pos))
						if hit!=null:
							var flat=Vector3(hit.x,0,hit.z)
							if land.inside(flat)!="":
								var route_pts=land.route(pos,flat)
								if not route_pts.is_empty():
									path=route_pts
									if land.interaction_juice_3d:
										land.interaction_juice_3d.show_waypoint_ripple(flat)
				return
	if screen!="explore": return

func walk(dt):
	var was_airborne=altitude>0.
	var direction=Vector2(float(Input.is_key_pressed(KEY_D))-float(Input.is_key_pressed(KEY_A)),float(Input.is_key_pressed(KEY_S))-float(Input.is_key_pressed(KEY_W)))
	direction=(direction+pad.vector).limit_length()
	var v=Vector3(direction.x,0,direction.y).rotated(Vector3.UP,yaw)
	var before=pos
	var manual=v.length()>.09
	if manual:
		path.clear()
		visiting=false
		if land and land.interaction_juice_3d:
			land.interaction_juice_3d.hide_waypoint_ripple()
	var target_speed=0.
	if manual: target_speed=v.length()*4.42*(1.+book.state.talents[0]*.06)
	elif path.size():
		var offset=path[0]-pos
		v=offset.normalized()
		yaw=lerp_angle(yaw,atan2(-offset.x,-offset.z),1.-exp(-dt*3.8))
		target_speed=6.35 if offset.length()>3. else 4.9
	var sharp=false
	if target_speed>0:
		var facing=atan2(v.x,v.z)
		var delta=absf(angle_difference(heading,facing))
		sharp=delta>1.13
		var turn_rate=3.3 if altitude>0 else 6.4
		# 急转时先刹车，避免沿着瞬间改变的朝向横滑。
		if sharp and speed>1.2 and altitude==0:
			turn_rate=1.5
		heading=rotate_toward(heading,facing,turn_rate*dt)
		hero.rotation.y=heading
		target_speed*=1.-smoothstep(.25,1.12,delta)
	speed=move_toward(speed,target_speed,dt*(24. if speed>target_speed else 14.))
	if altitude>0:
		# 离地后保留水平惯性，摇杆只提供有限的空中修正；撞上高大实体沿切面滑落，低矮物体可直接跳越。
		flight_velocity=flight_velocity.move_toward(v.normalized()*target_speed,dt*3.1)
		var dest=pos+flight_velocity*dt
		var mv:Dictionary=land.resolve_move(pos,dest,altitude)
		pos=mv.pos
		if bool(mv.hit):
			var n:Vector3=mv.normal
			if n.length_squared()>0.001:
				var vn:float=flight_velocity.dot(n)
				if vn<0.: flight_velocity-=n*vn
			else: flight_velocity=Vector3.ZERO
	elif path.size():
		if not sharp:
			var step_dest=pos.move_toward(path[0],dt*speed)
			var mv_p:Dictionary=land.resolve_move(pos,step_dest,altitude,land.HERO_RADIUS,true)
			pos=mv_p.pos
		if path.size()==1 and pos.distance_to(path[0])<(.12 if visiting else 2.65):
			path.clear()
			speed=0.
			if visiting:
				visiting=false
				yaw=0.
				heading=PI
				hero.rotation.y=heading
			else: encounters.start()
		elif path.size()>1 and pos.distance_to(path[0])<0.85: path.pop_front()
		elif pos.is_equal_approx(path[0]): path.pop_front()
	elif speed>0:
		var dest=pos+Vector3.BACK.rotated(Vector3.UP,heading)*dt*speed
		var mv:Dictionary=land.resolve_move(pos,dest,altitude,land.HERO_RADIUS,true)
		pos=mv.pos
		if bool(mv.hit) and pos.distance_to(before)<dt*speed*0.12:
			speed=move_toward(speed,1.6 if manual else 0.,dt*12.)
	distance=pos.distance_to(before)
	compression=0.
	if launch>0:
		launch=maxf(0.,launch-dt)
		compression=sin(PI*launch/.112)
		if launch==0:
			jump_speed=4.7*sqrt(1.+book.state.talents[0]*.05)
			flight_velocity=(pos-before)/maxf(dt,.001)
	if jump_speed>0 or altitude>0:
		altitude=maxf(0.,altitude+jump_speed*dt-7.5*dt*dt)
		jump_speed-=dt*15.
		if land and land.interaction_juice_3d and altitude>0.:
			var bounce_v:float=land.interaction_juice_3d.check_mushroom_bounce(pos,altitude,jump_speed)
			if bounce_v>0.:
				jump_speed=bounce_v
		if altitude==0:
			var land_mv:Dictionary=land.resolve_move(pos,pos,0.0)
			pos=land_mv.pos
			speed=flight_velocity.length()
			landing=.21
			jump_speed=0.
	if landing>0:
		landing=maxf(0.,landing-dt)
		compression=sin(PI*landing/.21)
	if screen!="explore": return
	var actor_pos=pos+Vector3.UP*(altitude+land.floor_height(pos))
	for k in land.pickups:
		var nut=land.pickups[k]
		if nut.position.distance_to(actor_pos)<1.4+.4*book.state.talents[3]:
			var side=hero.to_local(nut.global_position).x
			motion.collect(side)
			if land.interaction_juice_3d:
				land.interaction_juice_3d.emit_sparkles(nut.position,Color("ffd966"),9)
			SfxScript.play("acorn_pickup")
			if pet!=null and pet.has_method("trigger_cheer"):
				pet.trigger_cheer(.65)
			rewards.append({"node":nut,"origin":nut.position,"age":0.,"side":motion.collect_side})
			land.pickups.erase(k)
			book.state.collected[k]=true
			encounters.discover(0)
			book.state.nuts+=1
			book.award_pickup_xp(book.ch.id+"_"+land.inside(pos))
			persist()
			break
	encounters.tick(dt,manual,was_airborne and altitude==0.)
	if land and land.interaction_juice_3d:
		land.interaction_juice_3d.tick(self,dt,was_airborne and altitude==0.,bool(book.accessibility().get("reduced_motion",false)))
	if screen!="explore": return
	land.gate.visible=book.progress<22 or visiting
	if land.gate.visible:
		land.guide(pos,land.sites[book.progress] if path.is_empty() else path[0],dt)
	else:
		for marker in land.trail: marker.visible=false
	refresh_hud()

func _process(dt):
	if screen=="house": return
	elapsed+=dt
	if screen=="soar":
		soar(minf(dt,.06))
		return
	if expedition:
		expedition.advance(minf(dt,.06))
		return
	if grove:
		grove.advance(minf(dt,.06))
		return
	if rail:
		rail.advance(minf(dt,.06))
		return
	if field:
		portrait.animate(minf(dt,.06))
		if field.wildlife: field.wildlife.animate(minf(dt,.06))
		return
	if screen=="play":
		if game.tick(dt):
			save_answer()
			if game.status=="play": draw_game()
			else: finish()
		if screen=="play" and game.base_count==0:
			counter.text=("%d 秒"%ceili(game.seconds)) if game.seconds>0 else ("预览 %d 秒"%ceili(game.delay) if game.delay>0 and game.first<0 else "")
	var step=minf(dt,.06)
	pet.animate(step,minf(1.,speed/4.))
	if portrait:
		portrait.animate(step)
		portrait.rotation.y=.22*sin(elapsed*1.35)
	if sanctuary_ctrl!=null and is_instance_valid(sanctuary_ctrl) and game_root!=null and game_root.current_state==GameRootScript.UiState.SANCTUARY_ACTIVE:
		var kdir:=Vector2(float(Input.is_key_pressed(KEY_D))-float(Input.is_key_pressed(KEY_A)),float(Input.is_key_pressed(KEY_S))-float(Input.is_key_pressed(KEY_W)))
		var pdir:Vector2=hud_layer.pad_control.vector if (hud_layer and hud_layer.pad_control) else Vector2.ZERO
		sanctuary_ctrl.move_indoor_hero(minf(dt,.06),(kdir+pdir).limit_length(1.0),false)
		return
	if game_root!=null and game_root.world_time_frozen:
		return
	if screen=="explore" and land.dawn:
		day_cycle.advance(step,pos)
		time_button.text=day_cycle.caption()
	if screen=="explore":
		land.animate_locals(pos,step)
		if land.world_landmarks_3d!=null:
			land.world_landmarks_3d.tick(pos,speed,step,book)
			active_world_prompt=land.world_landmarks_3d.find_nearby_interactable(pos,4.0)
			if world_interact_btn!=null:
				var can_show:bool=(not active_world_prompt.is_empty()) and (input_arbiter==null or not input_arbiter.modal_active)
				world_interact_btn.visible=can_show
				if can_show:
					world_interact_btn.text="★ "+str(active_world_prompt.get("label",""))
		if land.weather_atmosphere_3d!=null:
			land.weather_atmosphere_3d.tick(pos,step,bool(book.accessibility().get("reduced_motion",false)))
		if land.ambient_wildlife_3d!=null:
			land.ambient_wildlife_3d.tick(pos,speed,step,bool(book.accessibility().get("reduced_motion",false)))
	elif world_interact_btn!=null:
		world_interact_btn.visible=false
	distance=0.
	if screen=="explore":
		walk(step)
		if screen!="explore": return
	else: speed=0
	var ground=land.floor_height(pos)
	land.terrain.ripples(pos,ground<-.11 and altitude<.06 and (distance>.001 or landing>.18),step)
	var base=pos+Vector3.UP*ground
	land.ground_shadow.quaternion=Quaternion(Vector3.UP,land.terrain.slope(pos))
	land.ground_shadow.position=pos+Vector3.UP*(maxf(ground,-.089)+.032)
	land.ground_shadow.scale=Vector3(.67,1,.44)*(1.+altitude*.22)
	hero.position=pos+Vector3.UP*(ground+altitude+.003)
	if screen in ["select","outfit"]:
		cam.fov=32
		cam.position=base+Vector3(-.895,1.85,6.68)
		cam.look_at(base+Vector3(-.895,1.53,0))
		hero.rotation.y=-.22+sin(elapsed*.58)*.09
		pet.position=base+Vector3(1.033,(1.27 if selected=="bunny" else 1.53)+.09*sin(elapsed*3),.16)
		pet.rotation.y=-.38
	else:
		if absf(orbit_velocity)>.001 and screen=="explore":
			if not bool(book.accessibility().get("reduced_motion",false)):
				yaw+=orbit_velocity*step*.32
			orbit_velocity=move_toward(orbit_velocity,0.,step*9.5)
		camera_lift=lerpf(camera_lift,ground+altitude*.43,1.-exp(-step*8.))
		var offset=Vector3(0,2.83,7.9).rotated(Vector3.UP,yaw)*camera_zoom
		var focus=pos+Vector3.UP*(1.41+camera_lift)
		var safe=land.camera_distance(focus,offset)
		camera_ratio=minf(safe,lerpf(camera_ratio,safe,1.-exp(-step*5.)))
		cam.position=focus+offset*camera_ratio
		cam.look_at(focus)
		var lateral=sin(heading-yaw)
		if speed>1. and absf(lateral)>.55: companion_side=-signf(lateral)
		var follow=base+Vector3(1.52*companion_side,1.49+.12*sin(elapsed*3),.64).rotated(Vector3.UP,yaw)
		pet.position=pet.position.lerp(follow,1.-exp(-step*6.))
		# 从角色背后换边，避免从脸上穿过。
		var local=(pet.position-pos).rotated(Vector3.UP,-yaw)
		local.z=minf(local.z,-1.17+1.95*smoothstep(.65,1.47,absf(local.x)))
		pet.position=pos+local.rotated(Vector3.UP,yaw)
		pet.rotation.y=lerp_angle(pet.rotation.y,hero.rotation.y,minf(1,dt*4))

	motion.pose(step,distance,altitude,jump_speed,compression,screen in ["select","outfit"],land.floor_height)

	animate_rewards(step)
	land.set_focus(hero.position+Vector3.UP*1.47)
	# 目标落在镜头与主角之间时，收起近景徽章。
	var relative=land.gate.position-pos
	land.token.visible=relative.dot(Vector3.FORWARD.rotated(Vector3.UP,yaw))>-.5
	land.token.rotation.y=yaw

func animate_rewards(dt):
	for j in range(rewards.size()-1,-1,-1):
		var reward=rewards[j]
		reward.age+=dt
		var nut=reward.node
		var t=minf(1.,reward.age/.52)
		var hand=motion.limbs[reward.side].hand.to_global(Vector3(0,-.074,.055))
		var bag=motion.chest.to_global(Vector3(0,.35,-.51))
		var arrival=smoothstep(.0,.54,t)
		var side=1 if reward.side==1 else -1
		var around=hero.to_global(Vector3(.99*side,1.48,.03))
		var back=hero.to_global(Vector3(.79*side,1.25,-.75))
		nut.global_position=reward.origin.lerp(hand,arrival).bezier_interpolate(around,back,bag,smoothstep(.54,1.,t))
		nut.position.y+=.21*sin(PI*arrival)
		nut.scale=Vector3(.5,.58,.5)*(1.-.56*arrival)*maxf(.001,1.-smoothstep(.73,1.,t))
		nut.rotation.y+=dt*8.
		if t>=1.:
			nut.queue_free()
			rewards.remove_at(j)

func _exit_tree():
	audio.stop()
	audio.stream=null

var room
var furnishing=""
var hint

func house():
	clear("house")
	room=Node3D.new()
	add_child(room)
	cam.fov=40
	cam.position=Vector3(0,6.5,9.5)
	cam.look_at(Vector3.ZERO)
	land.prop(room,"box",Vector3(0,-.38,0),Vector3(9.2,.56,6.4),Color("815039"))
	for i in 12:
		land.prop(room,"box",Vector3(0,-.1,i*.52-2.86),Vector3(9,.2,.51),Color("e3a367") if i%2 else Color("efba79"))
	for x in [-4.3,4.3]:
		land.prop(room,"box",Vector3(x,1,-.9),Vector3(.26,2,4.4),Color("b97044"))
		for z in [-2.9,1.2]:
			land.prop(room,"log",Vector3(x,1.23,z),Vector3(.5,2.46,.5),Color("875136"))
	for x in [-2.94,2.94]:
		land.prop(room,"box",Vector3(x,1.5,-3),Vector3(2.9,3,.26),Color("ffc887"))
	for y in [.35,1.65,2.96]:
		land.prop(room,"box",Vector3(0,y,-3),Vector3(3.1,.16,.28),Color("864529"))
	land.prop(room,"box",Vector3(0,1.5,-3),Vector3(.14,3,.24),Color("864529"))
	land.prop(room,"island",Vector3.ZERO,Vector3(5,.02,3.7),GOLD)
	land.prop(room,"island",Vector3(0,.01,0),Vector3(4.8,.02,3.5),Color("439b89"))
	for key in book.state.furniture:
		var coord=book.state.furniture[key]
		var item=load("res://data/item_"+key+".scn").instantiate()
		room.add_child(item)
		item.position=Vector3(coord[0],.02,coord[1])
		item.rotation.y=-coord[0]*.14
	button("返回",w-160,30,130,75,explore,INK,MINT)
	rect(32,30,220,75,INK)
	label("橡果   %d"%book.state.nuts,32,30,220,75,25,GOLD)
	rect(w/2-330,30,660,75,INK)
	hint=label("我的树屋   /   选家具，再点地板摆放" if furnishing=="" else "点地板摆放，再点一次家具取消",w/2-330,30,660,75,24,PAPER)
	var catalog=book.data.catalogs.FURNITURE_CATALOG
	var i=0
	for key in catalog:
		var owned=book.state.furniture.has(key)
		var active=key==furnishing
		var price="移动" if owned else "%d 橡果"%catalog[key].cost
		button(catalog[key].name+"\n"+("摆放中" if active else price),w/2-586+i*198,h-155,182,116,select_item.bind(key),GOLD if active else (MINT if owned else PAPER),INK,21)
		i+=1

func select_item(key):
	if furnishing==key:
		furnishing=""
		house()
		return
	furnishing=""
	if not key in book.state.furniture and book.state.nuts<book.data.catalogs.FURNITURE_CATALOG[key].cost:
		house()
		hint.text="橡果不够，去探索或完成挑战吧"
		return
	furnishing=key
	house()

func place_item(point:Vector3):
	if furnishing=="": return
	if absf(point.x)>3.8 or absf(point.z)>2.36:
		hint.text="请点树屋里的地板"
		return
	for key in book.state.furniture:
		if key==furnishing: continue
		var pair=book.state.furniture[key]
		if point.distance_to(Vector3(pair[0],0,pair[1]))<1.15:
			hint.text="这里已经有家具了，换个位置吧"
			return
	if not furnishing in book.state.furniture:
		var price=book.data.catalogs.FURNITURE_CATALOG[furnishing].cost
		if book.state.nuts<price: return
		book.state.nuts-=price
	book.state.furniture[furnishing]=[point.x,point.z]
	furnishing=""
	persist()
	house()

var preview="none"
var page=0

func outfit(id=book.state.hat):
	clear("outfit")
	preview=id
	models(preview)
	var x=w*.06
	var y=h/2-300
	rect(x,y,505,600,INK)
	label("试衣间   ·   橡果 %d"%book.state.nuts,x+18,y+18,469,65,30,GOLD)
	var catalog=book.data.catalogs.HAT_CATALOG
	var i=0
	for key in catalog:
		var price="已拥有" if key in book.state.hats else "%d 橡果"%catalog[key].cost
		if key==book.state.hat: price="穿戴中"
		button(catalog[key].name+"    ·    "+price,x+25,y+94+91*i,455,75,outfit.bind(key),MINT if key==id else PAPER)
		i+=1
	button("返回",x+25,y+489,152,80,leave_outfit,SEA,PAPER)
	var owned=id in book.state.hats
	var enough=owned or book.state.nuts>=catalog[id].cost
	var text="穿戴" if owned else "购买并穿戴" if enough else "橡果不足"
	button(text,x+195,y+489,285,80,wear,GOLD if enough else Color("c3cfc8")).disabled=not enough

func wear():
	if book.wear(preview):
		persist()
		leave_outfit()

func leave_outfit():
	models()
	explore()

func save_answer():
	if game.changed:
		game.changed=false
		persist()

func leave_task():
	audio.stop()
	if game.spec.has("replay"): journal()
	elif game.spec.has("practice"): study(page)
	else: explore()

func study(p=0):
	page=p
	var topics=book.ch.topics.keys()
	var pages=ceili(topics.size()/6.0)
	var pending=book.ch.questions.filter(func(q):return q.id in book.state.mistakes)
	modal("study",book.ch.name+"   /   学习册",explore)
	label("点选知识点练习   ·   星级根据首次作答统计，长期未练绝不扣减已获星级",w/2-480,h/2-244,960,54,22,SEA)
	for j in range(p*6,mini(p*6+6,topics.size())):
		var key=topics[j]
		var e=book.state.mastery.get(key,{"correct":0,"attempts":0})
		var score="★".repeat(book.stars(key))
		var text=book.ch.topics[key].label+"\n"+("未练习" if e.attempts==0 else "%s   答对 %d / %d"%[score,e.correct,e.attempts])
		button(text,w/2-468+j%2*476,h/2-173+floori(j%6/2.0)*113,454,99,practice.bind(key),MINT if score!="" else SEA,INK if score!="" else PAPER,22)
	button("上一页",w/2-470,h/2+198,155,78,study.bind(p-1),INK,PAPER).disabled=p==0
	label("%d / %d"%[p+1,pages],w/2-315,h/2+198,130,78)
	button("下一页",w/2-185,h/2+198,155,78,study.bind(p+1),INK,PAPER).disabled=p+1>=pages
	button("错题重练   ·   %d"%pending.size(),w/2+42,h/2+198,415,78,review.bind(pending),GOLD if pending.size() else Color("dce7e0")).disabled=pending.is_empty()

func review(pending):
	if pending.size(): practice("", "", pending.pick_random())

func practice(topic,previous="",target=null):
	if target==null:
		var pool=book.ch.questions.filter(func(q):return q.topicId==topic)
		if pool.size()>1: pool=pool.filter(func(q):return q.id!=previous)
		target=pool.pick_random()
	begin({"practice":target.id,"flag":"practice","name":book.ch.topics[target.topicId].label,"subject":target.subject,"motif":"quiz"})
