extends RefCounted

const PIXEL_FONT: Font = preload("res://assets/ui/pixel_font.fnt")

const PALETTE := {
	".": Color(0, 0, 0, 0),
	"O": Color("#381E12"),
	"W": Color("#FFF8E7"),
	"C": Color("#F6E8C8"),
	"Y": Color("#FFD449"),
	"L": Color("#FFF1A8"),
	"A": Color("#E8A338"),
	"B": Color("#8C5230"),
	"D": Color("#5A3B28"),
	"G": Color("#4B8B59"),
	"H": Color("#7EC48D"),
	"S": Color("#B6C9E8"),
	"M": Color("#8BA3CE"),
	"R": Color("#D96248"),
}

static var _icon_cache: Dictionary = {}


static func create_theme() -> Theme:
	var theme := Theme.new()
	theme.default_font = PIXEL_FONT
	theme.default_font_size = 16
	return theme


static func _make_box(bg: Color, border_top: Color, border_bottom: Color, bottom_w: int = 3, side_w: int = 2, radius: int = 4, pad_x: int = 8, pad_y: int = 4) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_width_left = side_w
	sb.border_width_top = side_w
	sb.border_width_right = side_w
	sb.border_width_bottom = bottom_w
	sb.border_color = border_top
	sb.shadow_color = border_bottom
	sb.shadow_size = 0
	sb.shadow_offset = Vector2(0, 1)
	sb.corner_radius_top_left = radius
	sb.corner_radius_top_right = radius
	sb.corner_radius_bottom_left = radius
	sb.corner_radius_bottom_right = radius
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	return sb


static func make_espresso_pill() -> StyleBoxFlat:
	var sb := _make_box(Color(0.18, 0.11, 0.08, 0.94), Color("#5A3B28"), Color("#140B07"), 3, 2, 4, 8, 4)
	return sb


static func make_espresso_button(hovered: bool = false, pressed: bool = false) -> StyleBoxFlat:
	var bg := Color("#3D261B") if hovered else Color(0.18, 0.11, 0.08, 0.94)
	if pressed:
		bg = Color("#24150F")
	var bottom_w := 2 if pressed else 4
	return _make_box(bg, Color("#5A3B28"), Color("#140B07"), bottom_w, 2, 4, 6, 4)


static func make_card_style() -> StyleBoxFlat:
	return _make_box(Color("#FFF8E7"), Color("#C5AD82"), Color("#A88D60"), 3, 2, 4, 8, 6)


static func make_icon_slot() -> StyleBoxFlat:
	return _make_box(Color("#F0E0BC"), Color("#5E3A24"), Color("#452414"), 2, 2, 4, 4, 4)


static func make_cream_button(hovered: bool = false, pressed: bool = false) -> StyleBoxFlat:
	var bg := Color("#FFF3D8") if hovered else Color("#F6E8C8")
	if pressed:
		bg = Color("#E8D6B0")
	var bottom_w := 2 if pressed else 4
	return _make_box(bg, Color("#452414"), Color("#2E170B"), bottom_w, 2, 4, 10, 4)


static func make_caramel_button(hovered: bool = false, pressed: bool = false) -> StyleBoxFlat:
	var bg := Color("#ECA949") if hovered else Color("#DF9F42")
	if pressed:
		bg = Color("#C9872B")
	var bottom_w := 2 if pressed else 4
	return _make_box(bg, Color("#452414"), Color("#2E170B"), bottom_w, 2, 4, 10, 4)


static func make_green_button(hovered: bool = false, pressed: bool = false) -> StyleBoxFlat:
	var bg := Color("#5A9E68") if hovered else Color("#4B8B59")
	if pressed:
		bg = Color("#3D7449")
	var bottom_w := 2 if pressed else 4
	return _make_box(bg, Color("#23422A"), Color("#162B1B"), bottom_w, 2, 4, 8, 4)


static func make_disabled_button() -> StyleBoxFlat:
	return _make_box(Color("#DDD0B8"), Color("#9E8B70"), Color("#87735A"), 2, 2, 4, 8, 4)


