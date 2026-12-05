# 画面の色の表。art_src/palette.py の PALETTE と同じ値を持つ(共通 §5.2。tests/test_art.gd が食い違いを見る)。
# 画面だけの色(絵に使わない色)は UI に置く。写し元: knock-chain の ui/kit.gd(コミット 242bcba)。色はこのゲームの物。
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
}
