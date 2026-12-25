extends Node2D

class Option:
	var x: int
	var y: int
	var w: int
	var h: int
	var text: String
	var hover: bool
	var is_save_file: bool
	var save_file_num: int = - 1
	var save_file_num_solved: int
	var clickable: bool
	var has_color: bool
	var color: Color
	func _init(_x, _y, _w, _h, _text, _clickable = true, _has_color = false, _color = null):
		self.x = _x
		self.y = _y
		self.w = _w
		self.h = _h
		self.text = _text
		self.clickable = _clickable
		self.has_color = _has_color
		if self.has_color:
			self.color = _color
var options: Array
const option_default_color = Color(1, 1, 1, 0)
const option_hover_color = Color(1, 1, 1, 0.35)

enum M{
	Pause, 
	Settings, 
	Credits, 
}
var menu = M.Pause


const ts = 64
var cam_w = ts * 32
var cam_h = ts * 18

onready var world = get_parent()
onready var achievements = get_parent().get_node("achievements")
var font: DynamicFont
var latin_font: DynamicFont
onready var logo_texture = load("res://images/logo.png")
var logo_h_to_w = 1280.0 / 410.0


func populate_options():
	options.clear()
	var w = ts * 12
	var h = ts * 1.5
	var x = cam_w / 2 - w / 2
	var y = h * 2
	if menu == M.Pause:
		
		
		var save_files_num_solved = []
		var any_non_empty = false
		var f = File.new()
		for save_file_path in world.save_file_paths:
			if f.file_exists(save_file_path):
				any_non_empty = true
				f.open(save_file_path, File.READ)
				while not f.eof_reached():
					var line = f.get_line()
					var args = line.split(" ")
					if args[0] == "num_solved":
						var num_solved = int(args[1])
						save_files_num_solved.append(num_solved)
						if num_solved > 0:
							any_non_empty = true
						break
				f.close()
			else:
				save_files_num_solved.append(0)
				
		if world.chose_save_file:
			options.append(Option.new(x, y, w, h, "继续游戏"))
		y += h
		options.append(Option.new(x, y, w, h, "设置"))
		y += h
		options.append(Option.new(x, y, w, h, "制作人员"))
		
		
		if any_non_empty or true:
			y += h
			y += h
			for i in range(len(world.save_file_paths)):
				var option_name = "存档 " + str(i + 1)
				var num_solved = save_files_num_solved[i]
				if num_solved == 0:
					option_name += " - 空"
				else:
					option_name += " - " + str(num_solved) + "/" + str(world.num_puzzles)
				var op = Option.new(x, y, w, h, option_name)
				op.save_file_num = i
				op.save_file_num_solved = num_solved
				op.is_save_file = true
				options.append(op)
				
				if num_solved != 0:
					op = Option.new(x + w + 64, y, 256, h, "删除")
					op.save_file_num = i
					options.append(op)
				
				y += h
		y += h
		options.append(Option.new(x, y, w, h, "退出游戏"))
	
	elif menu == M.Settings:
		y -= h
		options.append(Option.new(x, y, w, h, "全屏"))
		y += h
		options.append(Option.new(x, y, w, h, "垂直同步"))
		y += h
		options.append(Option.new(x, y, w, h, "减少视觉效果"))
		y += h
		options.append(Option.new(x, y, w, h, "行走速度"))
		y += h
		options.append(Option.new(x, y, w, h, "主音量", false))
		options.append(Option.new(cam_w / 2 + 300, y, h, h, "master-"))
		options.append(Option.new(cam_w / 2 + 300 + h, y, h, h, "master+"))
		y += h
		options.append(Option.new(x, y, w, h, "音乐音量", false))
		options.append(Option.new(cam_w / 2 + 300, y, h, h, "music-"))
		options.append(Option.new(cam_w / 2 + 300 + h, y, h, h, "music+"))
		y += h
		options.append(Option.new(x, y, w, h, "环境音量", false))
		options.append(Option.new(cam_w / 2 + 300, y, h, h, "ambiance-"))
		options.append(Option.new(cam_w / 2 + 300 + h, y, h, h, "ambiance+"))
		y += h
		options.append(Option.new(x, y, w, h, "音效音量", false))
		options.append(Option.new(cam_w / 2 + 300, y, h, h, "sfx-"))
		options.append(Option.new(cam_w / 2 + 300 + h, y, h, h, "sfx+"))
		y += h
		
		
		y += h
		options.append(Option.new(x, y, w, h, "返回"))
	
	elif menu == M.Credits:
		y += h
		y += h
		y += h
		y += h
		options.append(Option.new(cam_w / 2 + 220, y, w, h, "Patrick Traynor 的网站", true, true, Color(224 / 255.0, 178 / 255.0, 105 / 255.0)))
		y += h
		options.append(Option.new(cam_w / 2 + 220, y, w, h, "Brendan Julian 的网站", true, true, Color(67 / 255.0, 183 / 255.0, 150 / 255.0)))
		y += h
		options.append(Option.new(cam_w / 2 + 230, y, w, h, "购买原声音乐", true, true, Color(149 / 255.0, 187 / 255.0, 237 / 255.0)))
		y += h
		options.append(Option.new(cam_w / 2 + 220, y, w, h, "CosmOS 9 网站", true, true, Color(167 / 255.0, 137 / 255.0, 214 / 255.0)))
		y += h
		options.append(Option.new(cam_w / 2 + 220, y, w, h, "返回"))
	
	
	var mouse = get_global_mouse_position().floor()
	for op in options:
		op.hover = point_in_rect(mouse.x, mouse.y, op.x, op.y, op.w, op.h)

