extends Node2D
## 关卡设计器 —— Tab 切换 4×4/5×5，左键数字，右键 S/E/B

const TILE_SIZE := 80
const OFFSET := Vector2(10, 40)

var _grid_mode: int = 4  ## 4 或 5
var _grid: Array[Array] = []
var _labels: Array[Label] = []
var _result_label: Label

# 路径重放
var _replay_timer: Timer
var _replay_path: Array[Vector2i] = []
var _replay_index: int = 0
var _replay_active: bool = false
var _highlight_rects: Array[ColorRect] = []

func _ready() -> void:
	_result_label = Label.new()
	_result_label.name = "result"
	_result_label.position = Vector2(10, 450)
	_result_label.size = Vector2(400, 30)
	_result_label.add_theme_font_size_override("font_size", 16)
	_result_label.add_theme_color_override("font_color", Color(0.2, 0.9, 0.3))
	add_child(_result_label)

	_replay_timer = Timer.new()
	_replay_timer.one_shot = false
	_replay_timer.wait_time = 0.18
	_replay_timer.timeout.connect(_replay_step)
	add_child(_replay_timer)

	_init_grid()

func _init_grid() -> void:
	_grid.clear(); _labels.clear()
	for r in 5:
		var row: Array = []
		for _c in 5: row.append(0)
		_grid.append(row)

	for child in get_children():
		var name: String = child.name
		if name.begins_with("tile_"):
			var parts := name.trim_prefix("tile_").split("_")
			var c := int(parts[0]); var r := int(parts[1])
			if child is ColorRect:
				child.gui_input.connect(_on_tile_clicked.bind(r, c))
		elif name.begins_with("lbl_"):
			var parts := name.trim_prefix("lbl_").split("_")
			var c := int(parts[0]); var r := int(parts[1])
			var idx := r * 5 + c
			if child is Label:
				while _labels.size() <= idx: _labels.append(null)
				_labels[idx] = child
	_refresh()

func _on_tile_clicked(event: InputEvent, r: int, c: int) -> void:
	if r >= _grid_mode or c >= _grid_mode: return  # 不可见区域
	if not (event is InputEventMouseButton and event.pressed): return
	if event.button_index == MOUSE_BUTTON_LEFT:
		var cur: int = _grid[r][c]
		if cur >= 0:  # 非 S/E/B 才循环数字
			cur = (cur + 1) % 10
			_grid[r][c] = cur
	elif event.button_index == MOUSE_BUTTON_RIGHT:
		_cycle_special(r, c)
	_refresh()

func _cycle_special(r: int, c: int) -> void:
	var cur: int = _grid[r][c]
	if cur == 0:
		_clear_all(-1); _grid[r][c] = -1      # 只清旧 S
	elif cur == -1:
		_clear_all(-2); _grid[r][c] = -2       # 只清旧 E
	elif cur == -2:
		_grid[r][c] = -3                       # 炸弹可多个
	elif cur == -3:
		_grid[r][c] = 0                        # 清炸弹不影响 S/E

func _clear_all(val: int) -> void:
	for r in 5:
		for c in 5:
			if _grid[r][c] == val: _grid[r][c] = 0

func _refresh() -> void:
	# 更新所有 tile 颜色和可见性
	for child in get_children():
		if child.name.begins_with("tile_"):
			var parts := child.name.trim_prefix("tile_").split("_")
			var c := int(parts[0]); var r := int(parts[1])
			var visible := (r < _grid_mode and c < _grid_mode)
			if child is ColorRect:
				child.visible = visible
				if visible: child.color = _color(_grid[r][c])
		elif child.name.begins_with("lbl_"):
			var parts := child.name.trim_prefix("lbl_").split("_")
			var c := int(parts[0]); var r := int(parts[1])
			var visible := (r < _grid_mode and c < _grid_mode)
			if child is Label:
				child.visible = visible
				if visible:
					child.text = _lbl(_grid[r][c])
					child.add_theme_color_override("font_color",
						Color(0.95, 0.95, 0.2) if _grid[r][c] == -3 else Color.BLACK)

	# 显示/隐藏网格线: 4×4 隐藏第 4、5 根线
	for child in get_children():
		if child.name == "vline_4" or child.name == "vline_5":
			child.visible = (_grid_mode == 5)
		elif child.name == "hline_4" or child.name == "hline_5":
			child.visible = (_grid_mode == 5)

