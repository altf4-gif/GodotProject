extends Control

## Fullscreen in-game Frutiger Aero site ("Расчёт прибыли: НДС 22% и УСН 6%").
## Recreates the content and interactive calculator of holo_site/index.html
## natively with Godot Control nodes, so the site opens right inside the game
## (opened with E near the hologram, closed with Esc or the window button).

signal close_requested

const UI_FONT_PATH := "res://holo_site/segoe-ui.ttf"
const BACKDROP_PATH := "res://holo_site/back1.webp"
const LANDSCAPE_PATH := "res://holo_site/png/aero_landscape.png"

const TEXT_DARK := Color(0.035, 0.17, 0.33)
const TEXT_MUTED := Color(0.16, 0.34, 0.52)
const TEXT_LIGHT := Color(0.95, 0.99, 1.0)
const RUBY := Color(0.80, 0.22, 0.31)
const EMERALD := Color(0.10, 0.62, 0.38)
const COBALT := Color(0.07, 0.40, 0.76)
const AQUA := Color(0.08, 0.60, 0.80)
const ORANGE := Color(1.0, 0.62, 0.16)

const PRICES := [250, 500, 1000, 2500, 5000]
const QUANTITIES := [1, 100, 1000]
const TAX_NDS := 22.0 / 122.0
const TAX_USN := 0.06

const PLATFORMS := [
	{
		"key": "site_cc", "name": "Сайт C&C", "rate": 0.01, "icon": "",
		"color": Color(0.20, 0.72, 0.32),
	},
	{
		"key": "site_fbs", "name": "Сайт FBS", "rate": 0.05,
		"icon": "res://holo_site/png/fbs.png", "color": Color(0.18, 0.70, 0.48),
	},
	{
		"key": "site_fbo", "name": "Сайт FBO", "rate": 0.12,
		"icon": "res://holo_site/png/fbo.png", "color": Color(0.10, 0.63, 0.83),
	},
	{
		"key": "av", "name": "Авито", "rate": 0.07,
		"icon": "res://holo_site/png/avito.png", "color": Color(0.20, 0.62, 0.86),
	},
	{
		"key": "ya", "name": "Яндекс Маркет", "rate": 0.08,
		"icon": "res://holo_site/png/yandex.png", "color": Color(0.20, 0.68, 0.50),
	},
	{
		"key": "ozon", "name": "Ozon", "rate": 0.15,
		"icon": "res://holo_site/png/ozon.png", "color": Color(0.10, 0.52, 0.86),
	},
	{
		"key": "wb", "name": "Wildberries", "rate": 0.20,
		"icon": "res://holo_site/png/wb.png", "color": Color(0.74, 0.25, 0.70),
	},
]

const RATING_ROWS := [
	{
		"rank": "1", "name": "Свой сайт C&C", "rate": "1%", "icon": "",
		"plus": "Максимальная прибыль, только эквайринг карты",
		"minus": "Клиент должен приехать сам",
	},
	{
		"rank": "2", "name": "Свой сайт FBS", "rate": "5%", "icon": "res://holo_site/png/fbs.png",
		"plus": "Вы контролируете доставку, дешевле чем маркетплейс",
		"minus": "Нужно самому упаковывать и отправлять",
	},
	{
		"rank": "3", "name": "Свой сайт FBO", "rate": "12%", "icon": "res://holo_site/png/fbo.png",
		"plus": "Маркетплейс хранит и доставляет, удобно",
		"minus": "Выше комиссия, нужно отгружать на склад",
	},
	{
		"rank": "4", "name": "Авито", "rate": "7%", "icon": "res://holo_site/png/avito.png",
		"plus": "Простая регистрация, большая аудитория",
		"minus": "Меньше автоматизации",
	},
	{
		"rank": "5", "name": "Яндекс Маркет", "rate": "8%", "icon": "res://holo_site/png/yandex.png",
		"plus": "Хорошая логистика, интеграция с Яндексом",
		"minus": "Меньше трафика чем у Ozon/WB",
	},
	{
		"rank": "6", "name": "Ozon", "rate": "15%", "icon": "res://holo_site/png/ozon.png",
		"plus": "Огромная аудитория, хорошая логистика",
		"minus": "Высокая комиссия, строгие правила",
	},
	{
		"rank": "7", "name": "Wildberries", "rate": "20%", "icon": "res://holo_site/png/wb.png",
		"plus": "Самый большой трафик в России",
		"minus": "Самая высокая комиссия, штрафы",
	},
]

const ECO_CARDS := [
	{"path": "res://holo_site/png/dome_pod.png", "caption": "Купол-дом"},
	{"path": "res://holo_site/png/eco_towers.png", "caption": "Эко-башни"},
	{"path": "res://holo_site/png/sail_building.png", "caption": "Парус-небоскрёб"},
	{"path": "res://holo_site/png/solar_panels.png", "caption": "Солнечные панели"},
	{"path": "res://holo_site/png/wind_turbines.png", "caption": "Ветряки"},
]


