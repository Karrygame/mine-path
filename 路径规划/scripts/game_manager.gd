extends Node2D
## 扫雷路径规划 —— 10关从易到难 (1-5: 4×4, 6-10: 5×5+炸弹)

const TILE_SIZE: int = 80
var grid_offset: Vector2 = Vector2.ZERO

# 10 关卡数据
const LEVELS: Array[Dictionary] = [
	# ======== 1-5: 4×4 无炸弹 ========
	{"name":"第1关·初识","star3":12,"star2":14,"data":[[-1, 1, 0, 0],[ 0, 0, 0, 0],[ 0, 0, 2, 0],[ 0,-2, 0, 0]]},
	{"name":"第2关·热身","star3":15,"star2":17,"data":[[ 0, 2,-1, 0],[ 0, 0, 0, 3],[ 1, 0, 0, 0],[-2, 0, 0, 0]]},
	{"name":"第3关·困境","star3":16,"star2":16,"data":[[-1, 3, 0, 0],[ 2, 0, 0, 0],[ 0, 0, 1, 4],[ 0,-2, 0, 0]]},
	{"name":"第4关·绝境","star3":16,"star2":16,"data":[[-1, 3, 0, 0],[ 2, 0, 0, 0],[ 0, 0, 0, 4],[ 1,-2, 0, 0]]},
	{"name":"第5关·地狱","star3":15,"star2":17,"data":[[ 0, 0,-1, 3],[ 0, 4, 0, 0],[ 2, 0, 0, 0],[-2, 0, 1, 0]]},

	# ======== 6-10: 5×5 + 炸弹(-3)  空<雷, 必须用炸弹 ========
	{"name":"第6关·爆破","star3":28,"star2":32,"data":[
		[-1, 3, 0, 0, 0],
		[ 4, 0, 0, 0, 0],
		[ 0,-3, 0, 4, 0],
		[ 0, 0, 0, 0, 3],
		[ 0, 0, 0, 0,-2],
	]},
	{"name":"第7关·拆弹","star3":30,"star2":32,"data":[
		[-1, 4, 0, 0, 0],
		[ 5, 0, 0, 0, 0],
		[ 0,-3, 0, 6, 0],
		[ 0, 0, 0, 0, 4],
		[ 0, 0, 0, 0,-2],
	]},
	{"name":"第8关·雷区","star3":32,"star2":36,"data":[
		[-1, 6, 0, 4, 0],
		[ 0, 0, 0, 0, 0],
		[ 0,-3, 0, 6, 0],
		[ 0, 0, 0, 0, 4],
		[ 0, 0, 0, 0,-2],
	]},
	{"name":"第9关·绝境","star3":34,"star2":38,"data":[
		[-1, 5, 0, 0, 0],
		[ 0, 0, 0, 0, 0],
		[ 0,-3, 0, 6, 0],
		[ 0, 0, 0, 4, 5],
		[ 0, 0, 0, 0,-2],
	]},
	{"name":"第10关·深渊","star3":32,"star2":36,"data":[
		[-1, 6, 0, 0, 0],
		[ 0, 0, 0, 5, 0],
		[ 0,-3, 0, 0, 0],
		[ 0, 5, 0, 0, 4],
		[ 0, 0, 0, 0,-2],
	]},
]

var grid_rows: int = 4
var grid_cols: int = 4

# 运行时状态
var current_level: int = 0
var level_data: Array = []
var player_grid: Vector2i
var mine_count: int = 0
var numbers_visited: int = 0
var numbers_total: int = 0
var steps_taken: int = 0
var star3_threshold: int = 0
var star2_threshold: int = 0
var game_over: bool = false
var game_won: bool = false
var _history: Array[Dictionary] = []  ## 撤销历史

# 路径重放
var _replay_timer: Timer
var _replay_path: Array[Vector2i] = []
var _replay_index: int = 0
var _replay_active: bool = false

