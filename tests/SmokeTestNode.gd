extends Node
## Automated Headless Verification Node for Watercolor Picture-Book Edition

func _ready() -> void:
	print("=== [SMOKE TEST] Booting Picture-Book Edition Suite ===")
	var save_file := "user://spirit_beast_save_v1.json"
	var backup_json := ""
	if FileAccess.file_exists(save_file):
		var bf := FileAccess.open(save_file, FileAccess.READ)
		if bf:
			backup_json = bf.get_as_text()

	AudioSynth.voice_enabled = false
	AudioSynth.sound_enabled = false

	# 1. Verify all 31 watercolor textures (15 base + 16 multi-frame action poses) load cleanly
	var required_art := [
		"bg_island", "bg_treehouse", "bg_battle",
		"spr_hero_fox", "spr_hero_fox_walk1", "spr_hero_fox_walk2", "spr_hero_fox_talk", "spr_hero_fox_happy",
		"spr_hero_panda", "spr_hero_panda_walk1", "spr_hero_panda_walk2", "spr_hero_panda_talk", "spr_hero_panda_happy",
		"spr_hero_bunny", "spr_hero_bunny_walk1", "spr_hero_bunny_walk2", "spr_hero_bunny_talk", "spr_hero_bunny_happy",
		"spr_npc_owl", "spr_npc_owl_talk",
		"spr_npc_beaver", "spr_npc_beaver_talk",
		"spr_npc_lark", "spr_npc_lark_talk",
		"spr_boss_cloud", "spr_boss_cloud_happy",
		"spr_spirit_sunbird", "spr_spirit_firefly",
		"spr_prop_treehouse", "spr_prop_altar", "spr_prop_bridge"
	]
	for k in required_art:
		var tex := ArtDraw.get_tex(k)
		assert(tex != null, "Missing watercolor texture: " + k)
	print("[PASS] All 31 Watercolor Base & Action Frame Textures Loaded")

	# 2. Test Hero Creation & CharacterSelectScene
	GameState.create_new_hero("panda", "团团")
	var sel := CharacterSelectScene.new()
	add_child(sel)
	sel._refresh_selection()
	sel.queue_free()
	print("[PASS] CharacterSelectScene")

	# 3. Test OverworldScene & painted river stream collision
	var world := OverworldScene.new()
	add_child(world)
	world._player_pos = Vector2(960, 540)
	world._process(0.016)
	var blocked_pos := world._resolve_world_Bounds(Vector2(1118, 540))
	assert(blocked_pos.x <= 1045.0, "Unrepaired stream must block crossing")

	for pid in ["altar_oracle", "bridge_balance", "sonic_minecart"]:
		var pm := WorldPuzzleModal.new()
		pm.setup_puzzle(pid)
		add_child(pm)
		pm._process(0.016)
		pm.queue_free()
	print("[PASS] All 3 Single-Focus Auto-Snap Puzzles")

	GameState.set_world_flag("bridge_repaired", true)
	GameState.set_world_flag("cart_cleared", true)
	var crossed_pos := world._resolve_world_Bounds(Vector2(1118, 540))
	assert(absf(crossed_pos.x - 1118.0) < 1.0, "Repaired bridge must allow crossing")

	# Verify point-and-click auto-bridge routing from West Bank (370, 850) to East Bank Lark (1485, 815)
	world._player_pos = Vector2(370, 850)
	world._plan_walk_to(Vector2(1485, 815), "lark_minecart")
	assert(world._walk_queue.size() == 3, "Cross-river click must route via west & east bridgeheads")
	assert(world._pending_interact_id == "lark_minecart", "Clicking NPC must queue auto-interaction")

	# Verify point-and-click puzzle selection & direct placement
	var pm_click := WorldPuzzleModal.new()
	pm_click.setup_puzzle("altar_oracle")
	add_child(pm_click)
	pm_click._begin_drag(Vector2(530, 325)) # Click "日" stone
	pm_click._end_drag(Vector2(530, 325))   # Release without dragging -> selects stone
	assert(pm_click._selected_totem_idx == 2, "Short click must select oracle stone")
	pm_click._begin_drag(Vector2(220, 176)) # Click "日" bowl -> places stone!
	assert(String(pm_click._braziers[0]["filled"]) == "日", "Second click on bowl must snap stone in")
	pm_click.queue_free()

	world.queue_free()
	print("[PASS] OverworldScene Point-and-Click Auto-Routing & Puzzle Click-Snap")

	# 4. Test SpiritBattleScene, TreehouseHomeScene & CompendiumModal
	var battle := SpiritBattleScene.new()
	add_child(battle)
	for sk in ["fire_couplet", "water_huiyi", "thunder_math"]:
		battle._open_spell_charge(sk)
		battle._process(0.016)
	battle.queue_free()

	# 4b. Mastery model: accuracy × confidence × recency, and it drives damage.
	GameState.create_new_hero("fox", "掌握度测试")
	assert(is_equal_approx(GameState.get_mastery("couplet"), 0.0), "Fresh hero must have zero mastery")
	assert(is_equal_approx(GameState.mastery_damage_mult("couplet"), 0.75), "Unlearned topic damage floor")
	GameState.record_mastery("couplet", false)
	GameState.record_mastery("couplet", true)
	GameState.record_mastery("couplet", true)
	GameState.record_mastery("couplet", true)
	assert(is_equal_approx(GameState.get_mastery("couplet"), 0.75), "3/4 correct = 0.75 mastery")
	assert(GameState.get_mastery_stars("couplet") == 2, "0.75 mastery = 2 stars")
	assert(GameState.mastery_damage_mult("couplet") > 1.1, "Mastery must raise battle damage")
	# Different skills must now produce different base damage, not a flat 45.
	assert(int(SpiritBattleScene.SKILL_DEFS["water_huiyi"]["base_dmg"]) > int(SpiritBattleScene.SKILL_DEFS["fire_couplet"]["base_dmg"]), "Heavier skill must out-damage light skill")
	assert(int(SpiritBattleScene.SKILL_DEFS["thunder_math"]["heal"]) > 0, "Math skill must restore HP")
	assert(bool(SpiritBattleScene.SKILL_DEFS["fire_couplet"]["break_shield"]), "Couplet skill must break shield")

	# No-shield: three skills deal distinct damage. Shield: couplet doubles,
	# others are cut — proving card choice now matters. Reset mastery first so
	# all three topics share the same 0.75 baseline (isolates base-damage design).
	GameState.mastery = {}
	var dmg_heavy := int(battle.compute_spell_damage("water_huiyi", false)["dmg"])
	var dmg_light := int(battle.compute_spell_damage("thunder_math", false)["dmg"])
	var dmg_couplet := int(battle.compute_spell_damage("fire_couplet", false)["dmg"])
	assert(dmg_heavy > dmg_couplet and dmg_couplet > dmg_light, "Skills must have distinct damage output")
	var shield_couplet := int(battle.compute_spell_damage("fire_couplet", true)["dmg"])
	var shield_heavy := int(battle.compute_spell_damage("water_huiyi", true)["dmg"])
	assert(shield_couplet > dmg_couplet, "Couplet must double damage against shield")
	assert(shield_heavy < dmg_heavy, "Non-break skill must be weakened by shield")
	assert(bool(battle.compute_spell_damage("fire_couplet", true)["breaks_shield"]), "Shield must break on couplet skill")

	var home := TreehouseHomeScene.new()
	add_child(home)
	home._process(0.016)
	home.queue_free()

	var comp := CompendiumModal.new()
	add_child(comp)
	comp.queue_free()
	print("[PASS] SpiritBattle, Treehouse, Compendium & Mastery Model")

	# 5. Save round-trip + v1 legacy migration + corrupt save tolerance
	GameState.create_new_hero("fox", "测试狐")
	GameState.set_world_flag("altar_lit", true)
	GameState.record_mastery("measure_word", true)
	GameState.record_mastery("measure_word", true)
	GameState.save_game()
	var saved_text := ""
	var sf := FileAccess.open(save_file, FileAccess.READ)
	if sf:
		saved_text = sf.get_as_text()
	var saved := JSON.parse_string(saved_text) as Dictionary
	assert(saved != null, "Saved file must be a JSON object")
	assert(int(saved.get("save_version", 0)) == GameState.SAVE_VERSION, "Save must carry current schema version")
	assert(bool(saved.get("world_flags", {}).get("altar_lit", false)), "Quest flag must persist in save")
	assert(saved.get("mastery", {}).has("measure_word"), "Mastery telemetry must persist in save")

	# Legacy v1 save (no save_version) should still load its flags and defaults
	var legacy := {
		"hero_created": true, "hero_id": "bunny", "hero_custom_name": "旧档兔",
		"acorns": 7, "world_flags": {"altar_lit": true, "bridge_repaired": false},
		"player_last_pos": [500, 600]
	}
	var wf2 := FileAccess.open(save_file, FileAccess.WRITE)
	if wf2:
		wf2.store_string(JSON.stringify(legacy))
		wf2.close()
	GameState.load_game()
	assert(GameState.hero_custom_name == "旧档兔", "Legacy save hero name must load")
	assert(GameState.hero_level == 1, "Legacy save missing level must use default")
	assert(bool(GameState.world_flags.get("altar_lit", false)), "Legacy save flag must load")
	assert(bool(GameState.world_flags.get("bridge_repaired", false)) == false, "Legacy missing flag must default false")
	assert(GameState.mastery.is_empty(), "Legacy save must migrate to empty mastery")

	# Mastery round-trip: save -> reset in memory -> load restores it
	GameState.create_new_hero("bunny", "存档掌握度")
	GameState.record_mastery("math20", true)
	GameState.save_game()
	GameState.mastery = {}
	GameState.load_game()
	assert(GameState.get_mastery("math20") > 0.0, "Mastery must survive save/load round-trip")

	# Corrupt save must not crash (load_game returns defensively)
	var wf3 := FileAccess.open(save_file, FileAccess.WRITE)
	if wf3:
		wf3.store_string("this is not json {{{")
		wf3.close()
	GameState.load_game()
	print("[PASS] Save round-trip, v1 migration & corrupt-save tolerance")

	if not backup_json.is_empty():
		var wf := FileAccess.open(save_file, FileAccess.WRITE)
		if wf:
			wf.store_string(backup_json)
	elif FileAccess.file_exists(save_file):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(save_file))

	print("=== [ALL PICTURE-BOOK SMOKE TESTS PASSED 100%] ===")
	get_tree().quit(0)
