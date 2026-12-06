extends Control

# Original Godot 4 implementation. The legacy Godot 3 project remains in the repository.
const ROWS := 5
const COLS := 8
const FONT_SIZE := 24

var language := "fa"
var animation_time := 0.0
var environment_index := 0
var environment_rect := Rect2()
var menu_art: Texture2D
var grass_tile: Texture2D
var sprites: Dictionary = {}
const ENVIRONMENTS := ["DAY", "NIGHT", "POOL", "FOG", "ROOF"]
var screen := "loading"
var loading_elapsed := 0.0
var selected_plant := "shooter"
var sun := 150
var elapsed := 0.0
var spawn_clock := 0.0
var sun_clock := 0.0
var editor_mode := false
var plants: Array[Dictionary] = []
var zombies: Array[Dictionary] = []
var bullets: Array[Dictionary] = []
var map_tiles: Array[int] = []
var board := Rect2(48, 174, 1184, 480)
var card_rects: Array[Rect2] = []
var start_rect := Rect2()
var language_rect := Rect2()
var editor_rect := Rect2()
var save_rect := Rect2()
var home_rect := Rect2()

func _ready() -> void:
	menu_art = load("res://modern/assets/garden_menu.svg") as Texture2D
	grass_tile = load("res://modern/assets/grass_tile.svg") as Texture2D
	sprites = {
		"sun": load("res://modern/assets/sunflower.svg"),
		"shooter": load("res://modern/assets/peashooter.svg"),
		"wall": load("res://modern/assets/wallnut.svg"),
		"zombie": load("res://modern/assets/zombie.svg")
	}
	_load_map()
	set_process(true)
	queue_redraw()

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()

func _process(delta: float) -> void:
	animation_time += delta
	if screen == "loading":
		loading_elapsed += delta
		if loading_elapsed >= 4.0:
			screen = "menu"
		queue_redraw()
		return
	if screen != "game" or editor_mode:
		return
	elapsed += delta
	spawn_clock += delta
	sun_clock += delta
	if elapsed < 90.0 and spawn_clock >= max(3.2, 8.0 - elapsed * 0.035):
		spawn_clock = 0.0
		_spawn_zombie()
	if sun_clock >= 6.0:
		sun_clock = 0.0
		sun = min(sun + 25, 999)
	for plant in plants:
		plant.cooldown = max(0.0, float(plant.cooldown) - delta)
		if plant.type == "sun":
			if plant.cooldown <= 0.0:
				sun = min(sun + 25, 999)
				plant.cooldown = 8.0
		elif plant.type == "shooter" and plant.cooldown <= 0.0:
			for zombie in zombies:
				if zombie.row == plant.row and zombie.x > plant.x:
					bullets.append({"x": plant.x + 30.0, "y": plant.y, "row": plant.row, "damage": 1})
					plant.cooldown = 1.25
					break
	for bullet in bullets:
		bullet.x += 390.0 * delta
		for zombie in zombies:
			if zombie.row == bullet.row and abs(zombie.x - bullet.x) < 23.0:
				zombie.hp -= bullet.damage
				bullet.x = 99999.0
				break
	bullets = bullets.filter(func(b): return b.x < board.end.x + 40.0)
	zombies = zombies.filter(func(z): return z.hp > 0)
	for zombie in zombies:
		var blocked := false
		for plant in plants:
			if plant.row == zombie.row and abs(zombie.x - plant.x) < 37.0:
				blocked = true
				plant.hp -= delta * 8.0
				break
		if not blocked:
			zombie.x -= zombie.speed * delta
		if zombie.x < board.position.x - 25.0:
			screen = "lost"
	for plant in plants:
		if plant.hp <= 0.0:
			plant.type = "gone"
	plants = plants.filter(func(p): return p.type != "gone")
	if elapsed >= 90.0 and zombies.is_empty():
		screen = "won"
	queue_redraw()

func _draw() -> void:
	var size := get_viewport_rect().size
	_draw_backdrop(size)
	if screen == "loading":
		_draw_loading(size)
	elif screen == "menu":
		_draw_menu(size)
	elif screen == "game":
		_draw_game(size)
	elif screen == "won" or screen == "lost":
		_draw_end_screen(size)

