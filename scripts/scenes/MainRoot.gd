extends Node
## Main Scene Router for《灵兽奇境：万象岛大冒险》
## Smoothly switches between:
##   1) CharacterSelectScene (3 Cute Animal Protagonists)
##   2) OverworldScene (2D Adventure Island + NPCs + Hands-On World Mechanisms)
##   3) SpiritBattleScene (Turn-Based Elemental Magic Boss Battle & Spirit Capture)
##   4) TreehouseHomeScene (Cozy Furniture Placement & Hero Hat Wardrobe)

var _active_view: Node = null

func _ready() -> void:
	if GameState.hero_created:
		_show_overworld()
	else:
		_show_character_select()

func _clear_active() -> void:
	if is_instance_valid(_active_view):
		_active_view.queue_free()
		_active_view = null

func _show_character_select() -> void:
	_clear_active()
	var layer := CanvasLayer.new()
	var sel := CharacterSelectScene.new()
	layer.add_child(sel)
	add_child(layer)
	_active_view = layer
	sel.adventure_started.connect(_show_overworld)

func _show_overworld(victory_banner: String = "") -> void:
	_clear_active()
	var world := OverworldScene.new()
	add_child(world)
	_active_view = world
	world.enter_treehouse_requested.connect(_show_treehouse)
	world.start_boss_battle_requested.connect(_show_boss_battle)
	world.switch_hero_requested.connect(_show_character_select)
	world.open_compendium_requested.connect(func():
		var comp := CompendiumModal.new()
		world._hud_layer.add_child(comp)
	)
	if not victory_banner.is_empty():
		world.call_deferred("show_toast", victory_banner)

func _show_boss_battle() -> void:
	_clear_active()
	var layer := CanvasLayer.new()
	var battle := SpiritBattleScene.new()
	layer.add_child(battle)
	add_child(layer)
	_active_view = layer
	battle.battle_finished.connect(func(won: bool):
		if won:
			_show_overworld("🎉 恭喜收服神兽【日曜小金乌】！快看它已经跟在你身后一起奔跑啦！")
		else:
			_show_overworld()
	)

func _show_treehouse() -> void:
	_clear_active()
	var layer := CanvasLayer.new()
	var home := TreehouseHomeScene.new()
	layer.add_child(home)
	add_child(layer)
	_active_view = layer
	home.back_to_island_requested.connect(func(): _show_overworld())