## Glossy stacked bar: profit + commission + tax as fractions of revenue.
class MoneyBar extends Control:
	var profit_frac := 0.0
	var com_frac := 0.0
	var tax_frac := 0.0
	var profit_color := Color(0.20, 0.72, 0.32)

	func _ready() -> void:
		custom_minimum_size = Vector2(240.0, 24.0)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_values(p: float, c: float, t: float, col: Color) -> void:
		profit_frac = p
		com_frac = c
		tax_frac = t
		profit_color = col
		queue_redraw()

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w <= 2.0 or h <= 2.0:
			return
		var rect := Rect2(Vector2.ZERO, size)
		var radius := int(h * 0.5)
		var track := StyleBoxFlat.new()
		track.bg_color = Color(0.84, 0.94, 1.0, 0.95)
		track.set_corner_radius_all(radius)
		draw_style_box(track, rect)

		var inset := 2.0
		var inner_x := inset
		var inner_y := inset
		var inner_w := maxf(0.0, w - inset * 2.0)
		var inner_h := maxf(0.0, h - inset * 2.0)
		var xp := inner_x + inner_w * clampf(profit_frac, 0.0, 1.0)
		var xc := xp + inner_w * clampf(com_frac, 0.0, 1.0)
		if profit_frac > 0.0001:
			draw_rect(Rect2(inner_x, inner_y, maxf(0.0, xp - inner_x), inner_h), profit_color)
		if com_frac > 0.0001:
			draw_rect(Rect2(xp, inner_y, maxf(0.0, xc - xp), inner_h), ORANGE)
		if tax_frac > 0.0001:
			draw_rect(Rect2(xc, inner_y, maxf(0.0, inner_x + inner_w - xc), inner_h), Color(0.90, 0.24, 0.27))
		# Glassy highlight along the top half.
		draw_rect(Rect2(inner_x, inner_y, inner_w, inner_h * 0.42), Color(1.0, 1.0, 1.0, 0.22))
		if profit_frac > 0.0001 and com_frac > 0.0001:
			draw_line(Vector2(xp, inner_y), Vector2(xp, inner_y + inner_h), Color(1, 1, 1, 0.72), 1.2)
		if (profit_frac > 0.0001 or com_frac > 0.0001) and tax_frac > 0.0001:
			draw_line(Vector2(xc, inner_y), Vector2(xc, inner_y + inner_h), Color(1, 1, 1, 0.72), 1.2)
		var border := StyleBoxFlat.new()
		border.bg_color = Color(0, 0, 0, 0)
		border.border_color = Color(0.08, 0.42, 0.72, 0.55)
		border.set_border_width_all(1)
		border.set_corner_radius_all(radius)
		border.anti_aliasing = true
		draw_style_box(border, rect)


var _font: Font
var _bold: Font
var _scroll: ScrollContainer
var _content: VBoxContainer
var _sections: Dictionary = {}

var _mode := "nds"
var _price := 1000
var _qty := 100

var _price_slider: HSlider
var _qty_slider: HSlider
var _price_value_label: Label
var _qty_value_label: Label
var _revenue_label: Label
var _btn_nds: Button
var _btn_usn: Button
var _calc_rows: Dictionary = {}
var _calc_bars: Dictionary = {}
var _calc_legend_tax: Label


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_setup_theme()
	_build_ui()
	_update_mode_buttons()
	_update_calc()
	visible = false


func open() -> void:
	visible = true
	move_to_front()
	if _scroll != null:
		_scroll.scroll_vertical = 0
	_update_mode_buttons()
	_update_calc()


func close() -> void:
	visible = false


# ---------------------------------------------------------------------------
# Theme / style helpers
# ---------------------------------------------------------------------------

func _setup_theme() -> void:
	var base := load(UI_FONT_PATH) as Font
	if base == null:
		base = ThemeDB.fallback_font
	_font = base
	var bold := FontVariation.new()
	bold.base_font = base
	bold.variation_embolden = 0.75
	_bold = bold
	var th := Theme.new()
	th.default_font = _font
	th.default_font_size = 14
	theme = th


func _sb(bg: Color, border: Color = Color(1, 1, 1, 0.85), radius: int = 14, border_w: int = 1, pad: float = 12.0, shadow: bool = true) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad
	sb.content_margin_right = pad
	sb.content_margin_top = pad
	sb.content_margin_bottom = pad
	if shadow:
		sb.shadow_color = Color(0.0, 0.16, 0.35, 0.20)
		sb.shadow_size = 5
		sb.shadow_offset = Vector2(0, 3)
	sb.anti_aliasing = true
	return sb


func _panel(bg: Color, border: Color = Color(1, 1, 1, 0.85), radius: int = 14, pad: float = 12.0) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _sb(bg, border, radius, 1, pad))
	return p