# 预计算最优路径 (求解器 v7, depth=80)
const BEST_PATHS: Array[Array] = [
	# L1 8步
	[Vector2i(0,0),Vector2i(1,0),Vector2i(1,1),Vector2i(1,2),Vector2i(2,2),Vector2i(3,2),Vector2i(3,3),Vector2i(2,3),Vector2i(1,3)],
	# L2 13步
	[Vector2i(2,0),Vector2i(2,1),Vector2i(2,2),Vector2i(3,2),Vector2i(3,1),Vector2i(2,1),Vector2i(1,1),Vector2i(1,0),Vector2i(0,0),Vector2i(0,1),Vector2i(0,2),Vector2i(1,2),Vector2i(1,3),Vector2i(0,3)],
	# L3 16步
	[Vector2i(0,0),Vector2i(0,1),Vector2i(1,1),Vector2i(1,0),Vector2i(2,0),Vector2i(3,0),Vector2i(3,1),Vector2i(2,1),Vector2i(2,2),Vector2i(3,2),Vector2i(3,3),Vector2i(2,3),Vector2i(2,2),Vector2i(1,2),Vector2i(0,2),Vector2i(0,3),Vector2i(1,3)],
	# L4 16步
	[Vector2i(0,0),Vector2i(0,1),Vector2i(0,2),Vector2i(0,3),Vector2i(1,3),Vector2i(2,3),Vector2i(3,3),Vector2i(3,2),Vector2i(3,1),Vector2i(3,0),Vector2i(2,0),Vector2i(1,0),Vector2i(1,1),Vector2i(2,1),Vector2i(2,2),Vector2i(1,2),Vector2i(1,3)],
	# L5 15步
	[Vector2i(2,0),Vector2i(3,0),Vector2i(3,1),Vector2i(2,1),Vector2i(1,1),Vector2i(1,0),Vector2i(0,0),Vector2i(0,1),Vector2i(0,2),Vector2i(1,2),Vector2i(2,2),Vector2i(3,2),Vector2i(3,3),Vector2i(2,3),Vector2i(1,3),Vector2i(0,3)],
	# L6 20步
	[Vector2i(0,0),Vector2i(0,1),Vector2i(0,2),Vector2i(0,3),Vector2i(1,3),Vector2i(1,2),Vector2i(1,1),Vector2i(1,0),Vector2i(2,0),Vector2i(2,1),Vector2i(2,2),Vector2i(3,2),Vector2i(3,1),Vector2i(4,1),Vector2i(4,2),Vector2i(4,3),Vector2i(3,3),Vector2i(2,3),Vector2i(2,4),Vector2i(3,4),Vector2i(4,4)],
	# L7 26步
	[Vector2i(0,0),Vector2i(0,1),Vector2i(0,2),Vector2i(0,3),Vector2i(0,4),Vector2i(1,4),Vector2i(1,3),Vector2i(1,2),Vector2i(1,1),Vector2i(1,0),Vector2i(2,0),Vector2i(2,1),Vector2i(2,2),Vector2i(3,2),Vector2i(3,1),Vector2i(3,0),Vector2i(4,0),Vector2i(4,1),Vector2i(4,2),Vector2i(4,3),Vector2i(3,3),Vector2i(2,3),Vector2i(1,3),Vector2i(1,4),Vector2i(2,4),Vector2i(3,4),Vector2i(4,4)],
	# L8 26步
	[Vector2i(0,0),Vector2i(1,0),Vector2i(2,0),Vector2i(2,1),Vector2i(2,2),Vector2i(3,2),Vector2i(3,1),Vector2i(3,0),Vector2i(4,0),Vector2i(4,1),Vector2i(4,2),Vector2i(4,3),Vector2i(3,3),Vector2i(2,3),Vector2i(1,3),Vector2i(1,4),Vector2i(0,4),Vector2i(0,3),Vector2i(0,2),Vector2i(0,1),Vector2i(1,1),Vector2i(1,2),Vector2i(1,3),Vector2i(1,4),Vector2i(2,4),Vector2i(3,4),Vector2i(4,4)],
	# L9 26步
	[Vector2i(0,0),Vector2i(1,0),Vector2i(2,0),Vector2i(2,1),Vector2i(2,2),Vector2i(3,2),Vector2i(3,1),Vector2i(3,0),Vector2i(4,0),Vector2i(4,1),Vector2i(4,2),Vector2i(4,3),Vector2i(3,3),Vector2i(2,3),Vector2i(1,3),Vector2i(1,4),Vector2i(0,4),Vector2i(0,3),Vector2i(0,2),Vector2i(0,1),Vector2i(1,1),Vector2i(1,2),Vector2i(1,3),Vector2i(1,4),Vector2i(2,4),Vector2i(3,4),Vector2i(4,4)],
	# L10 26步
	[Vector2i(0,0),Vector2i(1,0),Vector2i(2,0),Vector2i(3,0),Vector2i(3,1),Vector2i(4,1),Vector2i(4,2),Vector2i(3,2),Vector2i(2,2),Vector2i(1,2),Vector2i(1,3),Vector2i(1,4),Vector2i(0,4),Vector2i(0,3),Vector2i(0,2),Vector2i(0,1),Vector2i(1,1),Vector2i(2,1),Vector2i(2,2),Vector2i(3,2),Vector2i(4,2),Vector2i(4,3),Vector2i(3,3),Vector2i(2,3),Vector2i(2,4),Vector2i(3,4),Vector2i(4,4)],
]

