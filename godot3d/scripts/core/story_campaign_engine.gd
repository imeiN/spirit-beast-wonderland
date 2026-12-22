extends RefCounted
class_name StoryCampaignEngine
# 第二部 Vol.1《潮汐初信》（WJ01–WJ06）连续剧情任务链引擎。
# 规则：由 DagEvaluator 驱动前置开放与完成校验，支持 G06 / C22 双入口分支与 memory_choices 记忆回响。

const STORY_PATH := "res://data/part2_vol1_story.json"
const VOLUME_PATHS := {
	"VOL1": "res://data/part2_vol1_story.json",
	"VOL2": "res://data/part2_vol2_story.json",
	"VOL3": "res://data/part2_vol3_story.json",
	"VOL4": "res://data/part2_vol4_story.json"
}
const Dag = preload("res://scripts/core/dag_evaluator.gd")

var volume_id: String = "VOL1"
var data: Dictionary = {}
var chapters: Array = []

func _init(path: String = STORY_PATH):
	load_story(path)

func load_volume(vol_id: String) -> bool:
	if not VOLUME_PATHS.has(vol_id):
		return false
	volume_id = vol_id
	return load_story(str(VOLUME_PATHS[vol_id]))

func load_story(path: String) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not parsed is Dictionary or not parsed.has("chapters"):
		return false
	data = parsed
	volume_id = str(parsed.get("volume_id", volume_id))
	chapters = parsed.chapters
	return true

func has_completed_g06(book) -> bool:
	if book == null:
		return false
	return bool(book.state.flags.get("G06_done", false)) or str(book.profile().adventure.quest_states.get("G06", "")) == "completed"

func get_chapter_status(book, chapter_def: Dictionary) -> String:
	if book == null:
		return "locked"
	var cid := str(chapter_def.id)
	var quests: Dictionary = book.profile().adventure.quest_states
	if str(quests.get(cid, "")) == "completed":
		return "completed"
	var ctx: Dictionary = book.dag_context()
	if not Dag.eval(chapter_def.get("prereq", {}), ctx):
		return "locked"
	if Dag.eval(chapter_def.get("completion_rule", {}), ctx):
		return "ready_to_claim"
	return "active"

func get_dialogue_lines(book, chapter_def: Dictionary) -> Array:
	var use_g06 := has_completed_g06(book)
	var base: Array = chapter_def.get("lines_after_g06", []) if use_g06 else chapter_def.get("lines_early_c22", [])
	var out: Array = base.duplicate()
	var echo_map: Dictionary = chapter_def.get("memory_echo", {})
	if not echo_map.is_empty() and book != null:
		var choices: Dictionary = book.profile().adventure.get("memory_choices", {})
		for m_key in echo_map:
			var picked := str(choices.get(m_key, ""))
			if picked != "" and echo_map[m_key].has(picked):
				out.append(str(echo_map[m_key][picked]))
	return out

func claim_chapter(book, chapter_id: String) -> Dictionary:
	if book == null:
		return {"ok": false, "reason": "no_book"}
	for ch in chapters:
		if str(ch.id) != chapter_id:
			continue
		var st := get_chapter_status(book, ch)
		if st == "completed":
			return {"ok": true, "already_completed": true, "chapter_id": chapter_id}
		if st != "ready_to_claim":
			return {"ok": false, "reason": "condition_not_met", "status": st}
		book.set_quest_state(chapter_id, "completed")
		var badge := str(ch.get("reward_badge", ""))
		if badge != "":
			book.grant_badge(badge)
		var sr := int(ch.get("reward_star_rank", 0))
		if sr > 0:
			book.add_star_rank(sr)
		book.save()
		return {"ok": true, "chapter_id": chapter_id, "badge": badge, "star_rank": int(book.profile().adventure.star_rank)}
	return {"ok": false, "reason": "unknown_chapter"}

func sync_auto_claims(book) -> Array:
	# 按顺序检查已达标章节（供追踪板与剧情完成时自动推进）
	var claimed := []
	for ch in chapters:
		if get_chapter_status(book, ch) == "ready_to_claim":
			var res := claim_chapter(book, str(ch.id))
			if bool(res.get("ok", false)):
				claimed.append(str(ch.id))
	return claimed
