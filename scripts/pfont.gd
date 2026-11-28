# The game's own pixel font (the same glyphs as the browser version), drawn from a small atlas.
extends RefCounted

const D = preload("res://scripts/gen_data.gd")
var fonts := {}

func _init() -> void:
    for fname in D.FONT:
        var F: Dictionary = D.FONT[fname]
        var h: int = F["h"]
        var total = 1
        for ch in F["glyphs"]:
            total += int(F["glyphs"][ch]["w"]) + 1
        var img = Image.create_empty(total, h, false, Image.FORMAT_RGBA8)
        img.fill(Color(0, 0, 0, 0))
        var map = {}
        var x = 0
        for ch in F["glyphs"]:
            var g: Dictionary = F["glyphs"][ch]
            var w: int = g["w"]
            var rows: Array = g["rows"]
            for yy in range(mini(rows.size(), h)):
                var row: Array = rows[yy]
                for xx in range(mini(row.size(), w)):
                    if row[xx]:
                        img.set_pixel(x + xx, yy, Color.WHITE)
            map[ch] = Vector2i(x, w)
            x += w + 1
        fonts[fname] = {"tex": ImageTexture.create_from_image(img), "h": h, "space": int(F["space"]), "gap": int(F["gap"]), "map": map}

func measure(s: String, font: String = "big", scale: int = 1) -> int:
    var F: Dictionary = fonts[font]
    var w = 0
    var n = 0
    for i in range(s.length()):
        var ch = s[i]
        if ch == " ":
            w += int(F["space"]) + int(F["gap"])
        elif F["map"].has(ch):
            w += int(F["map"][ch].y) + int(F["gap"])
        n += 1
    if n > 0:
        w -= int(F["gap"])
    return w * scale

# align: 0 left, 1 center, 2 right
func draw(ci: CanvasItem, s: String, x: float, y: float, col: Color, font: String = "big", align: int = 0, scale: int = 1, outline = null, shadow = null) -> void:
    var w = measure(s, font, scale)
    var x0 = roundf(x - (w / 2.0 if align == 1 else (w if align == 2 else 0)))
    var y0 = roundf(y)
    if outline != null:
        for o in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1)]:
            _run(ci, s, x0 + o.x, y0 + o.y, outline, font, scale)
    if shadow != null:
        _run(ci, s, x0 + scale, y0 + scale, shadow, font, scale)
    _run(ci, s, x0, y0, col, font, scale)

func _run(ci: CanvasItem, s: String, x: float, y: float, col: Color, font: String, scale: int) -> void:
    var F: Dictionary = fonts[font]
    var tex: Texture2D = F["tex"]
    var h: int = F["h"]
    var gap: int = F["gap"]
    for i in range(s.length()):
        var ch = s[i]
        if ch == " ":
            x += (int(F["space"]) + gap) * scale
            continue
        if not F["map"].has(ch):
            continue
        var g: Vector2i = F["map"][ch]
        ci.draw_texture_rect_region(tex, Rect2(x, y, g.y * scale, h * scale), Rect2(g.x, 0, g.y, h), col)
        x += (g.y + gap) * scale
