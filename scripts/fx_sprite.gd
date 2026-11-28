# One pixelfx effect, played from its baked sprite sheet.
extends Sprite2D

const D = preload("res://scripts/gen_data.gd")
var meta: Dictionary
var t := 0.0
var follow = null
var dx := 0.0
var dy := 0.0
var until: Callable
var no_flip := false
var stopping := -1.0
var finished := false
var light: PointLight2D = null
var light_e := 0.0
var light_life := 0.0

func setup(fx_name: String, tex: Texture2D, flip: bool) -> void:
    meta = D.FX[fx_name]
    texture = tex
    region_enabled = true
    centered = false
    flip_h = flip
    _frame(0)

func _frame(i: int) -> void:
    var w: int = meta["w"]
    var h: int = meta["h"]
    var cols: int = meta["cols"]
    region_rect = Rect2((i % cols) * w, int(i / cols) * h, w, h)
    var px: float = meta["pivot"][0]
    var py: float = meta["pivot"][1]
    offset = Vector2(-(w - px) if flip_h else -px, -py)

func stop() -> void:
    if stopping < 0:
        stopping = 0.0

# advance; returns true while it should stay alive
func step(dt: float) -> bool:
    t += dt
    var n: int = meta["n"]
    var i = int(t * float(meta["fps"]))
    if meta["loop"]:
        i = i % n
    elif i >= n:
        return false
    _frame(i)
    if until.is_valid() and stopping < 0 and until.call():
        stop()
    if stopping >= 0:
        stopping += dt
        modulate.a = maxf(0.0, 1.0 - stopping / 0.35)
        if stopping >= 0.35:
            return false
    if light:
        var k = 1.0 if light_life <= 0 else clampf(1.0 - t / light_life, 0.0, 1.0)
        light.energy = light_e * k * modulate.a
    return true