func _lbl(text: String, size: int = 14, color: Color = TEXT_DARK, bold: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if bold:
		l.add_theme_font_override("font", _bold)
	return l


func _wrap_label(text: String, size: int = 13, color: Color = TEXT_DARK, bold: bool = false) -> Label:
	var l := _lbl(text, size, color, bold)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


func _apply_btn(b: Button, bg: Color, border: Color, text_color: Color) -> void:
	b.add_theme_stylebox_override("normal", _sb(bg, border, 11, 1, 7.0, false))
	b.add_theme_stylebox_override("hover", _sb(bg.lightened(0.14), Color.WHITE, 11, 1, 7.0, false))
	b.add_theme_stylebox_override("pressed", _sb(bg.darkened(0.12), border, 11, 1, 7.0, false))
	b.add_theme_stylebox_override("focus", _sb(bg, Color(1, 1, 1, 0.95), 11, 2, 7.0, false))
	b.add_theme_color_override("font_color", text_color)
	b.add_theme_color_override("font_hover_color", text_color)
	b.add_theme_color_override("font_pressed_color", text_color)
	b.add_theme_color_override("font_focus_color", text_color)


func _btn(text: String, size: int = 13, primary: bool = false) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_ALL
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_size_override("font_size", size)
	if primary:
		_apply_btn(b, COBALT, Color(0.72, 0.90, 1.0), TEXT_LIGHT)
	else:
		_apply_btn(b, Color(0.86, 0.95, 1.0, 0.95), Color(1, 1, 1, 0.95), TEXT_DARK)
	return b


func _chip(text: String, bg: Color, text_color: Color = TEXT_LIGHT) -> PanelContainer:
	var p := _panel(bg, Color(1, 1, 1, 0.75), 12, 7.0)
	var l := _lbl(text, 12, text_color, true)
	p.add_child(l)
	p.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	return p


func _icon(path: String, size: float = 26.0) -> Control:
	if path != "":
		var tex := load(path) as Texture2D
		if tex != null:
			var tr := TextureRect.new()
			tr.texture = tex
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tr.custom_minimum_size = Vector2(size, size)
			tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
			return tr
	var badge := PanelContainer.new()
	badge.custom_minimum_size = Vector2(size, size)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.10, 0.55, 0.85)
	sb.border_color = Color(1, 1, 1, 0.9)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(int(size * 0.5))
	sb.anti_aliasing = true
	badge.add_theme_stylebox_override("panel", sb)
	var l := _lbl("C&C", int(size * 0.30), TEXT_LIGHT, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	badge.add_child(l)
	return badge


# ---------------------------------------------------------------------------
# UI assembly
# ---------------------------------------------------------------------------

func _build_ui() -> void:
	var backdrop := TextureRect.new()
	var back_tex := load(BACKDROP_PATH) as Texture2D
	if back_tex != null:
		backdrop.texture = back_tex
	backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(backdrop)

	var tint := ColorRect.new()
	tint.color = Color(0.05, 0.20, 0.40, 0.55)
	tint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tint)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 12)
	add_child(margin)

	var window := PanelContainer.new()
	window.add_theme_stylebox_override("panel", _sb(Color(0.92, 0.975, 1.0, 0.95), Color(1, 1, 1, 0.96), 20, 2, 10.0))
	margin.add_child(window)

	var root_box := VBoxContainer.new()
	root_box.add_theme_constant_override("separation", 8)
	window.add_child(root_box)

	root_box.add_child(_build_titlebar())
	root_box.add_child(_build_navbar())

	var scroll := ScrollContainer.new()
	scroll.name = "SiteScroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	root_box.add_child(scroll)
	_scroll = scroll

	var content_margin := MarginContainer.new()
	content_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_margin.add_theme_constant_override("margin_left", 6)
	content_margin.add_theme_constant_override("margin_right", 14)
	content_margin.add_theme_constant_override("margin_top", 10)
	content_margin.add_theme_constant_override("margin_bottom", 18)
	scroll.add_child(content_margin)

	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 16)
	content_margin.add_child(content)
	_content = content

	_build_hero()
	_build_dock()
	_build_rating()
	_build_tax_tables("nds")
	_build_tax_tables("usn")
	_build_compare()
	_build_calculator()
	_build_formulas()
	_build_panorama()
	_build_footer()


func _build_titlebar() -> Control:
	var bar := PanelContainer.new()
	bar.add_theme_stylebox_override("panel", _sb(Color(0.06, 0.40, 0.76, 0.97), Color(0.70, 0.90, 1.0, 0.95), 14, 1, 10.0))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	bar.add_child(row)

	var badge := _panel(Color(0.20, 0.72, 0.90, 0.95), Color(1, 1, 1, 0.85), 9, 4.0)
	badge.add_child(_lbl("AERO", 11, TEXT_LIGHT, true))
	row.add_child(badge)

	var title := _lbl("Интернет-торговля и прибыль · Frutiger Aero Edition", 16, TEXT_LIGHT, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(title)

	var hint := _lbl("Колесо мыши — прокрутка", 12, Color(0.82, 0.94, 1.0, 0.9))
	row.add_child(hint)

	var close_btn := _btn("Закрыть (Esc)", 13, false)
	close_btn.pressed.connect(func() -> void: close_requested.emit())
	row.add_child(close_btn)
	return bar


func _build_navbar() -> Control:
	var bar := _panel(Color(0.82, 0.94, 1.0, 0.80), Color(1, 1, 1, 0.90), 12, 8.0)
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 6)
	flow.add_theme_constant_override("v_separation", 6)
	bar.add_child(flow)
	var nav := [
		{"key": "top", "label": "Главная"},
		{"key": "dock", "label": "Площадки"},
		{"key": "rating", "label": "Рейтинг"},
		{"key": "nds", "label": "НДС 22%"},
		{"key": "usn", "label": "УСН 6%"},
		{"key": "compare", "label": "Сравнение"},
		{"key": "calculator", "label": "Калькулятор"},
		{"key": "formulas", "label": "Формулы"},
		{"key": "panorama", "label": "Панорама"},
	]
	for item in nav:
		var key: String = item["key"]
		var b := _btn(item["label"], 13, false)
		b.pressed.connect(func() -> void: _scroll_to(key))
		flow.add_child(b)
	return bar


func _add_section(key: String, title: String, accent: Color) -> VBoxContainer:
	var outer := _panel(Color(0.96, 0.99, 1.0, 0.93), Color(1, 1, 1, 0.96), 16, 14.0)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 10)
	outer.add_child(body)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	var bar := ColorRect.new()
	bar.color = accent
	bar.custom_minimum_size = Vector2(6, 24)
	head.add_child(bar)
	head.add_child(_lbl(title, 20, TEXT_DARK, true))
	body.add_child(head)

	_content.add_child(outer)
	_sections[key] = outer
	return body


func _scroll_to(key: String) -> void:
	var target := _sections.get(key) as Control
	if target == null or _scroll == null:
		return
	var target_y := target.get_global_rect().position.y - _scroll.get_global_rect().position.y + float(_scroll.scroll_vertical)
	_scroll.scroll_vertical = maxi(0, int(target_y) - 10)