func _draw_backdrop(size: Vector2) -> void:
	if menu_art != null and (screen == "menu" or screen == "loading"):
		draw_texture_rect(menu_art, Rect2(Vector2.ZERO, size), false)
		return
	var skies := [Color("#8bd5e8"), Color("#17294c"), Color("#82cbdc"), Color("#9aa9ad"), Color("#b7c5d1")]
	var grounds := [Color("#5ba94c"), Color("#263d35"), Color("#4b9e86"), Color("#718c79"), Color("#687d68")]
	draw_rect(Rect2(Vector2.ZERO, size), skies[environment_index])
	if environment_index == 1:
		draw_circle(Vector2(size.x * 0.84, size.y * 0.12), 39, Color("#f4edc8"))
		for i in range(32):
			var sx := fposmod(float(i) * 137.0 + 29.0, size.x)
			var sy := fposmod(float(i) * 71.0 + 11.0, size.y * 0.62)
			draw_circle(Vector2(sx, sy), 1.8, Color("#fff5c9"))
	else:
		draw_circle(Vector2(size.x * 0.84, size.y * 0.12), 48, Color("#ffe58a"))
	for i in range(5):
		var cx := fposmod(float(i) * 287.0 + 90.0, size.x + 160.0) - 80.0
		var cy := 65.0 + float(i % 2) * 42.0
		draw_circle(Vector2(cx, cy), 27, Color("#f5fbf4"))
		draw_circle(Vector2(cx + 25, cy - 9), 34, Color("#f5fbf4"))
		draw_circle(Vector2(cx + 53, cy + 2), 25, Color("#f5fbf4"))
	draw_rect(Rect2(0, size.y * 0.73, size.x, size.y * 0.27), grounds[environment_index])
	draw_rect(Rect2(0, size.y * 0.88, size.x, size.y * 0.12), grounds[environment_index].darkened(0.24))
	if environment_index == 2:
		for i in range(7):
			var yy := size.y * 0.77 + i * 18.0
			draw_line(Vector2(0, yy), Vector2(size.x, yy + sin(animation_time * 1.2 + i) * 5.0), Color(0.72, 0.93, 0.91, 0.24), 3.0)
	elif environment_index == 3:
		for i in range(4):
			var fy := size.y * (0.18 + i * 0.17) + sin(animation_time * 0.25 + i) * 12.0
			draw_rect(Rect2(-20, fy, size.x + 40, 23), Color(0.91, 0.96, 0.91, 0.13))
	elif environment_index == 4:
		for i in range(9):
			var bx := i * size.x / 8.0
			var bh := 35.0 + float((i * 37) % 70)
			draw_rect(Rect2(bx, size.y * 0.73 - bh, size.x / 10.0, bh), Color("#8796a1"))

func _draw_loading(size: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.08, 0.10, 0.48))
	var title := "GARDEN GUARDIANS"
	_draw_text(title, Vector2(0, size.y * 0.30 + 5), size.x, 58, Color(0.10, 0.23, 0.13, 0.8))
	_draw_text(title, Vector2(0, size.y * 0.30), size.x, 58, Color("#fff2a5"))
	_draw_text(_tr("A garden worth protecting", "باغی که ارزش محافظت دارد"), Vector2(0, size.y * 0.39), size.x, 25, Color("#ffffff"))
	var bar := Rect2(size.x * 0.27, size.y * 0.77, size.x * 0.46, 28)
	draw_style_box(_panel_style(Color("#f7e9bc"), Color("#754426")), bar)
	var progress := clampf(loading_elapsed / 4.0, 0.0, 1.0)
	draw_rect(Rect2(bar.position + Vector2(6, 6), Vector2((bar.size.x - 12) * progress, bar.size.y - 12)), Color("#78d34c"))
	var shine_x := bar.position.x + 6 + fposmod(animation_time * 260.0, max(1.0, bar.size.x - 12))
	draw_rect(Rect2(shine_x, bar.position.y + 6, 12, bar.size.y - 12), Color(1, 1, 1, 0.30))
	_draw_text("%d%%" % int(progress * 100.0), Vector2(0, size.y * 0.85), size.x, 19, Color("#ffffff"))