var tile_state: Dictionary = {}      # 0=普通, 1=埋雷
var tile_consumed: Dictionary = {}   # 数字格已消费
var bomb_used: Dictionary = {}       # 炸弹已使用

# 节点引用
var tile_rects: Dictionary = {}
var tile_labels: Dictionary = {}
var player_indicator: ColorRect
var mine_buried_rects: Dictionary = {}
var bomb_labels: Dictionary = {}     # 炸弹 B 标记

# UI
var label_level: Label
var label_mine: Label
var label_steps: Label
var label_status: Label
var label_instructions: Label

# ================================================================== 生命周期

func _ready() -> void:
	_load_level(0)

func _load_level(idx: int) -> void:
	current_level = idx
	var cfg := LEVELS[idx]
	level_data = cfg["data"]
	star3_threshold = cfg.get("star3", 999)
	star2_threshold = cfg.get("star2", 999)
	grid_rows = level_data.size()
	grid_cols = level_data[0].size()

	# 棋盘居中
	var board_size := Vector2(grid_cols * TILE_SIZE, grid_rows * TILE_SIZE)
	var viewport_size := get_viewport().get_visible_rect().size
	grid_offset = Vector2(
		(viewport_size.x - board_size.x) / 2.0,
		(viewport_size.y - board_size.y) / 2.0 + 10
	)

	for child in get_children():
		if child.name != "UI":
			child.queue_free()

	tile_rects.clear()
	tile_labels.clear()
	mine_buried_rects.clear()
	bomb_labels.clear()
	tile_state.clear()
	tile_consumed.clear()
	bomb_used.clear()

	player_grid = Vector2i.ZERO
	mine_count = 0
	numbers_visited = 0
	numbers_total = 0
	steps_taken = 0
	game_over = false
	game_won = false

	_parse_level()
	_build_board()
	_setup_ui()
	_refresh_all()
	_update_ui()


func _parse_level() -> void:
	numbers_total = 0
	for r in grid_rows:
		for c in grid_cols:
			var key := Vector2i(c, r)
			tile_state[key] = 0
			tile_consumed[key] = false
			bomb_used[key] = false
			var val: int = level_data[r][c]
			if val == -1:
				player_grid = key
			elif val > 0:
				numbers_total += 1

func _build_board() -> void:
	for r in grid_rows:
		for c in grid_cols:
			var key := Vector2i(c, r)
			var tp := _grid_to_screen(key)

			var rect := ColorRect.new()
			rect.position = tp + Vector2(2, 2)
			rect.size = Vector2(TILE_SIZE - 4, TILE_SIZE - 4)
			add_child(rect)
			tile_rects[key] = rect

			var dot := ColorRect.new()
			dot.position = tp + Vector2(TILE_SIZE / 2.0 - 6, TILE_SIZE / 2.0 - 6)
			dot.size = Vector2(12, 12)
			dot.color = Color(1.0, 0.3, 0.1)
			dot.visible = false
			dot.z_index = 5
			add_child(dot)
			mine_buried_rects[key] = dot

			var val: int = level_data[r][c]
			if val > 0:
				var lbl := Label.new()
				lbl.text = str(val)
				lbl.position = tp + Vector2(TILE_SIZE / 2.0 - 14, TILE_SIZE / 2.0 - 22)
				lbl.add_theme_font_size_override("font_size", 40)
				lbl.add_theme_color_override("font_color", Color.BLACK)
				lbl.z_index = 10
				add_child(lbl)
				tile_labels[key] = lbl
			elif val == -3:
				var lbl := Label.new()
				lbl.text = "B"
				lbl.position = tp + Vector2(TILE_SIZE / 2.0 - 14, TILE_SIZE / 2.0 - 22)
				lbl.add_theme_font_size_override("font_size", 42)
				lbl.add_theme_color_override("font_color", Color(0.95, 0.95, 0.2))
				lbl.z_index = 10
				add_child(lbl)
				bomb_labels[key] = lbl

	var sp := _grid_to_screen(_find_tile_of(-1))
	_add_text_marker("起点", sp, Color(0.1, 0.6, 0.1))
	var ep := _grid_to_screen(_find_tile_of(-2))
	_add_text_marker("出口", ep, Color(0.8, 0.15, 0.15))

	player_indicator = ColorRect.new()
	player_indicator.name = "Player"
	player_indicator.size = Vector2(TILE_SIZE * 0.55, TILE_SIZE * 0.55)
	player_indicator.color = Color(0.2, 0.5, 1.0)
	player_indicator.z_index = 20
	_update_player_rect()
	add_child(player_indicator)

