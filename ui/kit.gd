# 画面の色の表。art_src/palette.py の PALETTE と同じ値を持つ(共通 §5.2。tests/test_art.gd が食い違いを見る)。
# 写し元: knock-chain の ui/kit.gd(コミット 242bcba)。色はこのゲームの物。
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
}


static func color(key: String) -> Color:
	return Color(PALETTE[key])