func _draw_menu(size: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.07, 0.06, 0.14))
	var title_y := size.y * 0.22
	_draw_text("GARDEN GUARDIANS", Vector2(0, title_y + 5), size.x, 60, Color(0.05, 0.18, 0.08, 0.85))
	_draw_text("GARDEN GUARDIANS", Vector2(0, title_y), size.x, 60, Color("#fff0a0"))
	_draw_text(_tr("THE GARDEN IS UNDER ATTACK!", "باغ در خطر است!"), Vector2(0, title_y + 42), size.x, 23, Color("#ffffff"))
	start_rect = Rect2(size.x * 0.40, size.y * 0.61, size.x * 0.22, 68)
	language_rect = Rect2(size.x * 0.40, size.y * 0.72, size.x * 0.105, 42)
	environment_rect = Rect2(size.x * 0.515, size.y * 0.72, size.x * 0.19, 42)
	_draw_button(start_rect, _tr("PLAY", "شروع بازی"), Color("#8bd64d"))
	_draw_button(language_rect, _tr("فارسی / EN", "فارسی / EN"), Color("#f2c65c"))
	_draw_button(environment_rect, _tr("WORLD: " + ENVIRONMENTS[environment_index], "محیط: " + _environment_fa()), Color("#c4e6f0"))
	_draw_text(_tr("OFFLINE ADVENTURE", "ماجراجویی آفلاین"), Vector2(0, size.y * 0.94), size.x, 17, Color("#ffffff"))

func _draw_game(size: Vector2) -> void:
	board = Rect2(40, 166, size.x - 80, size.y - 205)
	draw_style_box(_panel_style(Color("#f5e6bd"), Color("#80502f")), Rect2(24, 18, size.x - 48, 126))
	_draw_text(_tr("GARDEN GUARDIANS", "نگهبانان باغ"), Vector2(45, 54), 330, 27, Color("#3e6836"), HORIZONTAL_ALIGNMENT_LEFT)
	_draw_text("☀ %d" % sun, Vector2(45, 103), 130, 28, Color("#8b5a16"), HORIZONTAL_ALIGNMENT_LEFT)
	var names := ["sun", "shooter", "wall"]
	var labels := [_tr("SUN  50", "آفتاب ۵۰"), _tr("PEA  100", "نخود ۱۰۰"), _tr("WALL  75", "دیوار ۷۵")]
	card_rects.clear()
	for i in range(3):
		var r := Rect2(220 + i * 160, 62, 145, 62)
		card_rects.append(r)
		var col := Color("#d6efad") if selected_plant == names[i] else Color("#fff9e8")
		_draw_button(r, labels[i], col)
	_draw_button(Rect2(size.x - 255, 62, 105, 62), _tr("MAP EDIT", "ویرایش نقشه"), Color("#b4d7e5") if editor_mode else Color("#fff9e8"))
	editor_rect = Rect2(size.x - 255, 62, 105, 62)
	_draw_button(Rect2(size.x - 140, 62, 105, 62), _tr("SAVE", "ذخیره"), Color("#d7c2ef"))
	save_rect = Rect2(size.x - 140, 62, 105, 62)
	_draw_lawn()
	_draw_text(_tr("Tap a seed, then tap a garden tile. Defend all five lanes!", "اول گیاه را انتخاب کن، بعد روی خانه باغ بزن. از پنج مسیر دفاع کن!"), Vector2(40, size.y - 12), size.x - 80, 16, Color("#ffffff"))
	if editor_mode:
		_draw_text(_tr("EDITOR: tap tiles to change their ground style", "ویرایشگر: برای تغییر زمین روی خانه‌ها بزن"), Vector2(0, 157), size.x, 18, Color("#315b36"))