func _toggle_mode() -> void:
	_grid_mode = 5 if _grid_mode == 4 else 4
	# 清除超界的 S/E
	for r in 5:
		for c in 5:
			if r >= _grid_mode or c >= _grid_mode:
				_grid[r][c] = 0
	_refresh()

func _mode_label() -> String:
	return "4×4" if _grid_mode == 4 else "5×5"

static func _color(val: int) -> Color:
	if val == -1: return Color(0.35, 0.75, 0.35)
	if val == -2: return Color(0.85, 0.3, 0.3)
	if val == -3: return Color(0.4, 0.3, 0.65)
	if val == 0:  return Color(0.75, 0.75, 0.75)
	return Color(0.95, 0.95, 0.95)

static func _lbl(val: int) -> String:
	if val == -1: return "S"
	if val == -2: return "E"
	if val == -3: return "B"
	if val == 0:  return ""
	return str(val)

func _input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed): return

	if event.keycode == KEY_TAB:
		_toggle_mode()
		get_viewport().set_input_as_handled()
		return

	if event.keycode == KEY_R:
		for r in 5:
			for c in 5:
				_grid[r][c] = 0
		_refresh()
		_show_result("已重置")
		get_viewport().set_input_as_handled()
		return

	if event.keycode == KEY_F5:
		print(_export())
		var flat := ""
		for r in _grid_mode:
			for c in _grid_mode:
				flat += "%d," % _grid[r][c]
		flat = flat.rstrip(",")
		var output: Array = []
		var python := "C:/Users/47151/.workbuddy/binaries/python/versions/3.13.12/python.exe"
		var cli := "D:/godot/路径规划/solver_cli.py"
		var code := OS.execute(python, [cli, flat], output, true, true)
		if code == 0 and output.size() > 0:
			var result := output[0] as String
			print("  求解: " + result.strip_edges())
			var sols := "?"; var steps := "?"
			for token in result.split(" "):
				if token.begins_with("solutions="): sols = token.trim_prefix("solutions=")
				elif token.begins_with("min_steps="): steps = token.trim_prefix("min_steps=")
			_show_result("解: %s  最少步: %s" % [sols, steps])
		else:
			var err := ""
			if output.size() > 0: err = output[0] as String
			_show_result("求解失败 (code=%d): %s" % [code, err.strip_edges()])
		get_viewport().set_input_as_handled()

	if event.keycode == KEY_F6:
		_start_replay()
		get_viewport().set_input_as_handled()

func _export() -> String:
	var s := "\n# 复制到 LEVELS (%s):\n" % _mode_label()
	s += '{"name":"新关卡","max_steps":30,"data":[\n'
	for r in _grid_mode:
		s += "\t["
		for c in _grid_mode:
			s += "%3d" % _grid[r][c]
			if c < _grid_mode - 1: s += ","
		s += "]"
		if r < _grid_mode - 1: s += ","
		s += "\n"
	s += "]},"
	var empties := 0; var total := 0; var nbomb := 0; var nnum := 0
	for r in _grid_mode:
		for c in _grid_mode:
			var v: int = _grid[r][c]
			if v == 0: empties += 1
			elif v > 0: total += v; nnum += 1
			elif v == -3: nbomb += 1
	s += "\n# %dx%d  空格=%d  总雷=%d  数字=%d  炸弹=%d" % [_grid_mode, _grid_mode, empties, total, nnum, nbomb]
	return s

func _show_result(text: String) -> void:
	_result_label.text = text
	print(text)

# ================================================================== 路径重放

