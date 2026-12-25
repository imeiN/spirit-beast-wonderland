extends RefCounted
class_name PwaSaveBridge
# 第三阶段方向 D：iPad Safari PWA 离线体验与 .sbwsave.json 文件选择器导入桥接。
# 规则：
# - 严禁绕过 SHA-256 校验，损坏或被篡改的 JSON 一律拒绝且保留原存档不变。
# - Web 端触发原生 <input type="file"> 选择器并安全落到 window.__sbwPendingImportJson 供轮询消费。
# - 自动检测是否已以 iPad 主屏幕 Standalone PWA 运行，给出三步家长防清档引导。

static func trigger_web_backup_import() -> bool:
	if not OS.has_feature("web"):
		return false
	var js := """
	(function(){
		try {
			window.__sbwPendingImportJson = '';
			window.__sbwImportStatus = 'picking';
			var input = document.createElement('input');
			input.type = 'file';
			input.accept = '.json,.sbwsave.json,application/json';
			input.style.display = 'none';
			input.onchange = function(ev){
				var file = ev.target && ev.target.files && ev.target.files[0];
				if (!file) { window.__sbwImportStatus = 'cancelled'; return; }
				var reader = new FileReader();
				reader.onload = function(){
					window.__sbwPendingImportJson = String(reader.result || '');
					window.__sbwImportStatus = 'ready';
				};
				reader.onerror = function(){ window.__sbwImportStatus = 'read_error'; };
				reader.readAsText(file, 'utf-8');
			};
			document.body.appendChild(input);
			input.click();
			setTimeout(function(){ if (input.parentNode) input.parentNode.removeChild(input); }, 60000);
		} catch (e) { window.__sbwImportStatus = 'error'; }
	})();
	"""
	JavaScriptBridge.eval(js, true)
	return true

static func poll_web_import(book) -> Dictionary:
	if not OS.has_feature("web") or book == null:
		return {"pending": false}
	var status: String = str(JavaScriptBridge.eval("window.__sbwImportStatus || ''", true))
	if status in ["cancelled", "read_error", "error"]:
		JavaScriptBridge.eval("window.__sbwImportStatus = '';", true)
		return {"pending": false, "done": true, "status": status}
	if status != "ready":
		return {"pending": false, "status": status}
	var raw: String = str(JavaScriptBridge.eval("(function(){ var s = window.__sbwPendingImportJson || ''; window.__sbwPendingImportJson = ''; window.__sbwImportStatus = 'consumed'; return s; })()", true))
	if raw == "":
		return {"pending": false, "status": "empty"}
	return import_from_json_string(book, raw)

static func import_from_json_string(book, raw_json: String) -> Dictionary:
	if book == null:
		return {"pending": true, "ok": false, "error": "no_book"}
	var res: Dictionary = book.import_backup_json(raw_json)
	res["pending"] = true
	if bool(res.get("ok", false)):
		book.save()
	return res

static func detect_web_pwa_status() -> Dictionary:
	if not OS.has_feature("web"):
		return {
			"is_web": false,
			"is_standalone": true,
			"is_ipad_safari": false,
			"status_label": "原生桌面运行模式（存档直接写入本机磁盘，不受 Safari 7 天清理影响）"
		}
	var standalone: bool = bool(JavaScriptBridge.eval("Boolean(window.navigator.standalone || (window.matchMedia && window.matchMedia('(display-mode: standalone)').matches))", true))
	var ipad_ua: bool = bool(JavaScriptBridge.eval("/iPad|Macintosh/.test(navigator.userAgent) && navigator.maxTouchPoints > 1", true))
	var lbl := ""
	if standalone:
		lbl = "已从主屏幕独立 PWA 模式启动！（全屏横屏无地址栏，离线持久化更稳妥）"
	elif ipad_ua:
		lbl = "当前在 iPad Safari 标签页中运行：强烈建议「添加到主屏幕」并定期导出 .sbwsave.json 防七天清档。"
	else:
		lbl = "当前在桌面/移动浏览器中运行：支持随时导出/导入 .sbwsave.json 跨设备无缝续玩。"
	return {
		"is_web": true,
		"is_standalone": standalone,
		"is_ipad_safari": ipad_ua,
		"status_label": lbl
	}

static func get_ipad_install_steps() -> Array:
	return [
		"第一步：在 iPad Safari 顶部栏轻点「分享」按钮（带向上箭头的方框）。",
		"第二步：向下轻滑菜单，点选「添加到主屏幕」，保留名称「灵兽奇境」并点「添加」。",
		"第三步：今后从桌面图标启动即可全屏横屏游玩；定期点上方「导出本地备份」存到「文件」App，换平板也能一键导入恢复。"
	]