func _draw_lawn() -> void:
	draw_style_box(_panel_style(Color("#8cbd58"), Color("#5a813d")), board)
	var cw := board.size.x / COLS
	var ch := board.size.y / ROWS
	for row in range(ROWS):
		for col in range(COLS):
			var idx := row * COLS + col
			var r := Rect2(board.position.x + col * cw, board.position.y + row * ch, cw, ch)
			if grass_tile != null:
				draw_texture_rect(grass_tile, r, false)
			else:
				draw_rect(r, Color("#8cbd58"))
			if map_tiles.size() == ROWS * COLS and map_tiles[idx] == 1:
				draw_rect(r, Color(0.78, 0.61, 0.34, 0.38))
			elif map_tiles.size() == ROWS * COLS and map_tiles[idx] == 2:
				draw_rect(r, Color(0.18, 0.58, 0.82, 0.42))
			draw_rect(r, Color(0.18, 0.34, 0.12, 0.24), false, 2.0)
	for plant in plants:
		if plant.type == "sun":
			_draw_sprite("sun", Vector2(plant.x, plant.y), Vector2(82, 94))
		elif plant.type == "shooter":
			_draw_sprite("shooter", Vector2(plant.x, plant.y), Vector2(104, 92))
		elif plant.type == "wall":
			_draw_sprite("wall", Vector2(plant.x, plant.y), Vector2(70, 82))
	for zombie in zombies:
		_draw_sprite("zombie", Vector2(zombie.x, zombie.y), Vector2(84, 108))
	for bullet in bullets:
		draw_circle(Vector2(bullet.x, bullet.y), 8, Color("#9be34e"))
		draw_circle(Vector2(bullet.x - 2, bullet.y - 2), 3, Color("#e6ffb5"))

func _draw_sprite(sprite_name: String, center: Vector2, dimensions: Vector2) -> void:
	var texture := sprites.get(sprite_name) as Texture2D
	if texture == null:
		return
	var phase := animation_time * (2.0 if sprite_name == "zombie" else 1.5) + center.x * 0.015
	var bob := sin(phase) * (3.5 if sprite_name != "wall" else 1.5)
	var tilt := sin(phase * 0.7) * (0.035 if sprite_name == "zombie" else 0.018)
	draw_set_transform(center + Vector2(0, bob), tilt, dimensions / texture.get_size())
	draw_texture(texture, -texture.get_size() * 0.5)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_hero_plant(pos: Vector2, scale: float) -> void:
	_draw_sunflower(pos, scale)
func _draw_hero_zombie(pos: Vector2, scale: float) -> void:
	_draw_zombie(pos, scale)

func _draw_sunflower(pos: Vector2, s: float) -> void:
	_draw_plant_stem(pos, s)
	for i in range(10):
		var a := TAU * float(i) / 10.0 + sin(animation_time * 1.7) * 0.07
		draw_circle(pos + Vector2(cos(a), sin(a)) * 27.0 * s, 11.0 * s, Color("#ffcf42"))
	draw_circle(pos, 21.0 * s, Color("#8d542c"))
	draw_circle(pos, 16.0 * s, Color("#754325"))
	draw_circle(pos + Vector2(-7, -3) * s, 3.5 * s, Color("#ffffff"))
	draw_circle(pos + Vector2(7, -3) * s, 3.5 * s, Color("#ffffff"))
	draw_circle(pos + Vector2(-6, -2) * s, 1.8 * s, Color("#242424"))
	draw_circle(pos + Vector2(8, -2) * s, 1.8 * s, Color("#242424"))
	draw_arc(pos + Vector2(0, 4) * s, 8 * s, 0.2, PI - 0.2, 16, Color("#321d16"), 2.0 * s)

func _draw_peashooter(pos: Vector2, s: float) -> void:
	_draw_plant_stem(pos, s)
	var bob := sin(animation_time * 3.0 + pos.x * 0.02) * 2.5
	var head := pos + Vector2(0, bob)
	draw_circle(head + Vector2(6, -13) * s, 24 * s, Color("#4caa43"))
	draw_circle(head + Vector2(20, -17) * s, 14 * s, Color("#327e39"))
	draw_circle(head + Vector2(23, -18) * s, 8 * s, Color("#173e2c"))
	draw_circle(head + Vector2(-2, -20) * s, 4 * s, Color("#ffffff"))
	draw_circle(head + Vector2(-1, -20) * s, 2 * s, Color("#172a1d"))
	draw_circle(pos + Vector2(-18, 3) * s, 16 * s, Color("#58b34a"))
	draw_circle(pos + Vector2(17, 7) * s, 13 * s, Color("#63bd50"))