func _start_replay() -> void:
	# 构建数据串
	var flat := ""
	for r in _grid_mode:
		for c in _grid_mode:
			flat += "%d," % _grid[r][c]
	flat = flat.rstrip(",")

	var output: Array = []
	var python := "C:/Users/47151/.workbuddy/binaries/python/versions/3.13.12/python.exe"
	var cli := "D:/godot/路径规划/solver_cli.py"
	var code := OS.execute(python, [cli, flat, "--path"], output, true, true)
	if code != 0 or output.size() < 1:
		_show_result("重放失败: code=%d out=%d" % [code, output.size()])
		return

	# 输出可能是合并的单个字符串，用换行拆分
	var all_lines: PackedStringArray
	if output.size() == 1:
		all_lines = (output[0] as String).split("\n")
	elif output.size() >= 2:
		all_lines = PackedStringArray()
		for ln in output:
			all_lines.append(ln as String)

	# 第一行: solutions=N min_steps=M
	var stats_line := ""
	var path_line := ""
	for ln in all_lines:
		var s := ln.strip_edges()
		if s.begins_with("solutions="): stats_line = s
		elif s.begins_with("path="): path_line = s

	if stats_line.is_empty():
		_show_result("重放失败: 无结果数据")
		return

	var sols := "?"; var steps := "?"
	for token in stats_line.split(" "):
		if token.begins_with("solutions="): sols = token.trim_prefix("solutions=")
		elif token.begins_with("min_steps="): steps = token.trim_prefix("min_steps=")

	var path_str := ""
	var idx := path_line.find("path=")
	if idx >= 0:
		path_str = path_line.substr(idx + 5)
	else:
		_show_result("解: %s  最少步: %s  (无路径数据)" % [sols, steps])
		return

	_replay_path.clear()
	for coord in path_str.split("|"):
		var parts := coord.split(",")
		if parts.size() >= 2:
			_replay_path.append(Vector2i(int(parts[0]), int(parts[1])))

	if _replay_path.is_empty():
		_show_result("解: %s  最少步: %s  (路径为空)" % [sols, steps])
		return

	_show_result("解: %s  最少步: %s  ▶ 重放中..." % [sols, steps])
	_replay_index = 0
	_replay_active = true
	_replay_timer.start()

func _replay_step() -> void:
	if _replay_index >= _replay_path.size():
		_replay_active = false
		_replay_timer.stop()
		_clear_highlights()
		return

	# 清除旧的高亮
	_clear_highlights()

	# 高亮当前格到已走过的路径
	for i in range(_replay_index + 1):
		var pos := _replay_path[i]
		if pos.x >= _grid_mode or pos.y >= _grid_mode:
			continue
		var tile_name := "tile_%d_%d" % [pos.x, pos.y]
		var tile := get_node_or_null(tile_name) as ColorRect
		if tile:
			tile.color = Color(0.2, 0.7, 1.0)  # 蓝色高亮

	# 给结果标签加步数
	var step_text := "解: ?  步: %d/%d  ▶ 重放中..." % [_replay_index + 1, _replay_path.size() - 1]
	if _replay_index >= 0 and _replay_index < _replay_path.size():
		var pos := _replay_path[_replay_index]
		var val: int = _grid[pos.y][pos.x]
		var val_text := ""
		if val == -1: val_text = "S"
		elif val == -2: val_text = "E"
		elif val == -3: val_text = "B"
		elif val > 0: val_text = str(val)
		step_text = "步: %d/%d  (%d,%d)%s  ▶" % [_replay_index + 1, _replay_path.size() - 1, pos.x, pos.y, val_text]
	_result_label.text = step_text

	_replay_index += 1

func _clear_highlights() -> void:
	for r in _grid_mode:
		for c in _grid_mode:
			var tile_name := "tile_%d_%d" % [c, r]
			var tile := get_node_or_null(tile_name) as ColorRect
			if tile:
				tile.color = _color(_grid[r][c])