static func make_danger_button(hovered: bool = false, pressed: bool = false) -> StyleBoxFlat:
	var bg := Color("#DB6148") if hovered else Color("#C85038")
	if pressed:
		bg = Color("#A63C28")
	var bottom_w := 2 if pressed else 4
	return _make_box(bg, Color("#452414"), Color("#2E170B"), bottom_w, 2, 4, 10, 6)


static func make_progress_bg() -> StyleBoxFlat:
	return _make_box(Color("#2B180F"), Color("#5A3B28"), Color("#140B07"), 2, 2, 3, 0, 0)


static func make_progress_fill() -> StyleBoxFlat:
	return _make_box(Color("#E8A338"), Color("#FFD449"), Color("#A66718"), 1, 1, 2, 0, 0)


static func icon_slider_knob(highlighted: bool = false) -> ImageTexture:
	var key := "slider_knob_hi" if highlighted else "slider_knob"
	var fill := "Y" if highlighted else "C"
	var hi := "L" if highlighted else "W"
	var edge := "A" if highlighted else "C"
	return _make_pixel_icon(key, [
		"................",
		"....OOOOOOOO....",
		"...O" + hi + hi + hi + hi + hi + hi + hi + hi + "O...",
		"..O" + hi + hi + fill + fill + fill + fill + fill + fill + hi + "O..",
		".O" + hi + fill + fill + fill + fill + fill + fill + fill + fill + edge + "O.",
		".O" + fill + fill + fill + fill + fill + fill + fill + fill + fill + edge + "O.",
		".O" + fill + fill + fill + fill + fill + fill + fill + fill + fill + edge + "O.",
		".O" + fill + fill + fill + fill + fill + fill + fill + fill + fill + edge + "O.",
		".O" + fill + fill + fill + fill + fill + fill + fill + fill + fill + edge + "O.",
		".O" + fill + fill + fill + fill + fill + fill + fill + fill + fill + edge + "O.",
		".O" + edge + edge + edge + edge + edge + edge + edge + edge + edge + edge + "O.",
		"..O" + edge + edge + edge + edge + edge + edge + edge + edge + "O..",
		"...OOOOOOOOOO...",
		"................",
		"................",
		"................",
	])


static func style_audio_slider(slider: HSlider) -> void:
	var track := make_progress_bg()
	track.content_margin_top = 4
	track.content_margin_bottom = 4
	var fill := make_progress_fill()
	fill.content_margin_top = 4
	fill.content_margin_bottom = 4
	slider.add_theme_stylebox_override("slider", track)
	slider.add_theme_stylebox_override("grabber_area", fill)
	slider.add_theme_stylebox_override("grabber_area_highlight", fill)
	slider.add_theme_icon_override("grabber", icon_slider_knob(false))
	slider.add_theme_icon_override("grabber_highlight", icon_slider_knob(true))


static func _make_pixel_icon(key: String, rows: Array[String]) -> ImageTexture:
	if _icon_cache.has(key):
		return _icon_cache[key]
	var h := rows.size()
	var w := rows[0].length()
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in range(h):
		var row: String = rows[y]
		for x in range(w):
			img.set_pixel(x, y, PALETTE.get(row.substr(x, 1), Color(0, 0, 0, 0)))
	var tex := ImageTexture.create_from_image(img)
	_icon_cache[key] = tex
	return tex


static func icon_sun() -> ImageTexture:
	return _make_pixel_icon("sun", [
		".......YY.......",
		"..Y....YY....Y..",
		"...Y..OOOO..Y...",
		"....OOYYYYOO....",
		"...OYYLLYYYYO...",
		"..OYYLYYYYYYYO..",
		"YYOYYYYYYYYYYOYY",
		"YYOYYYYYYYYYYOYY",
		"..OYYYYYYYYYYO..",
		"...OYYYYYYYYO...",
		"....OOYYYYOO....",
		"...Y..OOOO..Y...",
		"..Y....YY....Y..",
		".......YY.......",
		"................",
		"................",
	])


