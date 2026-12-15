# 画面の部品のテスト: 揺れ 0 でカメラのずれが全フレームで (0, 0)・光を切ったら光らせない(共通 §4)・同じ音を同じフレームに重ねない、
# カメラの引き(FR-15: 大きいほど引く・上限・地面の高さが変わらない)、回す物は全部の面の記録で ORBIT_MAX 以下(INV-5・AC-8)、
# 画面のスクリプトが読める。fx には 1-1 の記録で出た events を、1 tick を 1 フレーム(約 8 ms)として流す。
extends "res://tests/suite.gd"

const B := preload("res://core/balance.gd")
const World := preload("res://core/world.gd")
const StageStore := preload("res://core/stage_store.gd")
const Replay := preload("res://core/replay.gd")
const Fx := preload("res://ui/fx.gd")
const Camera := preload("res://ui/camera.gd")
const Orbit := preload("res://ui/orbit.gd")
const Sfx := preload("res://audio/sfx.gd")
const Result := preload("res://ui/result.gd")
const S := preload("res://core/strings.gd")


## 面の記録(既定は 1-1)を流し、tick ごとに fn(world, ms) を呼ぶ。
static func each_tick(fn: Callable, stage_id: String = "1-1") -> void:
	var catalog: Dictionary = StageStore.load_catalog()["catalog"]
	var rec := Replay.load_replay(stage_id)
	var w := World.new(StageStore.load_stage(stage_id, catalog)["stage"], int(rec["seed"]), catalog)
	for input: Dictionary in Replay.expand(rec["inputs"]):
		w.step(input)
		fn.call(w, w.tick * 1000 / B.TICK_HZ)


static func feed(fx: Fx) -> Dictionary:
	var out := {"moved": 0, "lit": 0, "frames": 0, "max": 0.0}
	each_tick(func(w: World, ms: int) -> void:
		for e: Dictionary in w.events():
			fx.on_event(e, ms)
		var o := fx.offset(ms)
		out["frames"] += 1
		out["max"] = maxf(out["max"], o.length())
		if o != Vector2.ZERO:
			out["moved"] += 1
		out["lit"] += fx.flash_ids(ms).size())
	return out


func test_shake_zero_never_moves_camera() -> bool:
	var fx := Fx.new()
	fx.shake_scale = float(B.SHAKE_LEVELS["0"])
	var r := feed(fx)
	ok(r["frames"] > 10000, "フレームが流れた")
	eq(r["moved"], 0, "揺れ 0 でずれたフレームの数")
	var full := feed(Fx.new())
	ok(full["moved"] > 0, "普通の揺れではずれる(テストが空振りしていない)")
	var half := Fx.new()
	half.shake_scale = float(B.SHAKE_LEVELS["half"])
	ok(feed(half)["max"] < full["max"], "半分の揺れは普通より小さい")
	return true


func test_flash_off_never_lights() -> bool:
	var off := Fx.new()
	off.flash_on = false
	eq(feed(off)["lit"], 0, "光を切ったら光らせない")
	ok(feed(Fx.new())["lit"] > 0, "光を入れていれば弾いた物が光る")
	return true


func test_size_number_bumps_and_milestone_once() -> bool:
	var fx := Fx.new()
	fx.on_event({"type": "gobble", "id": 1, "kind": "can", "mass": 0.1, "new_size": 1.1}, 100)
	ok(fx.size_bump(110) > 1.0, "大きさが増えたら数字が跳ねる(FR-6)")
	eq(fx.size_bump(100 + B.SIZE_BUMP_MS + 1), 1.0, "跳ねは戻る")
	eq(fx.milestone_t(200), -1.0, "区切りを越えるまで大きく出さない")
	fx.on_event({"type": "milestone", "size": 2}, 1000)
	ok(fx.milestone_t(1001) >= 0.0, "区切りを越えたら出す")
	eq(fx.milestone_t(1000 + B.MILESTONE_MS + 1), -1.0, "1 回で消える")
	return true


func test_sfx_same_sound_not_doubled_in_frame() -> bool:
	var s := Sfx.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(s)
	ok(s.play("gobble"), "鳴る")
	ok(not s.play("gobble", 3), "同じフレームの同じ音は鳴らさない")
	ok(s.play("bump"), "別の音は鳴る")
	ok(not s.play("no_such_sound"), "知らない音は鳴らさず続ける")
	eq(s.played, 2, "鳴らした数")
	s.free()
	return true