func _build_hero() -> void:
	var hero := _panel(Color(0.55, 0.80, 0.97, 0.88), Color(1, 1, 1, 0.92), 18, 18.0)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	hero.add_child(row)

	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 8)
	row.add_child(left)
	left.add_child(_lbl("ИНТЕРНЕТ-ТОРГОВЛЯ И ПРИБЫЛЬ · FRUTIGER AERO EDITION", 12, Color(0.05, 0.28, 0.50), true))
	var h1 := _wrap_label("Сколько вы получите после комиссий и налогов", 30, Color(0.02, 0.13, 0.29), true)
	left.add_child(h1)
	left.add_child(_wrap_label(
		"Условия: комиссии — средние по категориям. Сравнение двух режимов: НДС 22% и УСН 6%. Введите цену и количество — калькулятор ниже пересчитает прибыль по каждой площадке.",
		14, Color(0.05, 0.23, 0.42)))
	var chips := HFlowContainer.new()
	chips.add_theme_constant_override("h_separation", 8)
	chips.add_theme_constant_override("v_separation", 6)
	chips.add_child(_chip("7 площадок и моделей доставки", Color(0.12, 0.55, 0.38, 0.95)))
	chips.add_child(_chip("Режим 1: НДС 22%", RUBY))
	chips.add_child(_chip("Режим 2: УСН 6%", EMERALD))
	left.add_child(chips)

	var landscape_tex := load(LANDSCAPE_PATH) as Texture2D
	if landscape_tex != null:
		var pic_holder := PanelContainer.new()
		pic_holder.add_theme_stylebox_override("panel", _sb(Color(1, 1, 1, 0.75), Color(1, 1, 1, 0.95), 12, 4, 4.0))
		var pic := TextureRect.new()
		pic.texture = landscape_tex
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		pic.custom_minimum_size = Vector2(330, 170)
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pic_holder.add_child(pic)
		row.add_child(pic_holder)

	_content.add_child(hero)
	_sections["top"] = hero


func _build_dock() -> void:
	var body := _add_section("dock", "Площадки и комиссии", COBALT)
	body.add_child(_wrap_label("Комиссия указана от выручки (цены продажи). Меньше комиссия — больше прибыль при одинаковой цене.", 13, TEXT_MUTED))
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 8)
	flow.add_theme_constant_override("v_separation", 8)
	body.add_child(flow)
	for p in PLATFORMS:
		var chip := _panel(Color(0.86, 0.96, 1.0, 0.90), Color(1, 1, 1, 0.95), 13, 9.0)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		row.add_child(_icon(String(p["icon"]), 28.0))
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 1)
		col.add_child(_lbl(String(p["name"]), 13, TEXT_DARK, true))
		var rate_int := int(round(float(p["rate"]) * 100.0))
		col.add_child(_lbl("%d%% комиссия" % rate_int, 12, RUBY, true))
		row.add_child(col)
		chip.add_child(row)
		flow.add_child(chip)


func _build_rating() -> void:
	var body := _add_section("rating", "Рейтинг: где выгоднее продавать", COBALT)
	body.add_child(_wrap_label("Сравнение площадок и моделей доставки по прибыли при одинаковой цене товара. Чем ниже комиссия, тем больше остаётся вам.", 13, TEXT_MUTED))

	var header := _panel(Color(0.72, 0.90, 1.0, 0.85), Color(1, 1, 1, 0.9), 10, 8.0)
	var hrow := HBoxContainer.new()
	hrow.add_theme_constant_override("separation", 8)
	header.add_child(hrow)
	hrow.add_child(_fixed_label("№", 14, TEXT_DARK, true, 34.0))
	hrow.add_child(_fixed_label("Площадка", 14, TEXT_DARK, true, 190.0))
	hrow.add_child(_fixed_label("Комиссия", 14, TEXT_DARK, true, 84.0))
	hrow.add_child(_fixed_wrap("Плюсы", 14, TEXT_DARK, true, 280.0))
	hrow.add_child(_fixed_wrap("Минусы", 14, TEXT_DARK, true, 280.0))
	body.add_child(header)

	var idx := 0
	for r in RATING_ROWS:
		var bg := Color(0.99, 1.0, 1.0, 0.72) if idx % 2 == 0 else Color(0.86, 0.95, 1.0, 0.62)
		var row_panel := _panel(bg, Color(1, 1, 1, 0.55), 10, 8.0)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		row_panel.add_child(row)
		row.add_child(_fixed_label(String(r["rank"]), 15, COBALT, true, 34.0))

		var name_box := HBoxContainer.new()
		name_box.custom_minimum_size = Vector2(190.0, 0.0)
		name_box.add_theme_constant_override("separation", 6)
		name_box.add_child(_icon(String(r["icon"]), 24.0))
		var name_lbl := _lbl(String(r["name"]), 13, TEXT_DARK, true)
		name_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		name_box.add_child(name_lbl)
		row.add_child(name_box)

		var rate_color := EMERALD if idx < 2 else (AQUA if idx < 5 else RUBY)
		row.add_child(_fixed_label(String(r["rate"]), 15, rate_color, true, 84.0))
		row.add_child(_fixed_wrap(String(r["plus"]), 13, Color(0.05, 0.36, 0.20), false, 280.0))
		row.add_child(_fixed_wrap(String(r["minus"]), 13, Color(0.50, 0.13, 0.17), false, 280.0))
		body.add_child(row_panel)
		idx += 1

	var concl := _panel(Color(0.84, 0.97, 0.88, 0.92), Color(0.35, 0.75, 0.45, 0.75), 12, 11.0)
	concl.add_child(_wrap_label(
		"Вывод: Свой сайт C&C (самовывоз) — самый выгодный вариант. FBS — золотая середина. FBO — удобно, но дороже. Маркетплейсы (Ozon, Wildberries) дают трафик, но забирают самую большую комиссию.",
		13, Color(0.05, 0.30, 0.16), true))
	body.add_child(concl)


