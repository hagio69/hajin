"""스케줄관리 앱 아이콘 생성 스크립트 (S 모양 그라데이션)."""
import math, os, sys
import cairocffi as cairo

ROOT = sys.argv[1] if len(sys.argv) > 1 else "."
RES = os.path.join(ROOT, "android/app/src/main/res")

# 100x100 기준 S 경로 (큐빅 베지어)
S_PATH = [
    ("M", 67, 31),
    ("C", 63, 23, 56, 20, 50, 20),
    ("C", 40, 20, 32, 26, 32, 35.5),
    ("C", 32, 45.5, 41.5, 48, 50, 50),
    ("C", 58.5, 52, 68, 54.5, 68, 64.5),
    ("C", 68, 74, 60, 80, 50, 80),
    ("C", 43, 80, 36, 77, 32.5, 69.5),
]
STOPS = [(0.0, (0x4F, 0x46, 0xE5)), (0.55, (0x8B, 0x5C, 0xF6)), (1.0, (0xEC, 0x48, 0x99))]


def gradient(x0, y0, x1, y1):
    g = cairo.LinearGradient(x0, y0, x1, y1)
    for off, (r, gg, b) in STOPS:
        g.add_color_stop_rgb(off, r / 255, gg / 255, b / 255)
    return g


def s_path(ctx, scale, ox, oy):
    for cmd in S_PATH:
        pts = [v * scale for v in cmd[1:]]
        if cmd[0] == "M":
            ctx.move_to(pts[0] + ox, pts[1] + oy)
        else:
            ctx.curve_to(pts[0] + ox, pts[1] + oy, pts[2] + ox, pts[3] + oy, pts[4] + ox, pts[5] + oy)


def draw_s(ctx, size, box, stroke):
    """size 캔버스 중앙에 box 크기의 S를 그림."""
    scale = box / 100
    ox = oy = (size - box) / 2
    # 그림자
    ctx.save()
    s_path(ctx, scale, ox, oy + size * 0.012)
    ctx.set_line_width(stroke * scale)
    ctx.set_line_cap(cairo.LINE_CAP_ROUND)
    ctx.set_source_rgba(0.12, 0.05, 0.35, 0.28)
    ctx.stroke()
    ctx.restore()
    s_path(ctx, scale, ox, oy)
    ctx.set_line_width(stroke * scale)
    ctx.set_line_cap(cairo.LINE_CAP_ROUND)
    ctx.set_source_rgb(1, 1, 1)
    ctx.stroke()
    # 포인트 점(일정 표시)
    ctx.arc(ox + 72 * scale, oy + 27 * scale, 5.2 * scale, 0, 2 * math.pi)
    ctx.set_source_rgb(1, 0.85, 0.35)
    ctx.fill()


def rounded(ctx, x, y, w, h, r):
    ctx.new_sub_path()
    ctx.arc(x + w - r, y + r, r, -math.pi / 2, 0)
    ctx.arc(x + w - r, y + h - r, r, 0, math.pi / 2)
    ctx.arc(x + r, y + h - r, r, math.pi / 2, math.pi)
    ctx.arc(x + r, y + r, r, math.pi, 3 * math.pi / 2)
    ctx.close_path()


def background(ctx, size, shape):
    if shape == "rounded":
        m = size * 0.04
        rounded(ctx, m, m, size - 2 * m, size - 2 * m, size * 0.22)
    else:
        ctx.rectangle(0, 0, size, size)
    ctx.set_source(gradient(0, 0, size, size))
    ctx.fill_preserve()
    # 은은한 하이라이트
    hl = cairo.RadialGradient(size * 0.25, size * 0.15, 0, size * 0.25, size * 0.15, size * 0.8)
    hl.add_color_stop_rgba(0, 1, 1, 1, 0.22)
    hl.add_color_stop_rgba(1, 1, 1, 1, 0)
    ctx.set_source(hl)
    ctx.fill()


def save(surface, path):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    surface.write_to_png(path)


def legacy(size, path):
    s = cairo.ImageSurface(cairo.FORMAT_ARGB32, size, size)
    c = cairo.Context(s)
    background(c, size, "rounded")
    draw_s(c, size, size * 0.66, 13)
    save(s, path)


def adaptive_fg(size, path):
    s = cairo.ImageSurface(cairo.FORMAT_ARGB32, size, size)
    c = cairo.Context(s)
    draw_s(c, size, size * 0.56, 13)  # 66/108 안전 영역 안
    save(s, path)


def adaptive_bg(size, path):
    s = cairo.ImageSurface(cairo.FORMAT_ARGB32, size, size)
    c = cairo.Context(s)
    background(c, size, "full")
    save(s, path)


dens = {"mdpi": 1, "hdpi": 1.5, "xhdpi": 2, "xxhdpi": 3, "xxxhdpi": 4}
for d, f in dens.items():
    legacy(int(48 * f), f"{RES}/mipmap-{d}/ic_launcher.png")
    adaptive_fg(int(108 * f), f"{RES}/mipmap-{d}/ic_launcher_foreground.png")
    adaptive_bg(int(108 * f), f"{RES}/mipmap-{d}/ic_launcher_background.png")

legacy(1024, os.path.join(ROOT, "assets/icon/app_icon.png"))
print("done")