func _find_tile_of(value: int) -> Vector2i:
	for r in grid_rows:
		for c in grid_cols:
			if level_data[r][c] == value:
				return Vector2i(c, r)
	return Vector2i.ZERO

func _grid_to_screen(key: Vector2i) -> Vector2:
	return grid_offset + Vector2(key.x * TILE_SIZE, key.y * TILE_SIZE)

func _update_player_rect() -> void:
	player_indicator.position = _grid_to_screen(player_grid) + Vector2(TILE_SIZE * 0.225, TILE_SIZE * 0.225)

func _add_text_marker(text: String, pos: Vector2, col: Color) -> void:
	var lbl := Label.new()
	lbl.text = text
	lbl.position = pos + Vector2(TILE_SIZE / 2.0 - 18, TILE_SIZE / 2.0 - 12)
	lbl.add_theme_font_size_override("font_size", 16)
	lbl.add_theme_color_override("font_color", col)
	lbl.z_index = 10
	add_child(lbl)

# ================================================================== UI

var _ui_built := false
var _ui_bg: ColorRect

func _setup_ui() -> void:
	if _ui_built: return
	var canvas := CanvasLayer.new()
	canvas.name = "UI"
	add_child(canvas)
	_ui_bg = ColorRect.new()
	_ui_bg.position = Vector2(0, 0)
	_ui_bg.size = Vector2(600, 55)
	_ui_bg.color = Color(0.08, 0.08, 0.08, 0.75)
	canvas.add_child(_ui_bg)
	label_level = Label.new(); label_level.position = Vector2(14, 15); label_level.add_theme_font_size_override("font_size", 20); label_level.add_theme_color_override("font_color", Color(0.95, 0.75, 0.2)); canvas.add_child(label_level)
	label_mine = Label.new(); label_mine.position = Vector2(200, 15); label_mine.add_theme_font_size_override("font_size", 20); canvas.add_child(label_mine)
	label_steps = Label.new(); label_steps.position = Vector2(360, 15); label_steps.add_theme_font_size_override("font_size", 20); canvas.add_child(label_steps)
	label_status = Label.new(); label_status.position = Vector2(14, 480); label_status.add_theme_font_size_override("font_size", 18); canvas.add_child(label_status)
	label_instructions = Label.new(); label_instructions.position = Vector2(14, 520)
	label_instructions.text = "方向键/WASD  |  Z=撤销  |  N=下一关  |  Enter=重试  |  Esc 退出"
	label_instructions.add_theme_font_size_override("font_size", 14)
	label_instructions.add_theme_color_override("font_color", Color(0.45, 0.45, 0.45)); canvas.add_child(label_instructions)

	_replay_timer = Timer.new()
	_replay_timer.one_shot = false
	_replay_timer.wait_time = 0.15
	_replay_timer.timeout.connect(_replay_step)
	canvas.add_child(_replay_timer)

	_ui_built = true

func _update_ui() -> void:
	label_level.text = LEVELS[current_level]["name"]
	label_mine.text = "雷:%d  |  %d/%d" % [mine_count, numbers_visited, numbers_total]
	label_steps.text = "步数:%d" % steps_taken
	label_steps.add_theme_color_override("font_color", Color.WHITE)
	if game_over: return
	label_status.text = ""

# ================================================================== 输入

func _input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed): return
	if game_over: _handle_game_over_input(event); return
	_handle_gameplay_input(event)

func _handle_game_over_input(event: InputEventKey) -> void:
	match event.keycode:
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE: _load_level(current_level)
		KEY_N: if game_won and current_level < len(LEVELS) - 1: _load_level(current_level + 1)
		KEY_ESCAPE: get_tree().quit()
		KEY_F6: _start_replay(); return