func _fixed_label(text: String, size: int, color: Color, bold: bool, width: float) -> Label:
	var l := _lbl(text, size, color, bold)
	l.custom_minimum_size = Vector2(width, 0.0)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return l


func _fixed_wrap(text: String, size: int, color: Color, bold: bool, width: float) -> Label:
	var l := _wrap_label(text, size, color, bold)
	l.custom_minimum_size = Vector2(width, 0.0)
	return l


func _tax_rate(mode: String) -> float:
	return TAX_NDS if mode == "nds" else TAX_USN


func _build_tax_tables(mode: String) -> void:
	var is_nds := mode == "nds"
	var title := "Таблица: НДС 22% — прибыль по площадкам" if is_nds else "Таблица: УСН 6% — прибыль по площадкам"
	var accent := RUBY if is_nds else EMERALD
	var body := _add_section(mode, title, accent)
	var note := "Налог: цена × 22 / 122 (НДС включён в цену)." if is_nds else "Налог: цена × 6% (УСН «доходы»)."
	body.add_child(_wrap_label(note, 13, TEXT_MUTED))

	for price_value in PRICES:
		var price := float(price_value)
		var block := _panel(Color(0.86, 0.96, 1.0, 0.55), Color(1, 1, 1, 0.85), 12, 10.0)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 6)
		block.add_child(v)

		var head := HBoxContainer.new()
		head.add_child(_lbl("Цена %s" % _fmt(price), 15, TEXT_DARK, true))
		var spacer := Control.new()
		spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head.add_child(spacer)
		head.add_child(_lbl(note, 11, TEXT_MUTED))
		v.add_child(head)

		var grid := GridContainer.new()
		grid.columns = 6
		grid.add_theme_constant_override("h_separation", 10)
		grid.add_theme_constant_override("v_separation", 4)
		grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_child(grid)

		var headers := [
			"Площадка", "Комиссия", "Налог",
			"Прибыль с 1 шт", "Прибыль при 100 шт", "Прибыль при 1000 шт",
		]
		for h in headers:
			var hl := _lbl(h, 12, COBALT, true)
			hl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			grid.add_child(hl)

		for p in PLATFORMS:
			var rate: float = float(p["rate"])
			var com := price * rate
			var tax := price * _tax_rate(mode)
			var prof := price - com - tax
			var cells := [
				String(p["name"]),
				"−" + _fmt(com),
				"−" + _fmt(tax),
				_fmt(prof),
				_fmt(prof * 100.0),
				_fmt(prof * 1000.0),
			]
			for ci in range(cells.size()):
				var color := TEXT_DARK
				var bold := false
				if ci == 2:
					color = RUBY if is_nds else Color(0.62, 0.34, 0.05)
				elif ci == 3:
					color = EMERALD
					bold = true
				elif ci == 4 or ci == 5:
					color = Color(0.05, 0.30, 0.16)
				var cell := _lbl(cells[ci], 12, color, bold)
				cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				grid.add_child(cell)
		body.add_child(block)


func _make_progress(frac: float, fill: Color) -> ProgressBar:
	var pb := ProgressBar.new()
	pb.min_value = 0.0
	pb.max_value = 1.0
	pb.step = 0.0001
	pb.value = clampf(frac, 0.0, 1.0)
	pb.show_percentage = false
	pb.custom_minimum_size = Vector2(240.0, 14.0)
	pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pb.add_theme_stylebox_override("background", _sb(Color(0.83, 0.93, 1.0, 0.95), Color(1, 1, 1, 0.9), 7, 1, 0.0, false))
	pb.add_theme_stylebox_override("fill", _sb(fill, fill.lightened(0.35), 7, 1, 0.0, false))
	return pb


func _build_compare() -> void:
	var body := _add_section("compare", "Сравнение: НДС 22% vs УСН 6% при цене 1 000 ₽", COBALT)
	body.add_child(_wrap_label("Прибыль с одной единицы товара за 1 000 ₽. НДС: налог 22/122 ≈ 180 ₽. УСН: налог 6% = 60 ₽.", 13, TEXT_MUTED))
	var legend := HBoxContainer.new()
	legend.add_theme_constant_override("separation", 8)
	legend.add_child(_chip("НДС 22%", RUBY))
	legend.add_child(_chip("УСН 6%", EMERALD))
	body.add_child(legend)

	var price := 1000.0
	for p in PLATFORMS:
		var rate: float = float(p["rate"])
		var com := price * rate
		var prof_nds := price - com - price * TAX_NDS
		var prof_usn := price - com - price * TAX_USN
		var row_panel := _panel(Color(0.99, 1.0, 1.0, 0.62), Color(1, 1, 1, 0.6), 10, 8.0)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		row_panel.add_child(row)

		var name_box := HBoxContainer.new()
		name_box.custom_minimum_size = Vector2(180.0, 0.0)
		name_box.add_theme_constant_override("separation", 6)
		name_box.add_child(_icon(String(p["icon"]), 22.0))
		var nl := _lbl(String(p["name"]), 13, TEXT_DARK, true)
		nl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		name_box.add_child(nl)
		row.add_child(name_box)

		var bars := VBoxContainer.new()
		bars.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bars.add_theme_constant_override("separation", 4)
		row.add_child(bars)

		bars.add_child(_compare_bar_row("НДС", prof_nds / price, prof_nds, RUBY))
		bars.add_child(_compare_bar_row("УСН", prof_usn / price, prof_usn, EMERALD))
		body.add_child(row_panel)


