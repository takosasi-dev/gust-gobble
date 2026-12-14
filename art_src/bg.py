# 面の奥の背景(区域ごとに 1 枚。FR-21)。1280 x 640(1 m = 80 px の 1 倍)で描き、画面の地面の線(下から 80 px)より上に敷く。
# ui/stage_view.gd が画面に固定して置き、カメラの横の動きの BG_PARALLAX 倍だけずらして横に 2 枚並べる(視差。絵は横に 1 周でつながる)。
# 遊びの物より暗く・彩度を下げ、輪郭を描かない(前の物と見分けやすく)。人と動物は描かない(INV-4)。区域 1 公園(丘と木立と柵)・
# 2 住宅街(屋根の並びと電柱と電線)・3 港(海と岸壁のクレーンと船)・4 都心(高さの違うビルと窓の格子)。座標は m(1 m = 80 px)。
# 写し元: rubble-route の art_src/bg.py(コミット 58c1a1f)の作り(区域ごとにコマを分け、要らない区域の物は hide_render で隠す)。
import math

W, H = 16.0, 8.0
FRAMES = {"a1": 1, "a2": 3, "a3": 5, "a4": 7}
SKY = {"a1": "#46576A", "a2": "#4A5266", "a3": "#435468", "a4": "#3C4256"}


def build(kit):
    import _parts as pt
    for light in kit.bpy.data.lights:
        light.use_shadow = False
    made = {a: [] for a in FRAMES}

    def box(area, size, loc, col, rot=(0, 0, 0), wrap=True):
        """loc は (x, 奥行き y, z)。横の 1 周の外へはみ出す物は反対の側にも置く(継ぎ目でつながる)。"""
        for dx in ((-W, 0.0, W) if wrap else (0.0,)):
            made[area].append(pt.box(kit, f"{area}_{len(made[area])}", size, (loc[0] + dx, loc[1], loc[2]), col, min(size) * 0.1, 0.0,
                                     rot=rot))

    def ball(area, r, loc, col):
        for dx in (-W, 0.0, W):
            made[area].append(kit.shape("ball", f"{area}_{len(made[area])}", r, (loc[0] + dx, loc[1], loc[2]), col, line=None))

    def gable(area, w, h, x, z, col, y=7.0):
        import _bld as bd
        for dx in (-W, 0.0, W):
            o = bd.prism(kit, f"{area}_{len(made[area])}", w, 1.0, h, (x + dx, y, z), col, 0.0, overhang=0.1)
            made[area].append(o)

    for a, col in SKY.items():
        box(a, (W + 2, 0.2, H + 2), (W / 2, 9.5, H / 2), col, wrap=False)
        for poly in made[a][-1].data.polygons:  # 空は平らに塗る(なめらかな陰だと大きな面に斜めの段が出る)
            poly.use_smooth = False
    # 区域 1 公園: 遠くの丘・木立(葉の玉)・低い柵
    for x, r, h in ((2.0, 4.5, 1.6), (9.0, 5.5, 2.2), (14.5, 4.0, 1.4)):
        ball("a1", (r, 0.5, h), (x, 9.0, 0.0), "#45574F")
    for i in range(11):
        x = 0.7 + i * 1.45
        h = 1.0 + 0.5 * math.sin(i * 1.7)
        box("a1", (0.12, 0.2, h), (x, 8.0, h / 2), "#3F4A43")
        ball("a1", (0.75, 0.4, 0.65 + 0.15 * math.cos(i)), (x, 8.0, h + 0.4), "#3B4D44" if i % 2 else "#3F5246")
    for i in range(16):
        box("a1", (0.08, 0.1, 0.55), (0.5 + i, 7.0, 0.28), "#4E554E")
    box("a1", (W + 2, 0.1, 0.06), (W / 2, 7.0, 0.42), "#4E554E", wrap=False)
    # 区域 2 住宅街: 屋根の並び・ぼんやり点いた窓・電柱と電線
    for i in range(8):
        x = 1.0 + i * 2.0
        w, h = 1.6 + 0.3 * (i % 3), 1.0 + 0.35 * ((i * 5) % 3)
        box("a2", (w, 1.0, h), (x, 7.0, h / 2), "#4C5160" if i % 2 else "#525666")
        gable("a2", w, 0.7, x, h, "#444756")
        box("a2", (0.3, 0.05, 0.25), (x - w * 0.2, 6.45, h * 0.6), "#6B6754")
    for x in (3.0, 11.0):
        box("a2", (0.14, 0.2, 4.2), (x, 6.5, 2.1), "#3E414C")
        box("a2", (1.0, 0.15, 0.1), (x, 6.5, 3.9), "#3E414C")
    for z in (3.75, 3.95):
        box("a2", (W + 2, 0.05, 0.03), (W / 2, 6.6, z), "#3A3D47", wrap=False)
    # 区域 3 港: 海の帯・岸壁・クレーン 2 基・船 2 隻・灯台
    box("a3", (W + 2, 0.4, 1.2), (W / 2, 8.5, 0.6), "#3A5064", wrap=False)
    for k in range(3):
        box("a3", (W + 2, 0.1, 0.04), (W / 2, 8.2, 0.3 + k * 0.35), "#46607A", wrap=False)
    for x in (3.5, 11.5):
        for s in (-0.8, 0.8):
            box("a3", (0.15, 0.3, 4.2), (x + s, 7.0, 2.1), "#4B5361")
        box("a3", (3.6, 0.3, 0.35), (x + 0.6, 7.0, 4.3), "#4B5361")
        box("a3", (0.5, 0.4, 0.5), (x + 0.2, 6.9, 3.9), "#565C68")
    for x, w in ((7.0, 3.2), (14.6, 2.4)):
        box("a3", (w, 1.0, 0.7), (x, 7.6, 0.7), "#424B59")
        box("a3", (w * 0.35, 0.8, 0.6), (x - w * 0.15, 7.6, 1.35), "#505866")
    box("a3", (0.4, 0.4, 2.6), (0.6, 8.0, 1.3), "#5A5E66")
    box("a3", (0.5, 0.5, 0.35), (0.6, 8.0, 2.75), "#6E6A55")
    # 区域 4 都心: 高さの違うビル・窓の格子・屋上の柱
    for i in range(9):
        x = 0.9 + i * 1.8
        h = 2.6 + 2.2 * abs(math.sin(i * 2.3)) + (1.2 if i % 4 == 1 else 0.0)
        w = 1.4 + 0.3 * (i % 2)
        box("a4", (w, 1.0, h), (x, 7.5, h / 2), "#444A5E" if i % 2 else "#4B5266")
        for zr in range(int(h / 0.6) - 1):
            box("a4", (w * 0.7, 0.05, 0.12), (x, 6.95, 0.5 + zr * 0.6), "#56607A")
        if i % 3 == 0:
            box("a4", (0.08, 0.1, 0.9), (x, 7.5, h + 0.45), "#3E4355")
    for area, f in FRAMES.items():
        for obj in made[area]:
            for fr, hide in ((0, True), (f, False), (f + 1, True)):
                obj.hide_render = hide
                obj.keyframe_insert("hide_render", frame=fr)
    return {
        "size_px": (1280, 640),
        "center_m": (W / 2, H / 2),
        "px_per_m": 80,
        "pivot_m": (0.0, 0.0),  # 左下(画面の地面の線に合わせる)
        "animations": {a: {"start": f, "end": f, "step": 1, "loop": False, "fps": 1} for a, f in FRAMES.items()},
    }
