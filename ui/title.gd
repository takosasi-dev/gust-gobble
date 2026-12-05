# タイトルの画面: 題名と「はじめる(区域選択へ)・設定・おわる」。保存が壊れていて新しく始めた時は 1 行出す(共通 §3)。
# 写し元: knock-chain の ui/title.gd(コミット ecb5ef4)。
extends "res://ui/screen.gd"

const S := preload("res://core/strings.gd")


func setup(save_broken: bool) -> void:
	backdrop(Kit.C_BG)
	add_label(S.TITLE, 96, Kit.C_FOCUS, 800)
	add_label(S.SUBTITLE, 30, Kit.C_TEXT, 500)
	add_gap(40)
	add_button("start", S.TITLE_START)
	add_button("settings", S.TITLE_SETTINGS)
	add_button("quit", S.TITLE_QUIT)
	add_gap(30)
	if save_broken:
		add_label(S.SAVE_BROKEN, 20, Kit.C_WARN)
	add_label(S.MENU_HINT, 18, Kit.C_DIM)