func _draw_plant_stem(pos: Vector2, s: float) -> void:
	draw_line(pos + Vector2(0, 16) * s, pos + Vector2(0, 53) * s, Color("#387b3d"), 8.0 * s)
	draw_colored_polygon(PackedVector2Array([pos + Vector2(0, 35)*s, pos + Vector2(-28, 26)*s, pos + Vector2(-18, 43)*s]), Color("#4c9e45"))
	draw_colored_polygon(PackedVector2Array([pos + Vector2(0, 41)*s, pos + Vector2(27, 29)*s, pos + Vector2(20, 47)*s]), Color("#438c3c"))

func _draw_wallnut(pos: Vector2, s: float) -> void:
	draw_circle(pos, 27 * s, Color("#a96c37"))
	draw_circle(pos + Vector2(-7, -8) * s, 5 * s, Color("#d49a5d"))
	draw_circle(pos + Vector2(-8, -1) * s, 3 * s, Color("#ffffff"))
	draw_circle(pos + Vector2(8, -1) * s, 3 * s, Color("#ffffff"))
	draw_circle(pos + Vector2(-8, 0) * s, 1.5 * s, Color("#242424"))
	draw_circle(pos + Vector2(8, 0) * s, 1.5 * s, Color("#242424"))
	draw_arc(pos + Vector2(0, 9) * s, 7 * s, 0.3, PI - 0.3, 12, Color("#54321e"), 2 * s)

func _draw_zombie(pos: Vector2, s: float) -> void:
	var stride := sin(animation_time * 7.0 + pos.x * 0.035) * 7.0
	var arm_sway := cos(animation_time * 5.0 + pos.x * 0.02) * 4.0
	draw_line(pos + Vector2(0, 20) * s, pos + Vector2(-8 + stride, 52) * s, Color("#454d50"), 9 * s)
	draw_line(pos + Vector2(0, 20) * s, pos + Vector2(15 - stride, 50) * s, Color("#454d50"), 9 * s)
	draw_line(pos + Vector2(-5, 0) * s, pos + Vector2(-31, 16 + arm_sway) * s, Color("#596c60"), 8 * s)
	draw_line(pos + Vector2(7, 0) * s, pos + Vector2(30, 11 - arm_sway) * s, Color("#596c60"), 8 * s)
	draw_circle(pos, 25 * s, Color("#91a88a"))
	draw_circle(pos + Vector2(-8, -4) * s, 5 * s, Color("#ffffff"))
	draw_circle(pos + Vector2(9, -4) * s, 5 * s, Color("#ffffff"))
	draw_circle(pos + Vector2(-7, -3) * s, 2 * s, Color("#252525"))
	draw_circle(pos + Vector2(10, -3) * s, 2 * s, Color("#252525"))
	draw_rect(Rect2(pos + Vector2(-17, 16) * s, Vector2(34, 20) * s), Color("#777d86"))
	draw_rect(Rect2(pos + Vector2(-7, 20) * s, Vector2(14, 4) * s), Color("#f5e7c4"))

func _draw_end_screen(size: Vector2) -> void:
	draw_style_box(_panel_style(Color("#f7f0d7"), Color("#70472d")), Rect2(size.x * 0.2, size.y * 0.25, size.x * 0.6, size.y * 0.5))
	var heading := _tr("THE GARDEN IS SAFE!", "باغ نجات پیدا کرد!") if screen == "won" else _tr("TRY AGAIN, GARDEN KEEPER!", "دوباره تلاش کن باغبان!")
	_draw_text(heading, Vector2(size.x * 0.2, size.y * 0.43), size.x * 0.6, 34, Color("#3e713a"))
	start_rect = Rect2(size.x * 0.38, size.y * 0.55, size.x * 0.24, 58)
	_draw_button(start_rect, _tr("PLAY AGAIN", "بازی دوباره"), Color("#5b9e45"))

func _draw_text(value: String, pos: Vector2, width: float, size: int, color: Color, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER) -> void:
	var font := ThemeDB.fallback_font
	if font:
		draw_string(font, pos, value, align, width, size, color)

