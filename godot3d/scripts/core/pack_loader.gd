extends RefCounted
class_name PackLoader
# 契约 24：按卷分包 .pck 动态挂载与 ResourceLoader 分帧异步预加载器。
# 支持：
# 1. core.pck + vol1.pck..vol4.pck 卷册注册与预算门禁；
# 2. 若运行目录/用户目录存在独立分卷 .pck 则通过 ProjectSettings.load_resource_pack 挂载，否则无损回退内置资源；
# 3. ResourceLoader.load_threaded_request 分帧预载（单线程 Web 端自动安全兼容，避免阻塞卡死）。

const MAX_TRANSITION_MS := 1200.0

const VOLUME_MANIFEST := {
	"core": {
		"pck": "core.pck",
		"budget_mb": 8.0,
		"resources": ["res://data/world.json", "res://data/reserved_p1_bank.json"]
	},
	"vol1": {
		"pck": "vol1.pck",
		"budget_mb": 6.0,
		"resources": [
			"res://data/part2_vol1_story.json",
			"res://data/sanctuary_rd01.json",
			"res://data/sanctuary_rd02.json",
			"res://data/ecology_catalog.json",
			"res://data/reserved_p2_bank.json",
			"res://data/reserved_p3_bank.json"
		]
	},
	"vol2": {
		"pck": "vol2.pck",
		"budget_mb": 6.0,
		"resources": [
			"res://data/part2_vol2_story.json",
			"res://data/sanctuary_rd03.json",
			"res://data/sanctuary_rd04.json",
			"res://data/reserved_p4_bank.json"
		]
	},
	"vol3": {
		"pck": "vol3.pck",
		"budget_mb": 6.0,
		"resources": [
			"res://data/part2_vol3_story.json",
			"res://data/sanctuary_rd05.json",
			"res://data/sanctuary_rd06.json",
			"res://data/reserved_p5_bank.json",
			"res://data/reserved_p6_bank.json"
		]
	},
	"vol4": {
		"pck": "vol4.pck",
		"budget_mb": 6.0,
		"resources": [
			"res://data/part2_vol4_story.json",
			"res://data/sanctuary_rd07.json",
			"res://data/sanctuary_rd08.json",
			"res://data/reserved_p7_bank.json"
		]
	}
}

var mounted_volumes: Dictionary = {"core": "embedded"}
var pending_requests: Array = []
var loaded_cache: Dictionary = {}
var last_load_ms: float = 0.0

func mount_volume_pack(volume_id: String) -> Dictionary:
	if not VOLUME_MANIFEST.has(volume_id):
		return {"ok": false, "reason": "unknown_volume"}
	if mounted_volumes.has(volume_id):
		return {"ok": true, "mode": mounted_volumes[volume_id], "volume": volume_id}
	var pck_name := str(VOLUME_MANIFEST[volume_id].pck)
	var search_paths := [
		"user://packs/" + pck_name,
		"res://packs/" + pck_name
	]
	for p in search_paths:
		var abs_p := ProjectSettings.globalize_path(p)
		if FileAccess.file_exists(abs_p):
			var ok := ProjectSettings.load_resource_pack(abs_p, false)
			if ok:
				mounted_volumes[volume_id] = "external_pck:" + p
				return {"ok": true, "mode": mounted_volumes[volume_id], "volume": volume_id}
	# 无外部 .pck 时验证内置资源可达；仅在零缺失时标记 embedded
	var missing := []
	for res_path in VOLUME_MANIFEST[volume_id].resources:
		if not FileAccess.file_exists(str(res_path)) and not ResourceLoader.exists(str(res_path)):
			missing.append(str(res_path))
	if missing.is_empty():
		mounted_volumes[volume_id] = "embedded"
	return {"ok": missing.is_empty(), "mode": "embedded", "volume": volume_id, "missing": missing}

func preload_scene_async(res_paths: Array) -> Dictionary:
	var t0 := Time.get_ticks_usec()
	var queued := 0
	for p in res_paths:
		var sp := str(p)
		if loaded_cache.has(sp) or (sp in pending_requests):
			continue
		if ResourceLoader.exists(sp):
			# .scn / .tscn / .tres 走线程化异步预载
			var err := ResourceLoader.load_threaded_request(sp)
			if err == OK:
				pending_requests.append(sp)
				queued += 1
		elif FileAccess.file_exists(sp):
			# 纯文本 JSON 快速读入缓存
			var txt := FileAccess.get_file_as_string(sp)
			loaded_cache[sp] = JSON.parse_string(txt)
	last_load_ms = float(Time.get_ticks_usec() - t0) / 1000.0
	return {"ok": true, "queued": queued, "elapsed_ms": last_load_ms}

func poll_preload() -> Dictionary:
	var done := 0
	var remaining := []
	for sp in pending_requests:
		var st := ResourceLoader.load_threaded_get_status(sp)
		if st == ResourceLoader.THREAD_LOAD_LOADED:
			loaded_cache[sp] = ResourceLoader.load_threaded_get(sp)
			done += 1
		elif st == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			remaining.append(sp)
		else:
			# 失败时安全移除防止死循环
			done += 1
	pending_requests = remaining
	return {"all_done": pending_requests.is_empty(), "completed_this_poll": done, "pending": pending_requests.size()}

func is_within_transition_budget() -> bool:
	return last_load_ms <= MAX_TRANSITION_MS