func _compare_bar_row(tag: String, frac: float, value: float, color: Color) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.add_child(_fixed_label(tag, 11, color, true, 34.0))
	row.add_child(_make_progress(frac, color))
	var val := _fixed_label(_fmt(value), 12, color, true, 88.0)
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(val)
	return row


func _build_calculator() -> void:
	var body := _add_section("calculator", "Калькулятор прибыли", COBALT)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	body.add_child(top)
	top.add_child(_lbl("Режим налога:", 14, TEXT_DARK, true))
	_btn_nds = _btn("НДС 22%", 14, true)
	_btn_nds.pressed.connect(func() -> void: _set_mode("nds"))
	top.add_child(_btn_nds)
	_btn_usn = _btn("УСН 6%", 14, false)
	_btn_usn.pressed.connect(func() -> void: _set_mode("usn"))
	top.add_child(_btn_usn)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(spacer)
	var badge := _panel(Color(0.12, 0.52, 0.86, 0.94), Color(0.75, 0.92, 1.0, 0.95), 12, 8.0)
	_revenue_label = _lbl("Общая выручка: 100 000 ₽", 15, TEXT_LIGHT, true)
	badge.add_child(_revenue_label)
	top.add_child(badge)

	var controls := _panel(Color(0.84, 0.95, 1.0, 0.72), Color(1, 1, 1, 0.9), 14, 12.0)
	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 8)
	controls.add_child(cv)
	body.add_child(controls)

	# Price slider.
	var price_head := HBoxContainer.new()
	price_head.add_child(_lbl("Цена товара (за 1 шт)", 14, TEXT_DARK, true))
	var ps := Control.new()
	ps.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	price_head.add_child(ps)
	_price_value_label = _lbl("1 000 ₽", 15, COBALT, true)
	price_head.add_child(_price_value_label)
	cv.add_child(price_head)

	_price_slider = _make_slider(250.0, 5000.0, 250.0, 1000.0)
	cv.add_child(_price_slider)
	_price_slider.value_changed.connect(func(v: float) -> void:
		_price = int(round(v))
		_update_calc()
	)
	cv.add_child(_slider_scale_row("250 ₽", "1 000 ₽", "2 500 ₽", "5 000 ₽"))

	# Quantity slider + presets.
	var qty_head := HBoxContainer.new()
	qty_head.add_theme_constant_override("separation", 8)
	qty_head.add_child(_lbl("Количество", 14, TEXT_DARK, true))
	_qty_value_label = _lbl("100 шт.", 15, COBALT, true)
	qty_head.add_child(_qty_value_label)
	var qs := Control.new()
	qs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	qty_head.add_child(qs)
	for preset in [10, 100, 500, 1000]:
		var pb := _btn("%d шт" % preset, 12, false)
		pb.pressed.connect(func() -> void: _qty_slider.value = float(preset))
		qty_head.add_child(pb)
	cv.add_child(qty_head)

	_qty_slider = _make_slider(1.0, 1000.0, 1.0, 100.0)
	cv.add_child(_qty_slider)
	_qty_slider.value_changed.connect(func(v: float) -> void:
		_qty = int(round(v))
		_update_calc()
	)
	cv.add_child(_slider_scale_row("1 шт", "100 шт", "500 шт", "1000 шт"))

	# Results table.
	var table_head := _panel(Color(0.72, 0.90, 1.0, 0.85), Color(1, 1, 1, 0.9), 10, 8.0)
	var hr := HBoxContainer.new()
	hr.add_theme_constant_override("separation", 8)
	table_head.add_child(hr)
	hr.add_child(_fixed_label("Площадка", 13, TEXT_DARK, true, 190.0))
	hr.add_child(_calc_head_cell("Выручка"))
	hr.add_child(_calc_head_cell("Комиссия"))
	hr.add_child(_calc_head_cell("Налог"))
	hr.add_child(_calc_head_cell("Прибыль"))
	body.add_child(table_head)

	var row_index := 0
	for p in PLATFORMS:
		var key: String = p["key"]
		var row_panel := _panel(Color(0.99, 1.0, 1.0, 0.72), Color(1, 1, 1, 0.55), 10, 7.0)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		row_panel.add_child(row)

		var name_box := HBoxContainer.new()
		name_box.custom_minimum_size = Vector2(190.0, 0.0)
		name_box.add_theme_constant_override("separation", 6)
		name_box.add_child(_icon(String(p["icon"]), 24.0))
		var platform_lbl := _lbl(String(p["name"]), 13, TEXT_DARK, true)
		platform_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		name_box.add_child(platform_lbl)
		row.add_child(name_box)

		var rev_lbl := _calc_cell(TEXT_DARK, false)
		var com_lbl := _calc_cell(Color(0.62, 0.32, 0.03), false)
		var tax_lbl := _calc_cell(RUBY, false)
		var prof_lbl := _calc_cell(EMERALD, true)
		row.add_child(rev_lbl)
		row.add_child(com_lbl)
		row.add_child(tax_lbl)
		row.add_child(prof_lbl)

		_calc_rows[key] = {
			"panel": row_panel,
			"alt": row_index % 2 == 1,
			"platform": platform_lbl,
			"rev": rev_lbl,
			"com": com_lbl,
			"tax": tax_lbl,
			"prof": prof_lbl,
		}
		body.add_child(row_panel)
		row_index += 1

	# Stacked bar chart.
	body.add_child(_lbl("Куда уходит выручка", 16, TEXT_DARK, true))
	var legend := HBoxContainer.new()
	legend.add_theme_constant_override("separation", 8)
	legend.add_child(_chip("Прибыль", Color(0.18, 0.66, 0.34)))
	legend.add_child(_chip("Комиссия площадки", Color(0.95, 0.58, 0.12)))
	_calc_legend_tax = _lbl("Налог: НДС 22%", 12, TEXT_LIGHT, true)
	var tax_chip := _panel(Color(0.84, 0.22, 0.26), Color(1, 1, 1, 0.75), 12, 7.0)
	tax_chip.add_child(_calc_legend_tax)
	legend.add_child(tax_chip)
	body.add_child(legend)

	for p in PLATFORMS:
		var key: String = p["key"]
		var bar_row := HBoxContainer.new()
		bar_row.add_theme_constant_override("separation", 8)
		var name_box := HBoxContainer.new()
		name_box.custom_minimum_size = Vector2(190.0, 0.0)
		name_box.add_theme_constant_override("separation", 6)
		name_box.add_child(_icon(String(p["icon"]), 22.0))
		var nl := _lbl(String(p["name"]), 12, TEXT_DARK, true)
		nl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		name_box.add_child(nl)
		bar_row.add_child(name_box)

		var bar := MoneyBar.new()
		bar_row.add_child(bar)
		bar_row.add_child(_fixed_label("", 12, TEXT_DARK, true, 96.0))
		var prof_val := bar_row.get_child(bar_row.get_child_count() - 1) as Label
		prof_val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_calc_bars[key] = {"bar": bar, "value": prof_val}
		body.add_child(bar_row)