func test_camera_pulls_back_with_size() -> bool:
	eq(Camera.zoom_for(1.0), 1.0, "小さいうちは寄りのまま")
	var prev := 2.0
	for size: float in [1.5, 2.0, 5.0, 10.0, 40.0]:
		var z := Camera.zoom_for(size)
		ok(z < prev, "大きさ %.1f で引かない" % size)
		prev = z
	eq(Camera.zoom_for(100000.0), B.CAM_ZOOM_MIN, "引きの上限")
	var c := Camera.new()
	c.snap_to(5000.0, 6.0, 16000.0)
	eq(c.origin().y, B.GROUND_SCREEN_Y, "地面の高さは変わらない")
	c.snap_to(5000.0, 1.0, 16000.0)
	eq(c.origin().y, B.GROUND_SCREEN_Y, "地面の高さは変わらない(寄り)")
	eq(c.x, 5000.0, "竜巻を真ん中に")
	c.snap_to(10.0, 1.0, 16000.0)
	eq(c.x, c.half_w(), "面の左の端より外は見せない")
	return true


func test_ac8_orbit_never_over_max_on_every_stage() -> bool:
	for id: String in StageStore.list_ids():
		var worst := [0, 0]
		each_tick(func(w: World, ms: int) -> void:
			w.events()
			var placed := Orbit.place(Orbit.items_of(w.snapshot(0.0)["recent_gobbled"]), w.twister.size, ms / 1000.0)
			var n: int = placed["back"].size() + placed["front"].size()
			worst[0] = maxi(worst[0], n)
			worst[1] = maxi(worst[1], w.twister.serial), id)
		ok(worst[1] > B.ORBIT_MAX, "%s: 巻き込んだ数 %d が ORBIT_MAX を超える(試験が空振りしていない)" % [id, worst[1]])
		eq(worst[0], B.ORBIT_MAX, "%s: 回して見せる数の最大" % id)
	return true


func test_orbit_positions_stable_when_more_added() -> bool:
	var recent: Array = []
	for n in range(1, 11):
		recent.append({"kind": "can", "n": n})
	var before := Orbit.items_of(recent)
	recent.append({"kind": "ball", "n": 11})
	var after := Orbit.items_of(recent)
	eq(after.slice(0, 10), before, "増えても前の物の高さと角度は変わらない")
	var many: Array = []
	for n in 500:
		many.append([0.5, n * 0.1, "can"])
	var placed := Orbit.place(many, 3.0, 1.0)
	eq(placed["back"].size() + placed["front"].size(), B.ORBIT_MAX, "place も ORBIT_MAX で切る")
	return true


func test_screen_scripts_load() -> bool:
	for path: String in ["res://ui/main.gd", "res://ui/stage_view.gd", "res://ui/result.gd", "res://ui/title.gd", "res://ui/area_select.gd",
			"res://ui/settings.gd", "res://ui/keys.gd", "res://ui/pause.gd"]:
		var script := load(path) as Script
		ok(script != null and script.can_instantiate(), "%s を読める(構文エラーが無い)" % path)
	return true


func test_every_kind_has_a_name() -> bool:
	var cat: Dictionary = StageStore.load_catalog()["catalog"]
	for k: String in cat:
		ok(S.KIND_NAMES.has(k), "%s の名前が strings.gd に無い(結果の画面)" % k)
	return true


func test_result_lines() -> bool:
	var rows: Array = []
	for i in B.RESULT_ROWS_MAX + 3:
		rows.append(["can", i + 1, 0.1 * (i + 1)])
	var lines := Result.lines({"rows": rows})
	eq(lines.size(), B.RESULT_ROWS_MAX + 1, "上限の数と「ほか」の行")
	eq(lines[0], S.RESULT_ROW_FMT % ["空き缶", 1, 0.1], "名前・数・重さ")
	eq(lines[-1], S.RESULT_MORE_FMT % 3, "ほか 3 種")
	eq(Result.lines({"rows": []}), [S.RESULT_NONE], "何も無い時")
	return true


func test_all_sounds_load() -> bool:
	var s := Sfx.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(s)
	for n: String in Sfx.NAMES:
		ok(s.play(n), "%s を鳴らせる(assets/sfx に WAV がある)" % n)
	s.free()
	return true


func test_background_does_not_slide_when_zoom_changes() -> bool:
	# 背景は画面の真ん中を中心に縮む: ずれ 1500 で寄りを 0.3 → 0.2 にしても、画面の真ん中にある絵の点(絵の px)は変わらない
	var SV := preload("res://ui/stage_view.gd")
	for zooms: Array in [[0.3, 0.2], [1.0, 0.06]]:
		var at := []
		for z: float in zooms:
			var k: float = SV.bg_scale(z)
			var tiles: Array = SV.bg_tiles(1500.0, 1280.0, k)
			ok(tiles[0] <= 0.0 and tiles[-1] + 1280.0 * k >= B.SCREEN_W, "寄り %s で画面の幅を覆う" % z)
			var x0: float = tiles.filter(func(x: float) -> bool: return x <= B.SCREEN_W * 0.5)[-1]
			at.append((B.SCREEN_W * 0.5 - x0) / k)  # 真ん中にある絵の点
		ok(absf(at[0] - at[1]) < 0.01, "寄り %s で真ん中の絵の点が %.2f → %.2f に滑った" % [zooms, at[0], at[1]])
	return true