func _handle_gameplay_input(event: InputEventKey) -> void:
	var dir := Vector2i.ZERO
	match event.keycode:
		KEY_RIGHT, KEY_D: dir = Vector2i(1, 0)
		KEY_LEFT, KEY_A:  dir = Vector2i(-1, 0)
		KEY_DOWN, KEY_S:  dir = Vector2i(0, 1)
		KEY_UP, KEY_W:    dir = Vector2i(0, -1)
		KEY_N: if current_level < len(LEVELS) - 1: _load_level(current_level + 1); return
		KEY_Z: _undo(); return
		KEY_ESCAPE: get_tree().quit()
		KEY_F6: _start_replay(); return
	if dir != Vector2i.ZERO: _try_move(dir)

# ================================================================== 移动

func _try_move(dir: Vector2i) -> void:
	var t := player_grid + dir
	if t.x < 0 or t.x >= grid_cols or t.y < 0 or t.y >= grid_rows: return
	if tile_state.get(t, 0) == 1:
		_die("踩到了埋下的雷！"); return

	_push_state()

	player_grid = t
	var val: int = level_data[t.y][t.x]

	if val > 0 and not tile_consumed.get(t, false):
		mine_count += val; numbers_visited += 1; tile_consumed[t] = true
		if tile_labels.has(t): tile_labels[t].queue_free(); tile_labels.erase(t)
	elif val == -3 and not bomb_used.get(t, false):
		# 炸弹: 清除相邻埋雷
		bomb_used[t] = true
		_trigger_bomb(t)
	elif val == -2:
		_check_win()
	elif val == 0 and mine_count > 0:
		mine_count -= 1; tile_state[t] = 1
		_show_mine_marker(t)

	steps_taken += 1
	_refresh_all(); _update_ui()

	if not game_over:
		_check_win()

func _trigger_bomb(pos: Vector2i) -> void:
	# 清除炸弹标记
	if bomb_labels.has(pos): bomb_labels[pos].queue_free(); bomb_labels.erase(pos)
	# 十字清除: 整行 + 整列
	var count := 0
	for x in range(grid_cols):
		var key := Vector2i(x, pos.y)
		if tile_state.get(key, 0) == 1:
			tile_state[key] = 0
			if mine_buried_rects.has(key):
				mine_buried_rects[key].visible = false
			count += 1
	for y in range(grid_rows):
		var key := Vector2i(pos.x, y)
		if tile_state.get(key, 0) == 1:
			tile_state[key] = 0
			if mine_buried_rects.has(key):
				mine_buried_rects[key].visible = false
			count += 1
	label_status.text = "💥 炸弹引爆！十字清除 %d 格" % count
	label_status.add_theme_color_override("font_color", Color(1.0, 0.8, 0.2))

func _show_mine_marker(key: Vector2i) -> void:
	if mine_buried_rects.has(key): mine_buried_rects[key].visible = true

# ================================================================== 撤销

func _push_state() -> void:
	_history.append({
		"pg": player_grid,
		"mc": mine_count,
		"nv": numbers_visited,
		"st": steps_taken,
		"ts": tile_state.duplicate(),
		"tc": tile_consumed.duplicate(),
		"bu": bomb_used.duplicate(),
	})

func _undo() -> void:
	if game_over or _history.is_empty():
		return
	var s: Dictionary = _history.pop_back()
	player_grid = s["pg"]
	mine_count = s["mc"]
	numbers_visited = s["nv"]
	steps_taken = s["st"]
	tile_state = s["ts"]
	tile_consumed = s["tc"]
	bomb_used = s["bu"]

	# 刷新所有视觉
	_refresh_all()
	_restore_labels()
	_update_ui()

func _restore_labels() -> void:
	# 清理所有动态标签
	for lbl: Label in tile_labels.values():
		lbl.queue_free()
	tile_labels.clear()
	for lbl: Label in bomb_labels.values():
		lbl.queue_free()
	bomb_labels.clear()

	# 重建数字标签
	for r in grid_rows:
		for c in grid_cols:
			var key := Vector2i(c, r)
			var val: int = level_data[r][c]
			if val > 0 and not tile_consumed.get(key, false):
				var lbl := Label.new()
				lbl.text = str(val)
				lbl.position = _grid_to_screen(key) + Vector2(TILE_SIZE / 2.0 - 14, TILE_SIZE / 2.0 - 22)
				lbl.add_theme_font_size_override("font_size", 40)
				lbl.add_theme_color_override("font_color", Color.BLACK)
				lbl.z_index = 10
				add_child(lbl)
				tile_labels[key] = lbl
			if val == -3 and not bomb_used.get(key, false):
				var lbl := Label.new()
				lbl.text = "B"
				lbl.position = _grid_to_screen(key) + Vector2(TILE_SIZE / 2.0 - 14, TILE_SIZE / 2.0 - 22)
				lbl.add_theme_font_size_override("font_size", 42)
				lbl.add_theme_color_override("font_color", Color(0.95, 0.95, 0.2))
				lbl.z_index = 10
				add_child(lbl)
				bomb_labels[key] = lbl

	# 刷新埋雷标记
	for r in grid_rows:
		for c in grid_cols:
			var key := Vector2i(c, r)
			if mine_buried_rects.has(key):
				mine_buried_rects[key].visible = (tile_state.get(key, 0) == 1)

