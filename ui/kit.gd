# 画面の色の表。art_src/palette.py の PALETTE と同じ値を持つ(共通 §5.2。tests/test_art.gd が食い違いを見る)。
# 画面だけの色(絵に使わない色)は UI に置く。字体と画面(タイトル等)の見た目も持つ。写し元: knock-chain の ui/kit.gd(コミット ecb5ef4)。色はこのゲームの物。
extends RefCounted

const PALETTE := {
	"bin": "#3E8E5A",
	"bin_lid": "#2C6B43",
	"wheel": "#2A2530",
	"plate": "#F2D04A",
	"line": "#1A1420",
	"sky": "#3E4A5C",
	"ground": "#5A5148",
	"wind": "#C9D6E3",
	"wind_dark": "#7F90A6",
	"wind_light": "#F4F7FA",
	"white": "#F2F2EE",
	"metal": "#B8BEC6",
	"can_red": "#C8453B",
	"bottle_clear": "#8FD0E6",
	"bottle_cap": "#2F6FB5",
	"pot": "#C06A3C",
	"soil": "#4A3426",
	"leaf": "#4FA85A",
	"leaf_dark": "#2F7A44",
	"bucket": "#3C7FC4",
	"bucket_dark": "#2A5C94",
	"cardboard": "#C99A5E",
	"cardboard_dark": "#A97C44",
	"tape":"#E8D9A8",
	"cone": "#F0741E",
	"wood": "#B0773F",
	"wood_dark": "#8A5A2E",
	"frame": "#4A4A52",
	"vend": "#C0392B",
	"vend_dark": "#8E2A20",
	"glass": "#7FB8D4",
	"panel": "#E8E4D8",
	"roof": "#8C3B2E",
	"plank": "#C9B48A",
	"door": "#5B6E8C",
	"teal": "#3FA7A0",
	"drum": "#2F5F9E",
	"lamp": "#FBE7A1",
	"bark": "#7A5232",
	"parasol": "#D9534F",
	"basket": "#6FB7D9",
	"car": "#3A6EA5",
	"mint": "#7CC6B0",
	"concrete": "#A8A49A",
	"house2": "#D8C8A4",
	"apartment": "#B9B5AA",
	"rope": "#C9A86A",
	"buoy": "#E8562A",
	"rust": "#B5502E",
	"navy": "#2B4C7E",
	"taxi": "#E9B949",
	"bus": "#4E9F6E",
	"office": "#7E9BB5",
	"store": "#C9A27E",
	"wall": "#6E7F5A",
}


static func color(key: String) -> Color:
	return Color(PALETTE[key])


const UI := {
	"ground_stripe": Color("#4E463E"),  # 地面の縞(動いていることが分かるように)
	"edge": Color("#2B2620"),  # 面の端の外
	"text": Color("#F4F7FA"),
	"line": Color("#1A1420"),
	"milestone": Color("#F2D04A"),
	"error": Color("#F4F7FA"),
	"time_low": Color("#FF6A4D"),  # 残り 10 秒(FR-12)
	"done": Color("#8EE07A"),  # 目標に届いた
	"dim": Color(0.07, 0.06, 0.1, 0.72),  # 結果の画面の下地
	"grade": Color("#F2D04A"),
	"water": Color("#5AA9E6"),  # 放水車の水の筋(図形)
	"wind_line": Color(0.95, 0.97, 1.0, 0.35),
	"window": Color("#7FB8D4"),
	# 飲める・飲めない・弾いたの見分け(Phase 5)。飲めない物は暗く青みに寄せ、足元に橙の帯。揺れて割れる前の建物は赤みに寄せる
	"big_tint": Color(0.4, 0.44, 0.58),
	"big_bar": Color("#FFA84D"),  # 地面・縞・区域の空とのコントラスト比 3 以上(普通・1 型・2 型。tests/test_ui.gd)。0.5.0 の #FF6A4D は 1 型で 2.1 だった
	"warn_tint": Color("#FF9478"),
	"suck_ring": Color(0.95, 0.97, 1.0, 0.4),
}


# 区域の背景の空の色(assets/sprites/bg.png の上の端の色。tests/test_art.gd が見る)。背景の絵を縮めた時に上の空いた所を塗る
const BG_SKY := {1: Color("#47586B"), 2: Color("#4B5367"), 3: Color("#445569"), 4: Color("#3D4357")}

# 画面(タイトル・区域選択・結果・設定・一時停止)
const C_BG := Color("#2B3240")
const C_SHADE := Color(0.07, 0.06, 0.1, 0.78)  # 一時停止で面の上に重ねる
const C_PANEL := Color("#3E4A5C")
const C_PANEL_FOCUS := Color("#52617A")
const C_FOCUS := Color("#F2D04A")
const C_TEXT := Color("#F4F7FA")
const C_DIM := Color("#9AA6B8")
const C_LINE := Color("#1A1420")
const C_WARN := Color("#FF6A4D")
const C_GRADE := {"S": Color("#F2D04A"), "A": Color("#F29A3C"), "B": Color("#8EE07A"), "C": Color("#9AA6B8")}

# 字体: Noto Sans JP を strings.gd の字だけに絞った物(tools/subset_font.py)。太さは可変字体の wght で変える
const FONT_PATH := "res://assets/fonts/NotoSansJP-Subset.ttf"
static var _fonts := {}
static var _theme: Theme


static func font(weight: int = 500) -> Font:
	if not _fonts.has(weight):
		var fv := FontVariation.new()
		fv.base_font = load(FONT_PATH)
		fv.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
		_fonts[weight] = fv
	return _fonts[weight]


static func _box(bg: Color, border: Color, width: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(width)
	s.set_corner_radius_all(10)
	s.content_margin_left = 24
	s.content_margin_right = 24
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	return s


## 画面の Control に掛ける見た目(字体・ボタンの状態)。選んでいるボタンは黄色の枠(キーボードとゲームパッドで今どこかが分かる)。
static func theme() -> Theme:
	if _theme == null:
		_theme = Theme.new()
		_theme.default_font = font(500)
		_theme.default_font_size = 28
		_theme.set_stylebox("normal", "Button", _box(C_PANEL, C_PANEL, 0))
		_theme.set_stylebox("hover", "Button", _box(C_PANEL_FOCUS, C_FOCUS, 4))
		_theme.set_stylebox("focus", "Button", _box(Color(0, 0, 0, 0), C_FOCUS, 4))
		_theme.set_stylebox("pressed", "Button", _box(C_FOCUS, C_FOCUS, 4))
		_theme.set_stylebox("disabled", "Button", _box(C_PANEL, C_PANEL, 0))
		_theme.set_color("font_color", "Button", C_TEXT)
		_theme.set_color("font_hover_color", "Button", C_FOCUS)
		_theme.set_color("font_focus_color", "Button", C_FOCUS)
		_theme.set_color("font_pressed_color", "Button", C_LINE)
		_theme.set_color("font_disabled_color", "Button", C_DIM)
		_theme.set_color("font_color", "Label", C_TEXT)
	return _theme


static func label(text: String, size: int, color: Color = C_TEXT, weight: int = 500) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", font(weight))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


## ボタン。node_name は --smoke とテストが目印にする名前。
static func button(node_name: String, text: String, size: int = 30, min_w: float = 420.0) -> Button:
	var b := Button.new()
	b.name = node_name
	b.text = text
	b.focus_mode = Control.FOCUS_ALL
	b.custom_minimum_size = Vector2(min_w, 0)
	b.add_theme_font_size_override("font_size", size)
	return b