func _calc_head_cell(text: String) -> Label:
	var l := _lbl(text, 13, TEXT_DARK, true)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	return l


func _calc_cell(color: Color, bold: bool) -> Label:
	var l := _lbl("", 13, color, bold)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	return l


func _slider_sb(bg: Color, border: Color) -> StyleBoxFlat:
	var sb := _sb(bg, border, 6, 1, 0.0, false)
	# Slider track height comes from the stylebox content margins.
	sb.content_margin_top = 4.0
	sb.content_margin_bottom = 4.0
	return sb


func _grabber_tex(inner: Color, outer: Color) -> GradientTexture2D:
	var g := Gradient.new()
	g.set_color(0, inner)
	g.set_color(1, outer)
	var t := GradientTexture2D.new()
	t.gradient = g
	t.width = 24
	t.height = 24
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	return t


func _make_slider(min_v: float, max_v: float, step_v: float, value_v: float) -> HSlider:
	var s := HSlider.new()
	s.min_value = min_v
	s.max_value = max_v
	s.step = step_v
	s.value = value_v
	s.custom_minimum_size = Vector2(200.0, 28.0)
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.add_theme_stylebox_override("slider", _slider_sb(Color(0.78, 0.90, 1.0, 0.95), Color(1, 1, 1, 0.9)))
	s.add_theme_stylebox_override("grabber_area", _slider_sb(Color(0.14, 0.55, 0.92, 0.95), Color(0.75, 0.92, 1.0, 0.95)))
	s.add_theme_stylebox_override("grabber_area_highlight", _slider_sb(Color(0.22, 0.65, 1.0, 1.0), Color.WHITE))
	var grab := _grabber_tex(Color(0.98, 0.995, 1.0), Color(0.16, 0.52, 0.90))
	var grab_hi := _grabber_tex(Color(1.0, 1.0, 1.0), Color(0.25, 0.66, 1.0))
	s.add_theme_icon_override("grabber", grab)
	s.add_theme_icon_override("grabber_highlight", grab_hi)
	s.add_theme_icon_override("grabber_disabled", grab)
	return s


func _slider_scale_row(a: String, b: String, c: String, d: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	for item in [[a, HORIZONTAL_ALIGNMENT_LEFT], [b, HORIZONTAL_ALIGNMENT_CENTER], [c, HORIZONTAL_ALIGNMENT_CENTER], [d, HORIZONTAL_ALIGNMENT_RIGHT]]:
		var l := _lbl(item[0], 11, TEXT_MUTED)
		l.horizontal_alignment = item[1]
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
	return row


func _build_formulas() -> void:
	var body := _add_section("formulas", "Формулы", COBALT)
	var cards := HBoxContainer.new()
	cards.add_theme_constant_override("separation", 10)
	body.add_child(cards)
	var items := [
		{"sym": "%", "title": "Комиссия", "formula": "Цена × % площадки", "note": "Например, 1 000 ₽ × 15% = 150 ₽", "color": ORANGE},
		{"sym": "НДС", "title": "НДС 22%", "formula": "Цена × 22 / 122", "note": "Если цена уже включает НДС: 1 000 ₽ → ≈ 180 ₽", "color": RUBY},
		{"sym": "6%", "title": "УСН 6%", "formula": "Цена × 0,06", "note": "Режим «доходы»: 1 000 ₽ → 60 ₽", "color": EMERALD},
		{"sym": "=", "title": "Прибыль", "formula": "Цена − Комиссия − Налог", "note": "Остаётся продавцу с каждой продажи", "color": COBALT},
	]
	for it in items:
		var card := _panel(Color(0.99, 1.0, 1.0, 0.72), Color(1, 1, 1, 0.9), 13, 12.0)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 4)
		card.add_child(v)
		var sym := _lbl(String(it["sym"]), 22, it["color"] as Color, true)
		v.add_child(sym)
		v.add_child(_lbl(String(it["title"]), 15, TEXT_DARK, true))
		v.add_child(_wrap_label(String(it["formula"]), 13, TEXT_DARK, true))
		v.add_child(_wrap_label(String(it["note"]), 12, TEXT_MUTED))
		cards.add_child(card)