func point_in_rect(px, py, x, y, w, h):
	return px >= x and px < x + w and py >= y and py < y + h

func menu_back():
	if menu == M.Settings or menu == M.Credits:
		menu = M.Pause
		populate_options()
	elif menu == M.Pause and world.chose_save_file:
		world.state = world.S.Idle
		options.clear()



func menu_process():
	var mouse = get_global_mouse_position().floor()
	
	for op in options:
		if not op.clickable: continue
		op.hover = point_in_rect(mouse.x, mouse.y, op.x, op.y, op.w, op.h)
		if op.hover and Input.is_action_just_pressed("mouseleft"):
			world.play_sound("menu_click")
			if op.text == "继续游戏":
				world.state = world.S.Idle
				options.clear()
			elif op.text == "设置":
				menu = M.Settings
				populate_options()
			elif op.text == "制作人员":
				menu = M.Credits
				populate_options()
			elif op.text == "退出游戏":
				get_tree().quit()
			elif op.text == "返回":
				menu_back()
			elif op.text == "删除":
				for o in options:
					if o.text == "确定要删除吗？" or o.text == "真的确定吗？":
						o.text = "删除"
				op.text = "确定要删除吗？"
			elif op.text == "确定要删除吗？":
				op.text = "真的确定吗？"
			elif op.text == "真的确定吗？":
				var d = Directory.new()
				d.remove(world.save_file_paths[op.save_file_num])
				if op.save_file_num == world.save_file_num:
					world.init_world()
				populate_options()
			elif op.save_file_num != - 1:
				var skip_load = not world.chose_save_file and op.save_file_num_solved == 0
				world.save_file_num = op.save_file_num
				world.chose_save_file = true
				if not skip_load:
					world.init_world()
				world.state = world.S.Idle
				
			elif op.text == "全屏":
				OS.window_fullscreen = not OS.window_fullscreen
				world.save_prefs()
			elif op.text == "垂直同步":
				OS.vsync_enabled = not OS.vsync_enabled
				world.save_prefs()
			elif op.text == "减少视觉效果":
				world.reduce_visual_effects = not world.reduce_visual_effects
				var s = get_node("../space_shader")
				s.visible = not world.reduce_visual_effects;
				world.save_prefs()
			elif op.text == "行走速度":
				world.slow_walking_speed = not world.slow_walking_speed
				world.save_prefs()
			elif op.text == "master+":
				tweak_master_volume(0.1)
			elif op.text == "master+":
				tweak_master_volume(0.1)
			elif op.text == "master-":
				tweak_master_volume( - 0.1)
			elif op.text == "music+":
				tweak_music_volume(0.1)
			elif op.text == "music-":
				tweak_music_volume( - 0.1)
			elif op.text == "ambiance+":
				tweak_ambiance_volume(0.1)
			elif op.text == "ambiance-":
				tweak_ambiance_volume( - 0.1)
			elif op.text == "sfx+":
				tweak_sfx_volume(0.1)
			elif op.text == "sfx-":
				tweak_sfx_volume( - 0.1)
			elif op.text == "Patrick Traynor 的网站":
				
				OS.shell_open("https://cwpat.me/about")
			elif op.text == "Brendan Julian 的网站":
				
				OS.shell_open("https://www.instagram.com/Banana.Pancake_Brendan_Julian/")
			elif op.text == "CosmOS 9 网站":
				
				OS.shell_open("https://www.cosmos9bundle.com")
			elif op.text == "购买原声音乐":
				
				OS.shell_open("https://bannnapancake.bandcamp.com/track/linelith")
				pass
			elif op.text == "重置成就（调试）":
				if world.steam_init:
					Steam.clear_achievement(achievements.ACH_ALL_SOLVED)
					Steam.clear_achievement(achievements.ACH_SOME_SOLVED)
					Steam.clear_achievement(achievements.ACH_SPACE)
			break
			
	
	if Input.is_action_just_pressed("ui_cancel"):
		world.play_sound("menu_click")
		menu_back()
		
	update()