func _draw_button(rect: Rect2, label: String, color: Color) -> void:
	draw_style_box(_panel_style(color, Color("#6f5134")), rect)
	_draw_text(label, Vector2(rect.position.x, rect.position.y + rect.size.y * 0.64), rect.size.x, 19, Color("#283c2b"))

func _panel_style(fill: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(4)
	style.set_corner_radius_all(18)
	style.shadow_color = Color(0, 0, 0, 0.16)
	style.shadow_size = 5
	return style

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_handle_tap(event.position)
	elif event is InputEventScreenTouch and event.pressed:
		_handle_tap(event.position)

func _handle_tap(pos: Vector2) -> void:
	var size := get_viewport_rect().size
	if screen == "menu":
		if start_rect.has_point(pos):
			_start_game()
		elif language_rect.has_point(pos):
			language = "en" if language == "fa" else "fa"
		elif environment_rect.has_point(pos):
			environment_index = (environment_index + 1) % ENVIRONMENTS.size()
		queue_redraw()
		return
	if screen == "won" or screen == "lost":
		if start_rect.has_point(pos):
			_start_game()
		return
	if screen != "game":
		return
	for i in range(card_rects.size()):
		if card_rects[i].has_point(pos):
			selected_plant = ["sun", "shooter", "wall"][i]
			queue_redraw()
			return
	if editor_rect.has_point(pos):
		editor_mode = not editor_mode
		queue_redraw()
		return
	if save_rect.has_point(pos):
		_save_map()
		return
	if pos.y < board.position.y or pos.y > board.end.y or pos.x < board.position.x or pos.x > board.end.x:
		return
	var col := clampi(int((pos.x - board.position.x) / (board.size.x / COLS)), 0, COLS - 1)
	var row := clampi(int((pos.y - board.position.y) / (board.size.y / ROWS)), 0, ROWS - 1)
	var index := row * COLS + col
	if editor_mode:
		map_tiles[index] = (map_tiles[index] + 1) % 3
		queue_redraw()
		return
	for plant in plants:
		if plant.row == row and plant.col == col:
			return
	var costs := {"sun": 50, "shooter": 100, "wall": 75}
	var cost: int = costs[selected_plant]
	if sun < cost:
		return
	sun -= cost
	var x := board.position.x + (col + 0.5) * board.size.x / COLS
	var y := board.position.y + (row + 0.55) * board.size.y / ROWS
	plants.append({"type": selected_plant, "row": row, "col": col, "x": x, "y": y, "hp": 100.0, "cooldown": 1.0})
	queue_redraw()

func _start_game() -> void:
	screen = "game"
	sun = 150
	elapsed = 0.0
	spawn_clock = 0.0
	sun_clock = 0.0
	editor_mode = false
	plants.clear()
	zombies.clear()
	bullets.clear()
	queue_redraw()

func _spawn_zombie() -> void:
	var row := randi_range(0, ROWS - 1)
	zombies.append({"row": row, "x": board.end.x + 35.0, "y": board.position.y + (row + 0.55) * board.size.y / ROWS, "hp": 5.0 + elapsed * 0.04, "speed": randf_range(24.0, 34.0) + elapsed * 0.08})

func _save_map() -> void:
	var file := FileAccess.open("user://custom_garden_map.json", FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify({"rows": ROWS, "columns": COLS, "tiles": map_tiles}))
		file.close()

func _load_map() -> void:
	map_tiles.resize(ROWS * COLS)
	map_tiles.fill(0)
	if FileAccess.file_exists("user://custom_garden_map.json"):
		var file := FileAccess.open("user://custom_garden_map.json", FileAccess.READ)
		if file:
			var parsed = JSON.parse_string(file.get_as_text())
			if parsed is Dictionary and parsed.get("tiles", []).size() == ROWS * COLS:
				map_tiles = parsed.tiles

func _environment_fa() -> String:
	return ["روز", "شب", "استخر", "مه", "پشت‌بام"][environment_index]

func _tr(english: String, persian: String) -> String:
	return persian if language == "fa" else english