func _build_panorama() -> void:
	var body := _add_section("panorama", "Панорама Frutiger Aero", AQUA)
	body.add_child(_wrap_label("Зелёные технологии, стекло, вода и солнце — визуальный мир проекта.", 13, TEXT_MUTED))
	var main_tex := load(LANDSCAPE_PATH) as Texture2D
	if main_tex != null:
		var holder := PanelContainer.new()
		holder.add_theme_stylebox_override("panel", _sb(Color(1, 1, 1, 0.75), Color(1, 1, 1, 0.95), 14, 4, 4.0))
		var pic := TextureRect.new()
		pic.texture = main_tex
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		pic.custom_minimum_size = Vector2(400.0, 270.0)
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(pic)
		body.add_child(holder)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	body.add_child(row)
	for card in ECO_CARDS:
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_theme_constant_override("separation", 4)
		var tex := load(String(card["path"])) as Texture2D
		if tex != null:
			var holder := PanelContainer.new()
			holder.add_theme_stylebox_override("panel", _sb(Color(1, 1, 1, 0.8), Color(1, 1, 1, 0.95), 10, 3, 3.0))
			var pic := TextureRect.new()
			pic.texture = tex
			pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			pic.custom_minimum_size = Vector2(170.0, 105.0)
			pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
			holder.add_child(pic)
			v.add_child(holder)
		var cap := _lbl(String(card["caption"]), 12, TEXT_DARK, true)
		cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(cap)
		row.add_child(v)


func _build_footer() -> void:
	var footer := _lbl("Сделано в стиле Frutiger Aero · Интернет-торговля и прибыль · 2026", 12, Color(0.90, 0.97, 1.0, 0.92))
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_content.add_child(footer)


# ---------------------------------------------------------------------------
# Calculator logic
# ---------------------------------------------------------------------------

func _set_mode(mode: String) -> void:
	_mode = mode
	_update_mode_buttons()
	_update_calc()


func _update_mode_buttons() -> void:
	if _btn_nds == null or _btn_usn == null:
		return
	if _mode == "nds":
		_apply_btn(_btn_nds, RUBY, Color(1.0, 0.82, 0.86, 0.95), TEXT_LIGHT)
		_apply_btn(_btn_usn, Color(0.86, 0.95, 1.0, 0.95), Color(1, 1, 1, 0.95), TEXT_DARK)
	else:
		_apply_btn(_btn_nds, Color(0.86, 0.95, 1.0, 0.95), Color(1, 1, 1, 0.95), TEXT_DARK)
		_apply_btn(_btn_usn, EMERALD, Color(0.82, 1.0, 0.90, 0.95), TEXT_LIGHT)
	if _calc_legend_tax != null:
		_calc_legend_tax.text = "Налог: НДС 22%" if _mode == "nds" else "Налог: УСН 6%"


func _update_calc() -> void:
	if _price_value_label == null:
		return
	var total := float(_price) * float(_qty)
	var tax_rate := _tax_rate(_mode)
	var tax_name := "НДС 22%" if _mode == "nds" else "УСН 6%"

	_price_value_label.text = _fmt(float(_price))
	_qty_value_label.text = "%d шт." % _qty
	_revenue_label.text = "Общая выручка: " + _fmt(total)

	var best_key := ""
	var best_profit := -1.0e30
	for p in PLATFORMS:
		var key: String = p["key"]
		var prof := total - total * float(p["rate"]) - total * tax_rate
		if prof > best_profit:
			best_profit = prof
			best_key = key

	for p in PLATFORMS:
		var key: String = p["key"]
		var rate: float = float(p["rate"])
		var com := total * rate
		var tax := total * tax_rate
		var prof := total - com - tax
		var d: Dictionary = _calc_rows.get(key, {})
		if not d.is_empty():
			var rev_lbl: Label = d["rev"]
			var com_lbl: Label = d["com"]
			var tax_lbl: Label = d["tax"]
			var prof_lbl: Label = d["prof"]
			var platform_lbl: Label = d["platform"]
			var row_panel: PanelContainer = d["panel"]
			var is_leader := key == best_key
			rev_lbl.text = _fmt(total)
			com_lbl.text = "−" + _fmt(com)
			tax_lbl.text = "−" + _fmt(tax) + " (" + tax_name + ")"
			prof_lbl.text = _fmt(prof)
			platform_lbl.text = String(p["name"]) + ("  ★ лидер" if is_leader else "")
			if is_leader:
				row_panel.add_theme_stylebox_override("panel", _sb(Color(0.82, 0.97, 0.86, 0.95), Color(0.25, 0.72, 0.40, 0.80), 10, 1, 7.0, false))
			else:
				var alt: bool = d["alt"]
				var bg := Color(0.99, 1.0, 1.0, 0.72) if not alt else Color(0.87, 0.95, 1.0, 0.62)
				row_panel.add_theme_stylebox_override("panel", _sb(bg, Color(1, 1, 1, 0.55), 10, 1, 7.0, false))
		var bar_d: Dictionary = _calc_bars.get(key, {})
		if not bar_d.is_empty():
			var bar: MoneyBar = bar_d["bar"]
			bar.set_values(prof / total, com / total, tax / total, p["color"] as Color)
			var val_lbl: Label = bar_d["value"]
			val_lbl.text = _fmt(prof)


func _fmt(value: float) -> String:
	var rounded := int(round(value))
	var negative := rounded < 0
	var s := str(absi(rounded))
	var out := ""
	while s.length() > 3:
		out = " " + s.right(3) + out
		s = s.left(s.length() - 3)
	out = s + out
	return ("−" if negative else "") + out + " ₽"