# ================================================================== 胜负

func _check_win() -> void:
	var on_exit: bool = level_data[player_grid.y][player_grid.x] == -2
	if mine_count == 0 and numbers_visited >= numbers_total and on_exit: _win()
	elif on_exit and not (mine_count == 0 and numbers_visited >= numbers_total):
		label_status.text = "还不行！雷:%d  剩余:%d" % [mine_count, numbers_total - numbers_visited]

func _win() -> void:
	game_over = true; game_won = true

	var stars := 1
	if steps_taken <= star3_threshold:
		stars = 3
	elif steps_taken <= star2_threshold:
		stars = 2

	var star_text := ""
	for i in range(3):
		star_text += "★" if i < stars else "☆"

	var extra := ""
	if current_level < len(LEVELS) - 1:
		extra = "  按 N 下一关"
	else:
		extra = "  全部通关！"

	label_status.text = "%s  %d步  %s%s" % [star_text, steps_taken, LEVELS[current_level]["name"], extra]
	label_status.add_theme_color_override("font_color", Color(1.0, 0.85, 0.1) if stars >= 3 else Color(0.7, 0.7, 0.7))

func _die(reason: String) -> void:
	game_over = true
	player_indicator.color = Color.RED
	label_status.text = "💀 %s  按 Enter 重试" % reason
	label_status.add_theme_color_override("font_color", Color(0.9, 0.2, 0.2))

# ================================================================== 视觉

func _refresh_all() -> void:
	for r in grid_rows:
		for c in grid_cols:
			_update_tile_color(Vector2i(c, r))
	_update_player_rect()

func _update_tile_color(key: Vector2i) -> void:
	var rect := tile_rects.get(key) as ColorRect
	if not rect: return
	var val: int = level_data[key.y][key.x]
	if val == -1: rect.color = Color(0.35, 0.75, 0.35)
	elif val == -2: rect.color = Color(0.85, 0.3, 0.3)
	elif val == -3:
		if bomb_used.get(key, false): rect.color = Color(0.55, 0.55, 0.65)
		else: rect.color = Color(0.4, 0.3, 0.65)
	elif val == 0:
		rect.color = Color(1.0, 0.7, 0.25) if tile_state.get(key, 0) == 1 else Color(0.75, 0.75, 0.75)
	elif val > 0:
		rect.color = Color(0.55, 0.55, 0.65) if tile_consumed.get(key, false) else Color(0.95, 0.95, 0.95)

# ================================================================== 路径重放

func _start_replay() -> void:
	if _replay_active:
		return

	if current_level < 0 or current_level >= len(BEST_PATHS):
		return

	_replay_path.clear()
	for v in BEST_PATHS[current_level]:
		_replay_path.append(Vector2i(int(v.x), int(v.y)))

	if _replay_path.is_empty():
		return

	_replay_index = 0
	_replay_active = true
	_replay_timer.start()
	label_status.text = "▶ 重放最优 (%d步)" % (_replay_path.size() - 1)
	label_status.add_theme_color_override("font_color", Color(0.2, 0.7, 1.0))

func _replay_step() -> void:
	if _replay_index >= _replay_path.size():
		_replay_active = false
		_replay_timer.stop()
		_refresh_all()
		_update_player_rect()
		label_status.text = "✓ 重放完成 (%d步)" % (_replay_path.size() - 1)
		label_status.add_theme_color_override("font_color", Color(0.2, 0.9, 0.3))
		return

	var pos := _replay_path[_replay_index]
	# 高亮当前格
	var key := pos
	if tile_rects.has(key):
		tile_rects[key].color = Color(0.2, 0.7, 1.0)  # 蓝色

	# 移动玩家指示器
	player_indicator.position = _grid_to_screen(pos) + Vector2(TILE_SIZE * 0.225, TILE_SIZE * 0.225)
	player_indicator.color = Color(0.2, 0.5, 1.0)

	_replay_index += 1