func test_flash_paints_white_silhouette() -> bool:
	# 白い光は絵の形を白で塗る(0.4.0〜0.5.0 は足し算で、色の濃い物・暗い物が白くならなかった。窓で確かめた 0.5.1)
	var v: Node2D = preload("res://ui/stage_view.gd").new()
	v._ready()
	var m: Material = v.glow.material
	ok(m is ShaderMaterial, "光は ShaderMaterial で塗る")
	var code: String = (m as ShaderMaterial).shader.code if m is ShaderMaterial else ""
	ok(code.contains("COLOR = vec4(1.0, 1.0, 1.0, texture(TEXTURE, UV).a)"), "色は白で、形(透明度)だけを絵から取る")
	v.free()
	return true


# 1 型・2 型の見え方(Machado ほか 2009、強さ 1.0。線形 RGB に掛ける)
const PROTAN := [[0.152286, 1.052583, -0.204868], [0.114503, 0.786281, 0.099216], [-0.003882, -0.048116, 1.051998]]
const DEUTAN := [[0.367322, 0.860646, -0.227968], [0.280085, 0.672501, 0.047413], [-0.011820, 0.042940, 0.968881]]


## 色 c を見え方 m(空なら普通)で見た時の相対輝度。
static func seen_luminance(c: Color, m: Array) -> float:
	var l := [c.srgb_to_linear().r, c.srgb_to_linear().g, c.srgb_to_linear().b]
	if not m.is_empty():
		var s := []
		for row: Array in m:
			s.append(clampf(row[0] * l[0] + row[1] * l[1] + row[2] * l[2], 0.0, 1.0))
		l = s
	return 0.2126 * l[0] + 0.7152 * l[1] + 0.0722 * l[2]


## コントラスト比(WCAG の式、1〜21)。
static func contrast(a: Color, b: Color, m: Array) -> float:
	var la := seen_luminance(a, m)
	var lb := seen_luminance(b, m)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)


func test_big_bar_stands_out_for_three_visions() -> bool:
	# 飲めない印の帯は、下の地面・地面の縞・区域の空と 3 以上(WCAG の UI 部品の目安)、暗く寄せた物(帯の付く物と、隣の飲めない物)と 2 以上離れる。
	# 普通・1 型・2 型の 3 つの見え方で測る。0.5.0 の #FF6A4D は地面と 1 型で 2.1 しかなく、都心で引いた時に飲めないビルが紛れた(窓で確かめた 0.5.1)
	const Kit := preload("res://ui/kit.gd")
	var bar: Color = Kit.UI["big_bar"]
	var tint: Color = Kit.UI["big_tint"]
	for vision: Array in [["普通", []], ["1 型", PROTAN], ["2 型", DEUTAN]]:
		var m: Array = vision[1]
		var under := {"地面": Kit.color("ground"), "地面の縞": Kit.UI["ground_stripe"]}
		for a: int in Kit.BG_SKY:
			under["区域 %d の空" % a] = Kit.BG_SKY[a]
		for name: String in under:
			var r := contrast(bar, under[name], m)
			ok(r >= 3.0, "%s: 帯と%sのコントラスト比 %.2f が 3 より小さい" % [vision[0], name, r])
		var worst := 99.0
		var worst_key := ""
		for k: String in Kit.PALETTE:
			var r := contrast(bar, Kit.color(k) * tint, m)
			if r < worst:
				worst = r
				worst_key = k
		ok(worst >= 2.0, "%s: 帯と暗く寄せた物(%s)のコントラスト比 %.2f が 2 より小さい" % [vision[0], worst_key, worst])
	return true


func test_building_bar_is_thicker_and_drawn_after_props() -> bool:
	# 建物の帯は物の帯より太い。帯は描く時に集めておき、置いてある物を全部描いた後に描く(手前の看板などに隠れない、0.5.1)
	ok(B.BIG_BAR_BUILDING_PX >= B.BIG_BAR_PX * 2.0, "建物の帯は物の倍以上の太さ")
	var v: Node2D = preload("res://ui/stage_view.gd").new()
	v._ready()  # 子のノードを木に付ける(付けないと free で残る)
	v._big_mark(100.0, 40.0, 1, 0)
	v._big_mark(300.0, 80.0, -1, 0, B.BIG_BAR_BUILDING_PX)
	eq(v._bars.size(), 2, "印はその場で描かずに集める")
	ok((v._bars[1] as Rect2).size.y > (v._bars[0] as Rect2).size.y, "建物の帯の方が太い")
	v.free()
	return true