func tweak_master_volume(delta):
	world.master_volume += delta
	world.master_volume = clamp(world.master_volume, 0, 1)
	world.update_bus_volume(world.master_bus_index, world.master_volume)
	world.save_prefs()
func tweak_music_volume(delta):
	world.music_volume += delta
	world.music_volume = clamp(world.music_volume, 0, 1)
	world.update_bus_volume(world.music_bus_index, world.music_volume)
	world.save_prefs()
func tweak_ambiance_volume(delta):
	world.ambiance_volume += delta
	world.ambiance_volume = clamp(world.ambiance_volume, 0, 1)
	world.update_bus_volume(world.ambiance_bus_index, world.ambiance_volume)
	world.save_prefs()
func tweak_sfx_volume(delta):
	world.sfx_volume += delta
	world.sfx_volume = clamp(world.sfx_volume, 0, 1)
	world.update_bus_volume(world.sfx_bus_index, world.sfx_volume)
	world.save_prefs()

func on_off_string(b):
	if b: return "开启"
	return "关闭"
	
func walk_speed_string():
	if world.slow_walking_speed: return "慢速"
	return "正常"

func _draw():
	if world.state != world.S.Menu:
		return
	
	
	draw_rect(Rect2(0, 0, cam_w, cam_h), Color(0, 0, 0, 0.83))
	
	if menu == M.Pause and not world.chose_save_file:
		var h = 192
		var w = h * logo_h_to_w
		draw_texture_rect(logo_texture, Rect2(cam_w / 2 - w / 2, 74, w, h), false)
	if menu == M.Credits:
		var h = 160
		var w = h * logo_h_to_w
		draw_texture_rect(logo_texture, Rect2(ts * 1, 44, w, h), false)
		
	for op in options:
		
		
		if op.clickable:
			var rect_color = option_default_color
			if op.hover: rect_color = option_hover_color
			draw_rect(Rect2(op.x, op.y, op.w, op.h), rect_color)
			
		var text = op.text
			
		var text_color = Color.white
		if text == "确定要删除吗？" or text == "真的确定吗？":
			text_color = Color.red
		if op.has_color:
			text_color = op.color
		
		if op.text == "全屏":
			text += "：" + on_off_string(OS.window_fullscreen)
		elif op.text == "垂直同步":
			text += "：" + on_off_string(OS.vsync_enabled)
		elif op.text == "减少视觉效果":
			text += "：" + on_off_string(world.reduce_visual_effects)
		elif op.text == "行走速度":
			text += "：" + walk_speed_string()
		elif op.text == "主音量":
			text += "：" + str(world.master_volume * 100) + "%"
		elif op.text == "音乐音量":
			text += "：" + str(world.music_volume * 100) + "%"
		elif op.text == "环境音量":
			text += "：" + str(world.ambiance_volume * 100) + "%"
		elif op.text == "音效音量":
			text += "：" + str(world.sfx_volume * 100) + "%"
		elif op.text == "master+" or op.text == "music+" or op.text == "ambiance+" or op.text == "sfx+":
			text = "+"
		elif op.text == "master-" or op.text == "music-" or op.text == "ambiance-" or op.text == "sfx-":
			text = "-"
		
		
		var size = font.get_string_size(text)
		draw_string(font, Vector2(op.x + op.w / 2 - size.x / 2, op.y + 65), text, text_color)
			
		if op.is_save_file and world.save_file_num == op.save_file_num:
			draw_string(font, Vector2(op.x + 20, op.y + 65), ">>>", Color.white)
			
	if menu == M.Credits:
		var cx = ts * 1.5
		var cy = ts * 3.5
		var dy = ts * 1
		var dx = 400
		
		cy += dy
		draw_string(font, Vector2(cx, cy), "游戏制作：Patrick Traynor", Color.white)
		cy += dy
		draw_string(font, Vector2(cx, cy), "声音设计与音乐：Brendan Julian", Color.white)
		cy += dy
		draw_string(font, Vector2(cx, cy), "收录于 CosmOS 9 合辑", Color.white)
		
		cy += dy
		cy += dy
		draw_string(font, Vector2(cx, cy), "测试人员：", Color.white)
		cy += dy
		
		draw_string(latin_font, Vector2(cx, cy), "carrie z", Color.white)
		cy += dy
		draw_string(latin_font, Vector2(cx, cy), "Chris Traynor", Color.white)
		cy += dy
		draw_string(latin_font, Vector2(cx, cy), "Fernando Garcia", Color.white)
		cy += dy
		draw_string(latin_font, Vector2(cx, cy), "FishTaod", Color.white)
		cy += dy
		draw_string(latin_font, Vector2(cx, cy), "Jack Lance", Color.white)
		
		
		cx += dx
		cy -= dy * 4
		
		draw_string(latin_font, Vector2(cx, cy), "Jake Eakle", Color.white)
		cy += dy
		draw_string(latin_font, Vector2(cx, cy), "Le Slo", Color.white)
		cy += dy
		draw_string(latin_font, Vector2(cx, cy), "Max Clark", Color.white)
		cy += dy
		draw_string(latin_font, Vector2(cx, cy), "Marcel Oyuela-Bonzani", Color.white)
		cy += dy
		draw_string(latin_font, Vector2(cx, cy), "Mokesmoe", Color.white)
		
		cx += dx
		cy -= dy * 4
		
		draw_string(latin_font, Vector2(cx, cy), "Naloa", Color.white)
		cy += dy
		draw_string(latin_font, Vector2(cx, cy), "pieceofcheese87", Color.white)
		cy += dy
		draw_string(latin_font, Vector2(cx, cy), "Ricky Zhou", Color.white)
		
		cx -= dx * 2
		cy += dy
		cy += dy
		cy += dy
		cy += dy
		
		draw_string(font, Vector2(cx, cy), "使用 Godot 引擎制作", Color.white)
		cy += dy
		draw_string(font, Vector2(cx, cy), "原版字体：Bombardier（Apostrophic Laboratories）", Color.white)
		cy += dy
		draw_string(font, Vector2(cx, cy), "中文字体：站酷快乐体（ZCOOL KuaiLe）", Color.white)
		cy += dy