static func icon_moon() -> ImageTexture:
	return _make_pixel_icon("moon", [
		"......OOOO......",
		"....OOSSSSOO....",
		"...OSSLSSSSSO...",
		"..OSSSOOOOOSSO..",
		"..OSSOM....OO...",
		".OSSO...........",
		".OSSO...........",
		".OSSO...........",
		".OSSOM..........",
		"..OSSOOOO.......",
		"..OSSMMMMSSO....",
		"...OSSMMMMMMO...",
		"....OOMMMMOO....",
		"......OOOO......",
		"................",
		"................",
	])


static func icon_chair() -> ImageTexture:
	return _make_pixel_icon("chair", [
		"................",
		"...OOOOOOOOOO...",
		"...OCCCCCCCCO...",
		"...OBBBBBBBBO...",
		"...OOOOOOOOOO...",
		"....OO....OO....",
		"....OO....OO....",
		"..OOOOOOOOOOOO..",
		"..OCCAAAAAAACO..",
		"..OBBBBBBBBBBO..",
		"..OOOOOOOOOOOO..",
		"...OO......OO...",
		"...OO......OO...",
		"...OO......OO...",
		"...OO......OO...",
		"................",
	])


static func icon_chair_light() -> ImageTexture:
	return _make_pixel_icon("chair_light", [
		"................",
		"...CCCCCCCCCC...",
		"...CWWWWWWWWC...",
		"...CAAAAAAAAO...",
		"....CC....CC....",
		"....CC....CC....",
		"..CCCCCCCCCCCC..",
		"..CWWWWWWWWWWC..",
		"..CAAAAAAAAAAC..",
		"...CC......CC...",
		"...CC......CC...",
		"...CC......CC...",
		"...CC......CC...",
		"................",
		"................",
		"................",
	])


static func icon_coin() -> ImageTexture:
	return _make_pixel_icon("coin", [
		"................",
		"....OOOOOOOO....",
		"..OOYYYYYYYYOO..",
		".OYYLLYYYYYYYYO.",
		".OYLYYYAAYYYYYO.",
		"OYYYYYAYYAYYYYYO",
		"OYYYYYAYYAYYYYYO",
		"OYYYYYAYYAYYYYYO",
		"OYYYYYAYYAYYYYYO",
		".OYYYYYAAYYYYYO.",
		".OYYYYYYYYSSYYO.",
		"..OOYYYYSSSSOO..",
		"....OOOOOOOO....",
		"................",
		"................",
		"................",
	])


static func icon_reset() -> ImageTexture:
	return _make_pixel_icon("reset", [
		"................",
		".....OOOOOO.....",
		"...OOCCCCCCOO...",
		"..OCCOOOOOOCCO..",
		".OCCO......OCCOO",
		".OCO.......OCCCO",
		".OCO......OOOOOO",
		".OCO............",
		".OCO............",
		".OCCO......OO...",
		"..OCCOOOOOOCCO..",
		"...OOCCCCCCOO...",
		".....OOOOOO.....",
		"................",
		"................",
		"................",
	])


static func icon_book() -> ImageTexture:
	return _make_pixel_icon("book", [
		"................",
		"..OOOOOOOOOOOO..",
		".OCCCCCCCCCCCCO.",
		".OCBBBBBBBBBBCO.",
		".OCBWWWWWWWWBCO.",
		".OCBWCCCCCCWBCO.",
		".OCBWWWWWWWWBCO.",
		".OCBWCCCCCCWBCO.",
		".OCBWWWWWWWWBCO.",
		".OCBWCCAAAAWBCO.",
		".OCBWWWWWWWWBCO.",
		".OCBBBBBBBBBBCO.",
		".OCCCCCCCCCCCCO.",
		"..OOOOOOOOOOOO..",
		"................",
		"................",
	])


static func icon_cup() -> ImageTexture:
	return _make_pixel_icon("cup", [
		"......W..W......",
		".....W....W.....",
		"................",
		"..OOOOOOOOOOO...",
		"..OCCCCCCCCCRO..",
		"..OCBBBBBBBCROO.",
		"..OCBBBBBBBCOCO.",
		"..OCCCCCCCCCOCO.",
		"..OCCCCCCCCCOO..",
		"...OCCCCCCCO....",
		"....OOOOOOO.....",
		".OOOOOOOOOOOOO..",
		".OCCCCCCCCCCCO..",
		"..OOOOOOOOOOO...",
		"................",
		"................",
	])


static func icon_cookie() -> ImageTexture:
	return _make_pixel_icon("cookie", [
		"................",
		".....OOOOOO.....",
		"...OOCCCCCCOO...",
		"..OCCOCCCCOCCO..",
		".OCCCCCAACCCCCO.",
		".OCCOCCCCCCOCCO.",
		".OCCCCCCACCCCCO.",
		".OCCACCCCCCOCCO.",
		".OCCCCOCCACCCCO.",
		"..OCCCCCCCCCCO..",
		"...OOCCCCCCOO...",
		".....OOOOOO.....",
		"................",
		"................",
		"................",
		"................",
	])


static func icon_gear() -> ImageTexture:
	return _make_pixel_icon("gear", [
		"......OOOO......",
		"......OCCO......",
		"..OO..OCCO..OO..",
		".OCCOOCCCCOOCCO.",
		".OCCCCCCCCCCCCO.",
		"...OCCOOOOCCO...",
		".OOCCO....OCCOO.",
		".OCCO......OCCO.",
		".OCCO......OCCO.",
		".OOCCO....OCCOO.",
		"...OCCOOOOCCO...",
		".OCCCCCCCCCCCCO.",
		".OCCOOCCCCOOCCO.",
		"..OO..OCCO..OO..",
		"......OCCO......",
		"......OOOO......",
	])


static func icon_tap() -> ImageTexture:
	return _make_pixel_icon("tap", [
		"......OOOO......",
		".....OYYYYO.....",
		"......OOOO......",
		".....OOOOOO.....",
		".....OCCCCO.....",
		".....OCCCCO.....",
		".....OCCCCOOO...",
		"...OOOCCCCOCCO..",
		"..OCCOCCCCOCCOO.",
		"..OCCCCCCCCCCCO.",
		"..OCCCCCCCCCCCO.",
		"...OCCCCCCCCCO..",
		"....OCCCCCCCO...",
		".....OOOOOOO....",
		"................",
		"................",
	])


static func icon_lock() -> ImageTexture:
	return _make_pixel_icon("lock", [
		".....OOOOOO.....",
		"....OCCCCCCOO...",
		"...OCCOOOOOCCO..",
		"...OCO.....OCO..",
		"...OCO.....OCO..",
		"..OOOOOOOOOOOO..",
		"..OAAAAAAAAAAO..",
		"..OAAAAOOAAAAO..",
		"..OAAAAOOAAAAO..",
		"..OAAAOOOOAAAO..",
		"..OAAAAOOAAAAO..",
		"..OAAAAAAAAAAO..",
		"..OOOOOOOOOOOO..",
		"................",
		"................",
		"................",
	])


static func icon_calendar() -> ImageTexture:
	return _make_pixel_icon("calendar", [
		"...OO......OO...",
		"...OO......OO...",
		".OOOOOOOOOOOOOO.",
		".ORRRRRRRRRRRRO.",
		".ORRRRRRRRRRRRO.",
		".OOOOOOOOOOOOOO.",
		".OWWWWWWWWWWWWO.",
		".OWCCWWCCWWCCWO.",
		".OWWWWWWWWWWWWO.",
		".OWCCWWGGWWCCWO.",
		".OWWWWWWWWWWWWO.",
		".OWCCCCCCCCCCWO.",
		".OOOOOOOOOOOOOO.",
		"................",
		"................",
		"................",
	])
