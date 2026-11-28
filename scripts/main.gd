# ASTRA ARENA: a 2.5D pixel fighter inspired by Indian mythology, for two players on one keyboard or two controllers.
# Godot port of the browser game: same rules, numbers and art, with real 2D lights, glow and HDR on top.
extends Node2D

const D = preload("res://scripts/gen_data.gd")
const PFont = preload("res://scripts/pfont.gd")
const FxSprite = preload("res://scripts/fx_sprite.gd")
const SoundNode = preload("res://scripts/sound.gd")
const NetNode = preload("res://scripts/net.gd")
const NetConfig = preload("res://scripts/net_config.gd")

const W := 320
const H := 180
const FLOOR := 118.0
const SY := 0.2
const ZMAX := 225.0
const GRAV := 650.0
const XMIN := 14.0
const XMAX := 306.0
const ROUND_TIME := 75.0
const STEP := 1.0 / 60.0
const INK := Color("#140c10")
const GOLD := Color("#ffd84a")
const CREAM := Color("#fff3d6")
const DIM := Color("#8a7f9a")
const COSMIC = ["#05040a", "#1a0a3a", "#4a1a8c", "#8a5ae0", "#ffb04a", "#ffe27a", "#fff6c4", "#ffffff"]
const OCEAN = ["#02061a", "#0a1a4a", "#14408c", "#2a7ad8", "#7ad4ff", "#c8f0ff", "#ffe27a", "#ffffff"]
const DIVINE_WIND = ["#2a1c08", "#5a3e10", "#9a6c18", "#d8a428", "#ffd84a", "#fff09a", "#ffffff"]
const POISON_PAL = ["#0a1a0e", "#1a3a1e", "#2e6a34", "#4aa04e", "#7ad47a", "#b4f0a8", "#eaffe0"]
# how dark each arena is, so the lights read
const ARENA_LIGHT = {"kishkindha": Color(0.92, 0.92, 0.9), "lanka": Color(0.62, 0.6, 0.76), "battle": Color(0.78, 0.66, 0.62), "ashram": Color(0.66, 0.66, 0.76), "kailash": Color(0.82, 0.84, 0.94), "kurukshetra": Color(0.95, 0.9, 0.84), "manthan": Color(0.62, 0.64, 0.76)}
const ARENA_LAMPS = {"lanka": [[34, 52, "#ffb04a"], [282, 52, "#ffb04a"]], "battle": [[30, 108, "#ff8a2a"], [292, 108, "#ff8a2a"]], "ashram": [[160, 100, "#ffb04a"]], "manthan": [[160, 22, "#8af07a"]], "kailash": [[160, 40, "#c8d8ff"]]}

const FIGHTER_SHADER := """
shader_type canvas_item;
uniform vec4 tint : source_color = vec4(0.0);
uniform float flash = 0.0;
uniform vec4 ghost : source_color = vec4(0.0);
void fragment() {
    vec4 c = texture(TEXTURE, UV);
    c.rgb = mix(c.rgb, tint.rgb, tint.a);
    c.rgb = mix(c.rgb, vec3(1.0), flash);
    if (ghost.a > 0.0) { c = vec4(ghost.rgb * 1.4, c.a * ghost.a); }
    COLOR = c * COLOR;
}
"""

# ---------------------------------------------------------------- the people and things in a match
class Ghost:
    var x = 0.0
    var z = 0.0
    var h = 0.0
    var face = 1.0
    var vx = 0.0
    var vz = 0.0
    var dead = false
    var scale = 1.0

class Fighter:
    var id = 0
    var key = ""
    var lo: Dictionary
    var name = ""
    var cls = ""
    var cls_name = ""
    var wname = ""
    var weapon_key = ""
    var atk_set = "null"
    var el: Dictionary
    var sup: Dictionary
    var sup_key = ""
    var hud = Color.WHITE
    var ring = ""
    var halo = ""
    var archer = false
    var mage = false
    var vanara = false
    var double_jump = false
    var max_hp = 100.0
    var hp = 100.0
    var hp_show = 100.0
    var meter = 0.0
    var x = 0.0
    var z = 0.0
    var h = 0.0
    var vx = 0.0
    var vz = 0.0
    var vh = 0.0
    var face = 1.0
    var slow = 0.0
    var bash_cd = 0.0
    var bash_t = 0.0
    var inv = 0.0
    var cool = 0.0
    var dodge_cd = 0.0
    var hurt_t = 0.0
    var charge = 0.0
    var aiming = false
    var atk = null
    var rolling = false
    var roll_t = 0.0
    var rdx = 0.0
    var rdz = 0.0
    var on_g = true
    var slamming = false
    var land_t = 0.0
    var giant = 0.0
    var shield = 0.0
    var fly = 0.0
    var diving = false
    var burn = 0.0
    var burn_el = null
    var poison = 0.0
    var dot_t = 0.0
    var burn_fx = null
    var poison_fx = null
    var flash = 0.0
    var at = 0.0
    var scale = 1.0
    var loosed_t = 0.0
    var cast_t = 0.0
    var buf = 0.0
    var charged_ping = false
    var jumps = 0
    var ko = false
    var ai = null
    var block_t = -9.0
    var last_hit_t = -9.0
    var combo = 0
    var combo_t = -9.0
    var best_combo = 0
    var combo_pop = 0.0
    var squash = 0.0
    var trail: Array = []
    var trail_pos: Array = []
    var node: Node2D
    var spr: Sprite2D
    var ghosts: Array = []
    var aura: PointLight2D

class Shot:
    var id = 0
    var fxn = ""
    var k = "arrow"
    var el: Dictionary
    var big = false
    var owner = 0
    var x = 0.0
    var z = 0.0
    var h = 0.0
    var vx = 0.0
    var vz = 0.0
    var vh = 0.0
    var dmg = 0.0
    var pierce = false
    var turn = 0.0
    var knock = 0.0
    var life = 2.0
    var weave = 0.0
    var poison = 0.0
    var t = 0.0
    var hit = false
    var dead = false
    var trail: Array = []
    var node: Node2D
    var fx = null
    var light: PointLight2D

class Hazard:
    var owner = 0
    var t = 0.0
    var life = 1.0
    var step: Callable
    var hit = false
    var dead = false
    var dec = 0.0
    var tick = 0.0
    var dealt = 0.0

# ---------------------------------------------------------------- state
var font: PFont
var snd: SoundNode
var ELS := {}
var sheets := {}
var fx_tex := {}
var light_tex: Texture2D
var glow_mat: CanvasItemMaterial
var fighter_shader: Shader

var bg: Sprite2D
var cmod: CanvasModulate
var env_node: WorldEnvironment
var sky_node: Node2D
var amb_root: Node2D
var atmo_node: Node2D
var atmo_add: Node2D
var floor_node: Node2D
var fx_back: Node2D
var dim_node: Node2D
var world: Node2D
var fx_front: Node2D
var over_add: Node2D
var lights_root: Node2D
var cam: Camera2D
var hud_layer: CanvasLayer
var hud: Node2D
var hud_fx: Node2D
var deva_labels: Array = []
var deva_used := 0
var deva_font: SystemFont

var FXL: Array = []
var AMB: Array = []
var lamps: Array = []
var temp_lights: Array = []
var arena_key := "lanka"
var G = null
var scene_name := "title"
var scene_t := 0.0
var mode := "2p"
var LO: Array = []
var cpu_set := false
var IN: Array = [null, null]
var MENU := {"mode": 0, "arena": 1, "ctrl": false}
var CTL := {"row": 0, "col": 0, "waiting": null, "msg": "", "msg_t": 0.0}
var FORGE := {"who": 0, "row": 0, "lo": {}, "editing": false, "typed": "", "name_idx": 0, "fired": false}
var nums: Array = []
var title_def: Array = []

# ---- online play: the room's creator (side 0) runs the match; the friend (side 1) sends inputs and shows what it is sent
var net: NetNode
var ON := {"sub": "menu", "row": 0, "code": "", "want": "", "msg": "", "msg_t": 0.0, "side": 0, "remote_lo": null, "ready": false, "pend": 0}
const CODE_CHARS := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
const FSYNC = ["x", "z", "h", "vx", "vz", "vh", "face", "hp", "hp_show", "meter", "rolling", "roll_t", "hurt_t", "cast_t", "diving", "fly", "slamming", "land_t", "aiming", "charge", "loosed_t", "on_g", "at", "scale", "flash", "inv", "giant", "shield", "burn", "poison", "ko", "combo", "combo_t", "squash"]
const GSYNC = ["t", "timer", "phase", "phase_t", "wins", "round", "banner", "card", "super_cast", "sky", "shake", "flash", "zoom", "kick", "winner", "show_results", "iris"]
var OUTBOX: Array = []
var REMOTE_Q: Array = []
var remote_last: Array = [0.0, 0.0, false, false, false, false, false]
var SNAPQ: Array = []
var NFX := {}
var NSHOT := {}
var fx_seq := 0
var shot_seq := 0
var replaying := false

# ---------------------------------------------------------------- input
const KEYS_VERSION := 2
const BIND_ACTIONS = ["up", "down", "left", "right", "jump", "atk", "sup", "roll"]
var KEYS := {}
var held_keys := {}
var prev := [{}, {}]
var text_hook: Callable
var any_key := false
var esc_pressed := false

func default_keys() -> Dictionary:
    return {
        "p1": {"up": str(KEY_W), "left": str(KEY_A), "down": str(KEY_S), "right": str(KEY_D), "jump": str(KEY_C), "atk": str(KEY_F), "sup": str(KEY_G), "roll": "%dL" % KEY_SHIFT},
        "p2": {"up": str(KEY_UP), "left": str(KEY_LEFT), "down": str(KEY_DOWN), "right": str(KEY_RIGHT), "jump": str(KEY_SLASH), "atk": str(KEY_PERIOD), "sup": str(KEY_COMMA), "roll": "%dR" % KEY_SHIFT},
    }

func key_code(e: InputEventKey) -> String:
    var k: int = e.physical_keycode
    if k == 0:
        k = e.keycode
    if k == KEY_SHIFT or k == KEY_CTRL or k == KEY_ALT:
        return "%d%s" % [k, "R" if e.location == KEY_LOCATION_RIGHT else "L"]
    return str(k)

func key_name(code: String) -> String:
    if code.ends_with("L") or code.ends_with("R"):
        var side = code.right(1)
        var base = OS.get_keycode_string(int(code.left(code.length() - 1)))
        return (side + base).to_upper()
    var n = OS.get_keycode_string(int(code)).to_upper()
    return n if n != "" else "?"

func key_of(who: int, act: String) -> String:
    return key_name(KEYS["p2" if who else "p1"][act])

func reserved(code: String) -> bool:
    return code in [str(KEY_ESCAPE), str(KEY_ENTER), str(KEY_KP_ENTER), str(KEY_M), str(KEY_F11), str(KEY_P), str(KEY_BACKSPACE)]

func bind_key(p: String, a: String, code: String) -> bool:
    if reserved(code):
        return false
    # whoever had this key before gets the key this action had
    var old: String = KEYS[p][a]
    for pp in ["p1", "p2"]:
        for aa in BIND_ACTIONS:
            if KEYS[pp][aa] == code:
                KEYS[pp][aa] = old
    KEYS[p][a] = code
    save_cfg()
    return true

func _input(ev: InputEvent) -> void:
    if ev is InputEventKey:
        var e = ev as InputEventKey
        var code = key_code(e)
        if e.pressed and not e.echo:
            if text_hook.is_valid():
                text_hook.call(e)
                get_viewport().set_input_as_handled()
                return
            any_key = true
            if e.physical_keycode == KEY_ESCAPE:
                esc_pressed = true
            if e.physical_keycode == KEY_M and not FORGE["editing"]:
                snd.toggle()
            if e.physical_keycode == KEY_F11:
                var full = DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
                DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)
        if not e.echo:
            held_keys[code] = e.pressed
    elif ev is InputEventJoypadButton and ev.is_pressed():
        any_key = true

func pad_for(i: int) -> int:
    var pads = Input.get_connected_joypads()
    return pads[i] if pads.size() > i else -1

func read_raw(set_names: Array, pad_ids: Array) -> Dictionary:
    var hd = {"up": false, "down": false, "left": false, "right": false, "jump": false, "atk": false, "sup": false, "roll": false, "enter": false, "start": false, "back": false}
    for sn in set_names:
        for a in BIND_ACTIONS:
            if held_keys.get(KEYS[sn][a], false):
                hd[a] = true
    if held_keys.get(str(KEY_ENTER), false) or held_keys.get(str(KEY_KP_ENTER), false):
        hd["enter"] = true
    if held_keys.get(str(KEY_P), false):
        hd["start"] = true
    if held_keys.get(str(KEY_ESCAPE), false) or held_keys.get(str(KEY_BACKSPACE), false):
        hd["back"] = true
    var mx = 0.0
    var mz = 0.0
    for pid in pad_ids:
        if pid < 0:
            continue
        var ax = Input.get_joy_axis(pid, JOY_AXIS_LEFT_X)
        var ay = Input.get_joy_axis(pid, JOY_AXIS_LEFT_Y)
        if absf(ax) > 0.3:
            mx = ax
        if absf(ay) > 0.3:
            mz = ay
        if Input.is_joy_button_pressed(pid, JOY_BUTTON_DPAD_LEFT) or ax < -0.5:
            hd["left"] = true
        if Input.is_joy_button_pressed(pid, JOY_BUTTON_DPAD_RIGHT) or ax > 0.5:
            hd["right"] = true
        if Input.is_joy_button_pressed(pid, JOY_BUTTON_DPAD_UP) or ay < -0.5:
            hd["up"] = true
        if Input.is_joy_button_pressed(pid, JOY_BUTTON_DPAD_DOWN) or ay > 0.5:
            hd["down"] = true
        if Input.is_joy_button_pressed(pid, JOY_BUTTON_A):
            hd["jump"] = true
        if Input.is_joy_button_pressed(pid, JOY_BUTTON_X):
            hd["atk"] = true
        if Input.is_joy_button_pressed(pid, JOY_BUTTON_Y) or Input.get_joy_axis(pid, JOY_AXIS_TRIGGER_LEFT) > 0.5:
            hd["sup"] = true
        if Input.is_joy_button_pressed(pid, JOY_BUTTON_B) or Input.is_joy_button_pressed(pid, JOY_BUTTON_LEFT_SHOULDER) or Input.is_joy_button_pressed(pid, JOY_BUTTON_RIGHT_SHOULDER):
            hd["roll"] = true
        if Input.is_joy_button_pressed(pid, JOY_BUTTON_START):
            hd["start"] = true
        if Input.is_joy_button_pressed(pid, JOY_BUTTON_BACK):
            hd["back"] = true
    if mx == 0.0:
        mx = (1.0 if hd["right"] else 0.0) - (1.0 if hd["left"] else 0.0)
    if mz == 0.0:
        mz = (1.0 if hd["down"] else 0.0) - (1.0 if hd["up"] else 0.0)
    return {"mx": mx, "mz": mz, "held": hd}

func read_player(i: int, merged := false) -> Dictionary:
    var r: Dictionary
    if merged:
        r = read_raw(["p1", "p2"], [pad_for(0), pad_for(1)])
    else:
        r = read_raw(["p2" if i else "p1"], [pad_for(i)])
    var pressed = {}
    var p: Dictionary = prev[i]
    for k in r["held"]:
        pressed[k] = r["held"][k] and not p.get(k, false)
    prev[i] = r["held"]
    r["pressed"] = pressed
    return r

func to_fight(r: Dictionary) -> Dictionary:
    return {"mx": r["mx"], "mz": r["mz"], "atk_held": r["held"]["atk"], "jump_p": r["pressed"]["jump"], "atk_p": r["pressed"]["atk"], "sup_p": r["pressed"]["sup"], "roll_p": r["pressed"]["roll"]}

# ---------------------------------------------------------------- saving
func save_cfg() -> void:
    var c = ConfigFile.new()
    c.set_value("game", "loadouts", LO)
    c.set_value("game", "cpu_set", cpu_set)
    c.set_value("game", "keys", KEYS)
    c.set_value("game", "keys_version", KEYS_VERSION)
    c.set_value("game", "sound", snd.on if snd else true)
    c.save("user://astra_arena.cfg")

func load_cfg() -> void:
    LO = [default_loadout(0), default_loadout(1)]
    KEYS = default_keys()
    var c = ConfigFile.new()
    if c.load("user://astra_arena.cfg") != OK:
        return
    var l = c.get_value("game", "loadouts", null)
    if l is Array and l.size() == 2:
        LO = [fix_loadout(l[0]), fix_loadout(l[1])]
    cpu_set = c.get_value("game", "cpu_set", false)
    var k = c.get_value("game", "keys", null)
    if k is Dictionary and k.has("p1") and k.has("p2") and c.get_value("game", "keys_version", 1) == KEYS_VERSION:
        for p in ["p1", "p2"]:
            for a in BIND_ACTIONS:
                if k[p].has(a):
                    KEYS[p][a] = str(k[p][a])
    if not c.get_value("game", "sound", true):
        snd.toggle()

# ---------------------------------------------------------------- loadouts
func first_key(d: Dictionary) -> String:
    return d.keys()[0]

func default_loadout(i: int) -> Dictionary:
    if i == 0:
        return {"name": "ARJUNA", "cls": "manava", "weapon": "gandiva", "special": "brahmastra"}
    return {"name": "MAYA", "cls": "asura", "weapon": "blackfire", "special": "blackfire"}

func fix_loadout(l) -> Dictionary:
    if not (l is Dictionary):
        l = {}
    var cls: String = l.get("cls", "manava")
    if not D.CLASSES.has(cls):
        cls = "manava"
    var weapon: String = l.get("weapon", "")
    if not D.WEAPONS[cls].has(weapon):
        weapon = first_key(D.WEAPONS[cls])
    var special: String = l.get("special", "")
    if D.CLASSES[cls]["style"] == "mage":
        special = weapon
    elif not D.SPECIALS[cls].has(special):
        special = first_key(D.SPECIALS[cls])
    var raw: String = str(l.get("name", "")).to_upper()
    var name = ""
    for i in range(raw.length()):
        var ch = raw[i]
        if (ch >= "A" and ch <= "Z") or (ch >= "0" and ch <= "9") or ch == " ":
            name += ch
    name = name.left(10).strip_edges()
    if name == "":
        name = D.NAMES[cls][0]
    return {"name": name, "cls": cls, "weapon": weapon, "special": special}

func random_loadout() -> Dictionary:
    var cls: String = D.CLASS_ORDER[randi() % D.CLASS_ORDER.size()]
    var ws: Array = D.WEAPONS[cls].keys()
    var ss: Array = D.SPECIALS[cls].keys()
    var names: Array = D.NAMES[cls]
    return fix_loadout({"name": names[randi() % names.size()], "cls": cls, "weapon": ws[randi() % ws.size()], "special": ss[randi() % ss.size()]})

func sheet_key(lo: Dictionary, who: int) -> String:
    return "%s_%s_%d" % [lo["cls"], lo["weapon"], who]

func sheet(key: String) -> Texture2D:
    if not sheets.has(key):
        sheets[key] = load("res://assets/fighters/%s.png" % key)
    return sheets[key]

# ---------------------------------------------------------------- boot
func _ready() -> void:
    randomize()
    font = PFont.new()
    snd = SoundNode.new()
    add_child(snd)
    net = NetNode.new()
    add_child(net)
    load_cfg()
    for k in D.ELEMENTS:
        var e: Dictionary = D.ELEMENTS[k].duplicate(true)
        e["key"] = k
        ELS[k] = e
    fighter_shader = Shader.new()
    fighter_shader.code = FIGHTER_SHADER
    glow_mat = CanvasItemMaterial.new()
    glow_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
    var grad = Gradient.new()
    grad.set_color(0, Color(1, 1, 1, 1))
    grad.set_color(1, Color(1, 1, 1, 0))
    grad.add_point(0.45, Color(1, 1, 1, 0.35))
    var gt = GradientTexture2D.new()
    gt.gradient = grad
    gt.fill = GradientTexture2D.FILL_RADIAL
    gt.fill_from = Vector2(0.5, 0.5)
    gt.fill_to = Vector2(1.0, 0.5)
    gt.width = 64
    gt.height = 64
    light_tex = gt
    _build_scene()
    title_def = [fix_loadout({"name": "ARJUNA", "cls": "manava", "weapon": "vijaya", "special": "pashupatastra"}), fix_loadout({"name": "MAYA", "cls": "asura", "weapon": "darklightning", "special": "darklightning"})]
    set_arena("lanka")

func _layer(z: int, add := false) -> Node2D:
    var n = Node2D.new()
    n.z_index = z
    if add:
        n.material = glow_mat
    add_child(n)
    return n

func _build_scene() -> void:
    env_node = WorldEnvironment.new()
    var env = Environment.new()
    env.background_mode = Environment.BG_CANVAS
    env.glow_enabled = true
    env.glow_intensity = 0.75
    env.glow_strength = 1.0
    env.glow_bloom = 0.0
    env.glow_hdr_threshold = 0.92
    env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
    env.set_glow_level(0, 1.0)
    env.set_glow_level(1, 1.0)
    env.set_glow_level(2, 0.6)
    env_node.environment = env
    add_child(env_node)
    cmod = CanvasModulate.new()
    add_child(cmod)
    bg = Sprite2D.new()
    bg.centered = false
    bg.z_index = -100
    add_child(bg)
    sky_node = _layer(-90)
    sky_node.draw.connect(_draw_sky)
    amb_root = _layer(-80)
    atmo_node = _layer(-70)
    atmo_node.draw.connect(_draw_atmo)
    atmo_add = _layer(-69, true)
    atmo_add.draw.connect(_draw_atmo_add)
    floor_node = _layer(-60)
    floor_node.draw.connect(_draw_floor)
    fx_back = _layer(-10)
    dim_node = _layer(-3)
    dim_node.draw.connect(_draw_dim)
    world = _layer(0)
    world.y_sort_enabled = true
    fx_front = _layer(5)
    over_add = _layer(6, true)
    over_add.draw.connect(_draw_over)
    lights_root = _layer(0)
    cam = Camera2D.new()
    cam.position = Vector2(W / 2.0, H / 2.0)
    add_child(cam)
    cam.make_current()
    hud_layer = CanvasLayer.new()
    hud_layer.layer = 1
    add_child(hud_layer)
    hud = Node2D.new()
    hud_layer.add_child(hud)
    hud.draw.connect(_draw_hud)
    hud_fx = Node2D.new()
    hud_layer.add_child(hud_fx)
    deva_font = SystemFont.new()
    deva_font.font_names = PackedStringArray(["Nirmala UI", "Mangal", "Noto Sans Devanagari", "Kohinoor Devanagari", "Lohit Devanagari"])
    deva_font.antialiasing = TextServer.FONT_ANTIALIASING_NONE
    deva_font.hinting = TextServer.HINTING_NONE

# ---------------------------------------------------------------- effects
func fxt(n: String) -> Texture2D:
    if not fx_tex.has(n):
        fx_tex[n] = load("res://assets/fx/%s.png" % n)
    return fx_tex[n]

func is_net_host() -> bool:
    return G != null and G["mode"] == "online" and G["net_host"]

func guest_mute() -> bool:
    return G != null and G["mode"] == "online" and not G["net_host"] and not replaying

func el_small(el):
    if not el:
        return null
    return {"name": el.get("name", ""), "dark": el.get("dark", false), "glow": el.get("glow", "#ffffff"), "pal": el.get("pal", []), "key": el.get("key", "")}

func fx(n: String, x: float, y: float, o := {}):
    if guest_mute():
        return null
    if not D.FX.has(n):
        push_warning("missing effect " + n)
        return null
    var s = FxSprite.new()
    s.setup(n, fxt(n), o.get("flip", false))
    s.position = Vector2(roundf(x), roundf(y))
    s.follow = o.get("follow", null)
    s.dx = o.get("dx", 0.0)
    s.dy = o.get("dy", 0.0)
    s.no_flip = o.get("no_flip", false)
    if o.has("until"):
        s.until = o["until"]
    var hud_fx_on: bool = o.get("hud", false)
    s.set_meta("hud", hud_fx_on)
    var k: float = o.get("bright", 1.3)
    s.modulate = Color(k, k, k, 1.0)
    if hud_fx_on:
        hud_fx.add_child(s)
    elif o.get("back", false):
        fx_back.add_child(s)
    else:
        fx_front.add_child(s)
    if o.has("light"):
        var lc: Color = o["light"]
        var l = PointLight2D.new()
        l.texture = light_tex
        l.color = lc
        l.texture_scale = float(o.get("lr", 64.0)) / 32.0
        l.energy = float(o.get("le", 1.2))
        l.position = Vector2(0, -float(o.get("lh", 10.0)))
        s.add_child(l)
        s.light = l
        s.light_e = l.energy
        s.light_life = float(o.get("ll", 0.0))
    FXL.append(s)
    if is_net_host():
        fx_seq += 1
        var tracked: bool = o.has("follow") or o.has("until")
        s.set_meta("nid", fx_seq)
        if tracked:
            s.set_meta("tracked", true)
        var oo = {}
        for ok_key in o:
            if ok_key != "follow" and ok_key != "until":
                oo[ok_key] = o[ok_key]
        oo["tracked"] = tracked
        OUTBOX.append(["fx", fx_seq, n, x, y, oo])
    return s

func step_fx(dt: float, hud_only := false) -> void:
    var keep: Array = []
    for s in FXL:
        if not is_instance_valid(s):
            continue
        if hud_only and not s.get_meta("hud"):
            keep.append(s)
            continue
        if s.follow != null:
            var f = s.follow
            s.position = Vector2(roundf(f.x + s.dx * (f.face if f.face != 0 else 1.0)), roundf(scr_y(f) + s.dy))
            if not s.no_flip and s.flip_h != (f.face < 0):
                s.flip_h = f.face < 0
        if s.step(dt):
            keep.append(s)
        else:
            s.queue_free()
    FXL = keep

func clear_fx(keep_hud := false) -> void:
    var keep: Array = []
    for s in FXL:
        if is_instance_valid(s):
            if keep_hud and s.get_meta("hud"):
                keep.append(s)
            else:
                s.queue_free()
    FXL = keep

func flash_light(x: float, y: float, c: Color, r := 40.0, e := 1.4, life := 0.2) -> void:
    if guest_mute():
        return
    if is_net_host():
        OUTBOX.append(["l", x, y, c, r, e, life])
    var l = PointLight2D.new()
    l.texture = light_tex
    l.color = c
    l.texture_scale = r / 32.0
    l.energy = e
    l.position = Vector2(x, y)
    lights_root.add_child(l)
    temp_lights.append({"l": l, "t": 0.0, "life": life, "e": e})

func step_lights(dt: float) -> void:
    var keep: Array = []
    for d in temp_lights:
        d["t"] += dt
        var l: PointLight2D = d["l"]
        if d["t"] >= d["life"]:
            l.queue_free()
        else:
            l.energy = d["e"] * (1.0 - d["t"] / d["life"])
            keep.append(d)
    temp_lights = keep
    for lp in lamps:
        var l: PointLight2D = lp["l"]
        l.energy = lp["e"] * (0.85 + 0.15 * sin(scene_t * 9.0 + lp["ph"]) * sin(scene_t * 5.3 + lp["ph"] * 2.0))

func set_arena(key: String) -> void:
    arena_key = key
    bg.texture = load("res://assets/bg/%s.png" % key)
    cmod.color = ARENA_LIGHT.get(key, Color.WHITE)
    for a in AMB:
        a.queue_free()
    AMB = []
    for a in D.ARENAS[key]["amb"]:
        var n: String = a["fx"]
        var s = FxSprite.new()
        s.setup(n, fxt(n), false)
        s.position = Vector2(a["x"], a["y"])
        s.t = randf_range(1.0, 4.0)
        amb_root.add_child(s)
        AMB.append(s)
    for lp in lamps:
        lp["l"].queue_free()
    lamps = []
    for d in ARENA_LAMPS.get(key, []):
        var l = PointLight2D.new()
        l.texture = light_tex
        l.color = Color(d[2])
        l.texture_scale = 2.6
        l.energy = 0.9
        l.position = Vector2(d[0], d[1])
        lights_root.add_child(l)
        lamps.append({"l": l, "e": 0.9, "ph": randf() * 6.0})

func step_amb(dt: float) -> void:
    for a in AMB:
        a.step(dt)

# ---------------------------------------------------------------- small helpers
func scr_y(f) -> float:
    return FLOOR + f.z * SY - f.h

func floor_y(f) -> float:
    return FLOOR + f.z * SY

func sfx(n: String) -> void:
    if guest_mute():
        return
    if is_net_host():
        OUTBOX.append(["s", n])
    snd.play(n)

func lerpf2(a: float, b: float, k: float) -> float:
    return a + (b - a) * k

func sgn(v: float) -> float:
    return 1.0 if v > 0 else (-1.0 if v < 0 else 0.0)

func sgn_or(v: float, d: float) -> float:
    var s = sgn(v)
    return s if s != 0.0 else d

func at(dt: float, fn: Callable) -> void:
    G["timers"].append({"at": G["t"] + dt, "fn": fn})

func mark(x: float, z: float, until: float, c: String, r := 18.0) -> void:
    if guest_mute():
        return
    if is_net_host():
        OUTBOX.append(["m", x, z, until, c, r])
    G["marks"].append({"x": x, "z": z, "t": 0.0, "until": until, "c": Color(c), "r": r})

func ghost(x: float, z: float) -> Ghost:
    var g = Ghost.new()
    g.x = x
    g.z = z
    return g

func el_with(base: String, pal: Array, glow_c := "") -> Dictionary:
    var e: Dictionary = ELS[base].duplicate()
    e["pal"] = pal
    if glow_c != "":
        e["glow"] = glow_c
    return e

func elc(el) -> Color:
    return Color(el["glow"]) if el else Color("#ffffff")

func fx_variant(prefix: String, el: Dictionary, fallback: String) -> String:
    var n: String = prefix + str(el.get("key", ""))
    return n if D.FX.has(n) else fallback

func num(x: float, y: float, s: String, c: Color) -> void:
    if guest_mute():
        return
    if is_net_host():
        OUTBOX.append(["n", x, y, s, c])
    nums.append({"x": x, "y": y, "s": s, "c": c, "t": 0.0})

# ---------------------------------------------------------------- the match
func T() -> Dictionary:
    return D.T

func make_fighter(id: int, lo: Dictionary) -> Fighter:
    var f = Fighter.new()
    lo = fix_loadout(lo)
    f.id = id
    f.lo = lo
    f.key = sheet_key(lo, id)
    var C: Dictionary = D.CLASSES[lo["cls"]]
    var Wp: Dictionary = D.WEAPONS[lo["cls"]][lo["weapon"]]
    var look: Dictionary = D.LOOKS[f.key]
    f.name = lo["name"]
    f.cls = lo["cls"]
    f.cls_name = C["name"]
    f.wname = Wp["name"]
    f.weapon_key = lo["weapon"]
    f.el = ELS[Wp["el"]]
    f.sup_key = lo["special"]
    f.sup = D.SPECIALS[lo["cls"]][lo["special"]]
    f.hud = Color(look["hud"])
    f.ring = look["ring"]
    f.halo = look["halo"]
    f.archer = C["style"] == "archer"
    f.mage = C["style"] == "mage"
    f.vanara = f.cls == "vanara"
    f.double_jump = C.get("doubleJump", false)
    f.atk_set = "sword" if f.mage else ("gada" if f.vanara else "null")
    f.max_hp = float(T()["hp"][f.cls])
    f.hp = f.max_hp
    f.hp_show = f.max_hp
    f.node = Node2D.new()
    world.add_child(f.node)
    for i in range(2):
        var g = Sprite2D.new()
        g.texture = sheet(f.key)
        g.region_enabled = true
        g.centered = false
        g.offset = Vector2(-44, -70)
        var gm = ShaderMaterial.new()
        gm.shader = fighter_shader
        gm.set_shader_parameter("ghost", Color(f.el["glow"]) * Color(1, 1, 1, 0.45))
        g.material = gm
        g.visible = false
        g.top_level = true
        f.node.add_child(g)
        f.ghosts.append(g)
    f.spr = Sprite2D.new()
    f.spr.texture = sheet(f.key)
    f.spr.region_enabled = true
    f.spr.centered = false
    f.spr.offset = Vector2(-44, -70)
    var m = ShaderMaterial.new()
    m.shader = fighter_shader
    f.spr.material = m
    f.node.add_child(f.spr)
    f.aura = PointLight2D.new()
    f.aura.texture = light_tex
    f.aura.color = Color(f.el["glow"])
    f.aura.texture_scale = 1.4
    f.aura.energy = 0.0
    f.node.add_child(f.aura)
    return f

func free_match() -> void:
    if G == null:
        return
    snd.music.stream_paused = false
    for p in snd.pool:
        p.stream_paused = false
    for f in G["f"]:
        f.node.queue_free()
    for s in G["shots"]:
        s.node.queue_free()
    for id in NSHOT:
        if is_instance_valid(NSHOT[id].node):
            NSHOT[id].node.queue_free()
    NSHOT.clear(); NFX.clear(); SNAPQ.clear(); REMOTE_Q.clear(); OUTBOX.clear()
    G = null
    nums = []
    clear_fx()

func new_match(los: Array, arena: String, md: String) -> void:
    free_match()
    set_arena(arena)
    G = {"mode": md, "los": [los[0].duplicate(), los[1].duplicate()], "arena": arena, "f": [make_fighter(0, los[0]), make_fighter(1, los[1])], "shots": [], "hz": [], "marks": [], "timers": [], "decals": [], "flashes": [],
        "round": 1, "wins": [0, 0], "timer": ROUND_TIME, "phase": "intro", "phase_t": 0.0, "t": 0.0, "hitstop": 0.0, "super_cast": null, "card": null, "shake": 0.0, "kick": null, "zoom": null, "sky": null,
        "banner": null, "paused": false, "menu": 0, "winner": -1, "iris": -1.0, "counted": false, "flash": 0.0, "show_results": false,
        "net_host": md != "online" or ON["side"] == 0, "net_menu": false}
    NFX.clear(); NSHOT.clear(); REMOTE_Q.clear(); SNAPQ.clear(); OUTBOX.clear()
    round_start()
    scene_name = "fight"
    snd.set_music(true)

func place_fighters() -> void:
    var a: Fighter = G["f"][0]
    var b: Fighter = G["f"][1]
    for f in G["f"]:
        f.h = 0.0; f.vx = 0.0; f.vz = 0.0; f.vh = 0.0
        f.max_hp = float(T()["hp"][f.cls]); f.hp = f.max_hp; f.hp_show = f.max_hp
        f.slow = 0.0; f.bash_cd = 0.0; f.bash_t = 0.0; f.inv = 0.0; f.cool = 0.0; f.hurt_t = 0.0; f.aiming = false; f.atk = null; f.rolling = false; f.on_g = true; f.slamming = false
        f.land_t = 0.0; f.giant = 0.0; f.shield = 0.0; f.fly = 0.0; f.diving = false; f.burn = 0.0; f.poison = 0.0; f.scale = 1.0; f.cast_t = 0.0; f.loosed_t = 0.0; f.flash = 0.0; f.ai = null; f.ko = false; f.jumps = 0
        f.burn_fx = null; f.poison_fx = null; f.combo = 0; f.trail = []; f.trail_pos = []
    a.x = 104.0; a.z = 112.0; a.face = 1.0
    b.x = 216.0; b.z = 112.0; b.face = -1.0

func round_start() -> void:
    place_fighters()
    for s in G["shots"]:
        s.node.queue_free()
    G["shots"] = []; G["hz"] = []; G["marks"] = []; G["decals"] = []; G["flashes"] = []; G["timers"] = []
    G["kick"] = null; G["zoom"] = null; G["sky"] = null; G["super_cast"] = null; G["card"] = null
    G["timer"] = ROUND_TIME; G["phase"] = "intro"; G["phase_t"] = 0.0; G["counted"] = false
    clear_fx(true)
    var sd: bool = G["round"] > 3
    var txt = "SUDDEN DEATH" if sd else ("FINAL ROUND" if G["wins"][0] == 1 and G["wins"][1] == 1 else "ROUND %d" % G["round"])
    G["banner"] = {"text": txt, "sub": "NEXT WIN TAKES THE DUEL" if sd else "BEST OF THREE", "t": 0.0, "dur": 1.1}
    sfx("bell")

# ---------------------------------------------------------------- hits
func hit_fx(el: Dictionary, x: float, y: float, h: float, dir: float, big: bool) -> void:
    var flip = dir < 0
    var hit: String = el.get("hit", "")
    if hit == "zap":
        fx(fx_variant("zap_", el, "zap_lightning"), x, y - h, {"flip": flip})
    elif hit == "rock":
        fx("blunt_stone", x, y, {"flip": flip})
    elif hit == "splash":
        fx(fx_variant("splash_", el, "splash_water"), x, y, {"flip": flip})
        fx(fx_variant("spark_", el, "spark_water"), x, y - h, {"flip": flip})
    else:
        fx(fx_variant("spark_", el, "spark_fire"), x, y - h, {"flip": flip})
    if big:
        fx(fx_variant("crit_", el, "crit_fire"), x, y - h, {"flip": flip})
    flash_light(x, y - h, elc(el), 34.0 if big else 22.0, 1.6 if big else 1.1, 0.22)

func ko_fx(t: Fighter, hy: float) -> void:
    t.ko = true
    fx("koframe", t.x, scr_y(t) - hy, {"hud": true})
    sfx("ko"); G["shake"] = 5.0; G["hitstop"] = 0.18

func damage(t: Fighter, dmg: float, from, knock: float, o := {}) -> bool:
    if G["phase"] != "fight" or t.inv > 0 or t.hp <= 0:
        return false
    var att: Fighter = G["f"][1 - t.id]
    var hy = 22.0 * t.scale
    var dir = sgn_or(t.x - from.x, -t.face)
    if t.shield > 0:
        if t.block_t < G["t"]:
            t.block_t = G["t"] + 0.25
            fx("shieldblock", t.x, scr_y(t), {"flip": dir > 0})
            sfx("shield")
        return false
    var S: Dictionary = T()["sup"]
    if att.giant > 0:
        dmg *= float(S["mahimaDmg"])
    if t.giant > 0:
        dmg *= float(S["mahimaTaken"])
    if o.get("proj", false) and T()["hide"].has(t.cls):
        dmg *= float(T()["hide"][t.cls])
    dmg = maxf(1.0, roundf(dmg))
    t.hp = maxf(0.0, t.hp - dmg); t.flash = 0.12; t.inv = float(o.get("inv", 0.35))
    att.meter = minf(100.0, att.meter + dmg * float(T()["meterGive"])); t.meter = minf(100.0, t.meter + dmg * float(T()["meterTake"]))
    var chained: bool = (t.hurt_t > 0 or not t.on_g or G["t"] - t.last_hit_t < 0.5) and att.combo_t > G["t"]
    t.last_hit_t = G["t"]
    att.combo = (maxi(att.combo, 1) + 1) if chained else 1
    att.combo_t = G["t"] + 1.2
    att.best_combo = maxi(att.best_combo, att.combo)
    if att.combo >= 2:
        att.combo_pop = 0.15
    var big = dmg >= 15
    var el = o.get("el", null)
    impact_flash(t.x - dir * 4, scr_y(t) - hy, 3.0 + minf(6.0, dmg * 0.35), el)
    if el:
        hit_fx(el, t.x - dir * 3, scr_y(t), hy, dir, big)
    else:
        fx("crit_fire" if big else "blunt", t.x - dir * 3, scr_y(t) - (hy if big else 0.0), {"flip": dir < 0})
    num(t.x, scr_y(t) - 34 * t.scale, "-%d" % int(dmg), GOLD if big else CREAM)
    var s: String = o.get("sfx", "")
    if s == "":
        s = el["sfx"] if (el and not big) else ("heavy" if big else "punch")
    sfx(s)
    if o.get("burn", 0.0) > 0:
        t.burn = maxf(t.burn, float(o["burn"])); t.burn_el = el if el else ELS["fire"]
    if o.get("poison", 0.0) > 0:
        t.poison = maxf(t.poison, float(o["poison"]))
    if o.get("slow", 0.0) > 0:
        t.slow = maxf(t.slow, float(o["slow"]))
    G["shake"] = maxf(G["shake"], minf(6.0, 1.0 + dmg * 0.2)); G["hitstop"] = maxf(G["hitstop"], minf(0.2, 0.03 + dmg * 0.0065))
    G["kick"] = {"x": dir * minf(3.0, roundf(dmg * 0.2)), "t": 0.1}
    t.squash = minf(0.22, 0.06 + dmg * 0.01)
    if dmg >= 15:
        snd.duck(0.2)
        if is_net_host():
            OUTBOX.append(["k", 0.2])
    if t.giant <= 0:
        t.vx = dir * knock; t.vz = 0.0; t.hurt_t = float(o.get("stun", 0.5 if knock > 90 else 0.28)); t.aiming = false; t.atk = null; t.slamming = false; t.cast_t = 0.0
        if t.fly > 0:
            t.fly = 0.0; t.diving = false
        if o.get("launch", 0.0) > 0:
            t.vh = float(o["launch"]); t.on_g = false
    if t.hp <= 0:
        if t.on_g:
            t.vh = 160.0; t.on_g = false
        t.vx = dir * maxf(knock, 90.0)
        ko_fx(t, hy)
    return true

func dot(f: Fighter, dt: float) -> void:
    if f.burn <= 0 and f.poison <= 0:
        return
    f.burn -= dt; f.poison -= dt; f.dot_t -= dt
    if f.burn_fx == null and f.burn > 0:
        var be = f.burn_el if f.burn_el else ELS["fire"]
        var _u1 = func(): return f.burn <= 0 or f.hp <= 0
        f.burn_fx = fx(fx_variant("burn_", be, "burn_fire"), f.x, floor_y(f), {"follow": f, "until": _u1, "light": elc(be), "lr": 26.0, "le": 0.8})
    if f.poison_fx == null and f.poison > 0:
        var _u2 = func(): return f.poison <= 0 or f.hp <= 0
        f.poison_fx = fx("poisoned", f.x, floor_y(f), {"follow": f, "until": _u2})
    if f.burn <= 0:
        f.burn_fx = null
    if f.poison <= 0:
        f.poison_fx = null
    if f.dot_t <= 0 and G["phase"] == "fight" and f.hp > 0 and f.shield <= 0:
        f.dot_t = 0.5
        var d = (float(T()["burnTick"]) if f.burn > 0 else 0.0) + (float(T()["poisonTick"]) if f.poison > 0 else 0.0)
        f.hp = maxf(0.0, f.hp - d); f.flash = 0.05
        var o: Fighter = G["f"][1 - f.id]
        o.meter = minf(100.0, o.meter + d * float(T()["dotMeter"]))
        num(f.x + randf_range(-6, 6), scr_y(f) - 30, "-%d" % int(d), Color("#ff8a2a") if f.burn > 0 else Color("#9be3a4"))
        if f.hp <= 0:
            f.vh = 140.0; f.on_g = false; ko_fx(f, 22.0)

# ---------------------------------------------------------------- one fighter, one tick
func fighter_update(f: Fighter, o: Fighter, inp: Dictionary, dt: float) -> void:
    f.inv -= dt; f.cool -= dt; f.dodge_cd -= dt; f.hurt_t -= dt; f.flash -= dt; f.giant -= dt; f.land_t -= dt; f.loosed_t -= dt; f.cast_t -= dt; f.shield -= dt; f.slow -= dt; f.bash_cd -= dt
    f.at += dt
    dot(f, dt)
    var sc = G["super_cast"]
    var live: bool = G["phase"] == "fight" and f.hp > 0 and not (sc != null and sc["f"] != f.id and sc["t"] < 0.9)
    var spd0: float = float(T()["speed"][f.cls]) * 11.0 * (float(T()["saunSpeed"]) if f.weapon_key == "saunanda" else 1.0) * (0.6 if f.slow > 0 else 1.0)
    var mx: float = inp["mx"]
    var mz: float = inp["mz"]
    if f.fly > 0:
        f.fly -= dt
        if live:
            var k = minf(1.0, dt * 6)
            f.vx = lerpf2(f.vx, mx * spd0 * 1.4 + sgn(o.x - f.x) * 20, k); f.vz = lerpf2(f.vz, mz * spd0 * 3, k)
            f.face = sgn_or(o.x - f.x, f.face)
            if inp["atk_p"] or f.fly <= 0:
                f.fly = 0.0; f.diving = true; f.vh = -620.0; f.vx *= 0.4; f.vz *= 0.4; sfx("swing")
        if f.fly > 0:
            f.h = lerpf2(f.h, 66, minf(1.0, dt * 3)); f.vh = 0.0; f.on_g = false
            if T()["sup"]["laghimaInv"]:
                f.inv = maxf(f.inv, 0.05)
    if f.rolling:
        f.roll_t += dt; f.vx = f.rdx * 150; f.vz = f.rdz * 150 * 2.2
        if f.roll_t > 0.4:
            f.rolling = false; f.vx *= 0.3; f.vz *= 0.3
    elif f.fly > 0 or f.diving:
        pass
    elif f.hurt_t <= 0 and live:
        var busy: bool = (f.atk != null and f.atk.get("lock", false)) or f.cast_t > 0 or f.land_t > 0
        var spd = (0.45 if f.aiming else 1.0) * spd0 * (0.15 if busy else 1.0)
        var k = minf(1.0, dt * 12)
        f.vx = lerpf2(f.vx, mx * spd, k); f.vz = lerpf2(f.vz, mz * spd * 2.2, k)
        if not busy:
            f.face = sgn_or(o.x - f.x, f.face)
        if inp["jump_p"] and not busy:
            if f.on_g:
                f.vh = 215.0; f.on_g = false; f.jumps = 1; sfx("jump")
            elif f.double_jump and f.jumps < 2 and not f.slamming:
                f.vh = 200.0; f.jumps = 2; sfx("jump"); fx("land", f.x, scr_y(f))
        if inp["roll_p"] and f.on_g and f.dodge_cd <= 0 and f.cast_t <= 0:
            var ddx = mx
            var ddz = mz
            if Vector2(ddx, ddz).length() < 0.2:
                ddx = -f.face if f.mage else f.face
                ddz = 0.0
            var l = Vector2(ddx, ddz).length()
            f.rdx = ddx / l; f.rdz = ddz / l
            if f.mage:
                blink(f)
                return
            f.rolling = true; f.roll_t = 0.0; f.aiming = false; f.atk = null
            f.inv = maxf(f.inv, 0.4); f.dodge_cd = 0.75
            var _u3 = func(): return not f.rolling
            fx("haste", f.x, floor_y(f), {"flip": f.rdx < 0, "follow": f, "until": _u3})
            sfx("roll")
        if inp["sup_p"] and f.meter >= 100 and G["super_cast"] == null:
            start_super(f, o)
        if f.cast_t <= 0:
            if f.archer:
                archer(f, o, inp, dt)
            elif f.mage:
                mage(f, o, inp, dt)
            else:
                brawler(f, o, inp, dt)
    else:
        var dd = exp(-6 * dt)
        f.vx *= dd; f.vz *= dd
        if not live:
            f.aiming = false
    if not (f.fly > 0):
        f.vh -= GRAV * dt; f.h += f.vh * dt
    if f.h <= 0:
        var was = f.on_g
        f.h = 0.0; f.vh = 0.0; f.on_g = true; f.jumps = 0
        if not was:
            if f.diving:
                skyfall(f, o)
            elif f.slamming:
                slam_land(f, o)
            else:
                sfx("land")
            if f.ko:
                f.vx *= 0.3; G["shake"] = maxf(G["shake"], 2.0); fx("land", f.x, floor_y(f))
    else:
        f.on_g = false
    if f.ko and f.on_g:
        f.vx *= exp(-5 * dt)
    f.x = clampf(f.x + f.vx * dt, XMIN, XMAX); f.z = clampf(f.z + f.vz * dt, 0, ZMAX)
    var dx = f.x - o.x
    var dz = f.z - o.z
    var m = 9.0 * maxf(f.scale, o.scale)
    if absf(dx) < m and absf(dz) < 26 and absf(f.h - o.h) < 30 and not f.rolling and not o.rolling and f.hp > 0 and o.hp > 0:
        f.x = clampf(f.x + sgn_or(dx, 1.0 if f.id else -1.0) * (m - absf(dx)) * 0.5, XMIN, XMAX)
    f.scale = lerpf2(f.scale, 2.0 if f.giant > 0 else 1.0, minf(1.0, dt * 5))
    if f.giant > 0 and f.on_g and Vector2(f.vx, f.vz).length() > 20 and floori(f.at * 3) != floori((f.at - dt) * 3):
        G["shake"] = maxf(G["shake"], 1.5); sfx("land")

func blink(f: Fighter) -> void:
    var el = f.el
    fx(fx_variant("blinkout_", el, "blinkout_fire"), f.x, floor_y(f), {"light": elc(el), "ll": 0.4})
    f.x = clampf(f.x + f.rdx * float(T()["blink"]["dist"]), XMIN, XMAX); f.z = clampf(f.z + f.rdz * float(T()["blink"]["dist"]) * 2.2, 0, ZMAX)
    f.vx = 0.0; f.vz = 0.0; f.aiming = false; f.atk = null
    f.inv = maxf(f.inv, float(T()["blink"]["inv"])); f.dodge_cd = float(T()["blink"]["cd"]); f.flash = 0.08
    fx(fx_variant("blinkin_", el, "blinkin_fire"), f.x, floor_y(f), {"light": elc(el), "ll": 0.4})
    sfx("summon")

# Manava: elemental arrows
func archer(f: Fighter, o: Fighter, inp: Dictionary, dt: float) -> void:
    var A: Dictionary = T()["arrow"]
    if f.bash_t > 0:
        f.bash_t -= dt
        return
    if inp["atk_p"] and not f.aiming and f.bash_cd <= 0 and f.on_g and absf(o.x - f.x) < float(T()["bash"]["range"]) and absf(o.z - f.z) < 34 and absf(o.h - f.h) < 26:
        bow_bash(f, o)
        return
    if inp["atk_p"]:
        f.buf = 0.3
    f.buf -= dt
    if (f.buf > 0 or inp["atk_held"]) and f.cool <= 0 and not f.aiming and not f.rolling:
        f.aiming = true; f.charge = 0.0; f.buf = 0.0; f.charged_ping = false
    if not f.aiming:
        return
    f.charge += dt; f.face = sgn_or(o.x - f.x, f.face)
    if f.charge >= float(A["charge"]) and not f.charged_ping:
        f.charged_ping = true; sfx("charged")
    if not inp["atk_held"] and f.charge >= float(A["draw"]):
        var big = f.charge >= float(A["charge"])
        fire_arrow(f, o, big)
        sfx("bigarrow" if big else "arrow")
        f.aiming = false; f.cool = float(A["cool"]); f.charge = 0.0; f.loosed_t = 0.22

func bow_bash(f: Fighter, o: Fighter) -> void:
    f.bash_cd = float(T()["bash"]["cd"]); f.bash_t = 0.32; f.loosed_t = 0.32; f.face = sgn_or(o.x - f.x, f.face)
    sfx("swing")
    damage(o, float(T()["bash"]["dmg"]), f, float(T()["bash"]["knock"]), {"el": f.el, "stun": 0.35})
    f.vh = 170.0; f.on_g = false; f.vx = -f.face * 130; f.jumps = 2

func aim_at(f: Fighter, o: Fighter, x: float, h: float, sp: float) -> Vector2:
    var tt = maxf(0.08, absf(o.x - x) / sp)
    return Vector2(clampf((o.z - f.z) / tt, -500, 500), clampf((o.h + 22 * o.scale - h) / tt, -200, 200))

func fire_arrow(f: Fighter, o: Fighter, big: bool) -> void:
    var A: Dictionary = T()["arrow"]
    var sp: float = float(A["bigSp"] if big else A["sp"])
    var x = f.x + f.face * 14 * f.scale
    var h = f.h + 27 * f.scale
    var v = aim_at(f, o, x, h, sp)
    var s = Shot.new()
    s.k = "big" if big else "arrow"; s.el = f.el; s.big = big; s.owner = f.id; s.x = x; s.h = h; s.z = f.z; s.vx = f.face * sp; s.vz = v.x; s.vh = v.y
    s.dmg = float(A["big"] if big else A["dmg"]); s.pierce = big; s.turn = float(A["bigTurn"] if big else A["turn"]); s.knock = 80.0 if big else 34.0; s.life = 2.0
    shoot(s)

func shot_bonus(s: Shot, t: Fighter) -> void:
    if not s.big or t.hp <= 0:
        return
    var el = s.el
    var n: String = el["name"]
    var base = n.replace("DARK ", "").replace("BLACK ", "")
    var B: Dictionary = T()["bonus"]
    if base == "LIGHTNING":
        t.hurt_t = maxf(t.hurt_t, float(B["stun"]))
        var _u4 = func(): return t.hurt_t <= 0
        fx(fx_variant("stun_", el, "stun_lightning"), t.x, floor_y(t), {"follow": t, "until": _u4})
    if base == "EARTH":
        fx("earthspike", t.x, floor_y(t))
        t.hp = maxf(1.0, t.hp - float(B["spike"]))
        if t.giant <= 0:
            t.vh = 200.0; t.on_g = false
        sfx("rock"); decal(t.x, t.z, "crack", el)
    if base == "FIRE":
        t.burn = maxf(t.burn, float(B["burn"])); t.burn_el = el
    if base == "WATER":
        t.slow = maxf(t.slow, float(B["slow"]))
        if t.giant <= 0:
            t.vx = sgn(s.vx) * 150
        fx(fx_variant("splash_", el, "splash_water"), t.x, floor_y(t)); decal(t.x, t.z, "puddle", el)
    if base == "WIND":
        t.hp = maxf(1.0, t.hp - float(B["gust"]))
        if t.giant <= 0:
            t.vx = sgn(s.vx) * 200; t.vh = 120.0; t.on_g = false
        sfx("wind")

# Vanara: gada combos, slams, gada traits (mages share the combo code for the summoned sword)
func melee_step(f: Fighter, o: Fighter, inp: Dictionary, dt: float) -> void:
    var a: Dictionary = f.atk
    a["t"] += dt
    var on0: float = a["on"][0]
    var on1: float = a["on"][1]
    if inp["atk_p"] and a["t"] > 0.08 and a["i"] < 2:
        a["queued"] = true
    if a["t"] >= on0 and not a.get("swung", false):
        a["swung"] = true; sfx("punch" if a["sfx"] == "punch" else "swing")
    if a["t"] >= on0 and a["t"] <= on1 and not a.get("hit", false):
        var dx = o.x - f.x
        var dz = o.z - f.z
        var bg_ = maxf(f.scale, o.scale)
        if dx * f.face > -4 and absf(dx) < float(a["reach"]) * f.scale + 6 * o.scale and absf(dz) < 34 * bg_ and absf(o.h - f.h) < 30 * bg_:
            a["hit"] = true
            var heavy: bool = a["i"] == 2
            var mul: float = float(T()["mageSword"]) if f.mage else float(T()["gadaMul"].get(f.weapon_key, 1.0))
            damage(o, float(a["dmg"]) * mul, f, float(a["knock"]) * mul, {"inv": float(T()["meleeInv"]), "launch": float(a.get("launch", 0.0)), "el": f.el, "burn": 3.0 if (f.weapon_key == "sarvaghatini" and heavy) else 0.0})
    if a["i"] == 2 and a["t"] >= on0 and not a.get("qd", false):
        a["qd"] = true; heavy_trait(f)
    if a["t"] >= float(a["dur"]):
        f.atk = null
        if a.get("queued", false):
            combo(f, o, int(a["i"]) + 1)

func heavy_trait(f: Fighter) -> void:
    var x = f.x + f.face * 22 * f.scale
    var y = floor_y(f)
    var wk = f.weapon_key
    var dt_ = null
    if wk == "sarvaghatini":
        dt_ = "scorch"
    elif wk == "kaumodaki":
        dt_ = "swirl"
    elif not f.mage:
        dt_ = "crack"
    if dt_ != null:
        decal(x, f.z, dt_, f.el, 12)
    if wk == "saunanda":
        fx("land_stone", x, y); G["shake"] = maxf(G["shake"], 3.0); sfx("rock")
    elif wk == "kaumodaki":
        fx("land", x, y)
        var s = Shot.new()
        s.k = "wave"; s.el = ELS["wind"]; s.owner = f.id; s.x = f.x + f.face * 20; s.h = 6.0; s.z = f.z; s.vx = f.face * 230; s.dmg = float(T()["wave"]); s.knock = 60.0; s.life = 1.4
        shoot(s)
        sfx("wind")
    elif wk == "sarvaghatini":
        fx("crit_fire", x, y - 8, {"light": Color("#ff8a2a"), "ll": 0.4}); fx("land_ember", x, y); sfx("fire"); G["shake"] = maxf(G["shake"], 2.5)
    elif f.mage:
        fx("manaburst", x, y, {"light": elc(f.el), "ll": 0.4})

func brawler(f: Fighter, o: Fighter, inp: Dictionary, dt: float) -> void:
    if f.atk != null:
        melee_step(f, o, inp, dt)
        return
    if f.slamming:
        return
    if inp["atk_p"]:
        if not f.on_g:
            f.slamming = true; f.vh = -330.0; f.vx *= 0.3; f.vz *= 0.3
        else:
            combo(f, o, 0)

func combo(f: Fighter, o: Fighter, i: int) -> void:
    var aset: Array = D.ATTACKS[f.atk_set]
    var a: Dictionary = aset[i].duplicate(true)
    a["i"] = i; a["t"] = 0.0; a["lock"] = true
    f.atk = a
    f.face = sgn_or(o.x - f.x, f.face)
    f.vx = f.face * 30
    if f.mage and i == 0:
        sfx("summon"); fx(fx_variant("spark_", f.el, "spark_fire"), f.x + f.face * 14, floor_y(f) - 24, {"flip": f.face < 0})

func slam_land(f: Fighter, o: Fighter) -> void:
    f.slamming = false; f.land_t = 0.25
    G["shake"] = maxf(G["shake"], 3.0); sfx("heavy")
    var burn = f.weapon_key == "sarvaghatini"
    decal(f.x, f.z, "scorch" if burn else "crack", f.el, 14)
    fx("land_ember" if burn else "land", f.x, floor_y(f))
    if absf(o.x - f.x) < 34 * f.scale and absf(o.z - f.z) < 60 * f.scale and o.h < 14:
        damage(o, float(T()["slam"]), f, 100.0, {"launch": 110.0, "el": f.el})

# Asura and Devata: blasts from afar, a summoned sword up close
func mage(f: Fighter, o: Fighter, inp: Dictionary, dt: float) -> void:
    var B: Dictionary = T()["blast"]
    if f.atk != null:
        melee_step(f, o, inp, dt)
        return
    if inp["atk_p"]:
        f.buf = 0.3
    f.buf -= dt
    var close = absf(o.x - f.x) < 32 * f.scale and absf(o.z - f.z) < 34 and absf(o.h - f.h) < 30
    if not f.aiming and (f.buf > 0 or (inp["atk_held"] and not close)) and f.cool <= 0 and not f.rolling:
        f.buf = 0.0
        if close and f.on_g:
            combo(f, o, 0)
        else:
            f.aiming = true; f.charge = 0.0; f.charged_ping = false
    if not f.aiming:
        return
    f.charge += dt; f.face = sgn_or(o.x - f.x, f.face)
    if f.charge >= float(B["charge"]) and not f.charged_ping:
        f.charged_ping = true; sfx("charged")
    if not inp["atk_held"] and f.charge >= float(B["draw"]):
        var big = f.charge >= float(B["charge"])
        var sp: float = float(B["bigSp"] if big else B["sp"])
        var x = f.x + f.face * 18
        var h = f.h + 26
        var v = aim_at(f, o, x, h, sp)
        var s = Shot.new()
        s.k = "blast"; s.el = f.el; s.big = big; s.owner = f.id; s.x = x; s.h = h; s.z = f.z; s.vx = f.face * sp; s.vz = v.x; s.vh = v.y
        s.dmg = float(B["big"] if big else B["dmg"]); s.pierce = big; s.turn = float(B["bigTurn"] if big else B["turn"]); s.knock = 90.0 if big else 30.0; s.life = 2.2
        shoot(s)
        sfx("blast")
        f.aiming = false; f.cool = float(B["cool"]); f.charge = 0.0; f.loosed_t = 0.22

# ---------------------------------------------------------------- specials
func start_super(f: Fighter, o: Fighter) -> void:
    f.meter = 0.0; f.aiming = false; f.atk = null; f.cast_t = 1.0
    G["super_cast"] = {"t": 0.0, "f": f.id}; G["card"] = {"t": -0.45, "f": f.id}; G["flash"] = 0.35
    G["zoom"] = {"x": f.x, "y": scr_y(f) - 22, "t": 0.0, "life": 0.45}
    if f.mage:
        G["sky"] = {"dark": f.el.get("dark", false), "glow": f.el["glow"], "t": 0.0, "life": 3.2}
    sfx("super"); sfx("inhale")
    if f.mage:
        fx(fx_variant("charge_", f.el, "charge_fire"), f.x, floor_y(f), {"back": true, "light": elc(f.el), "lr": 56.0, "le": 1.4, "lh": 4.0})
    else:
        var _u5 = func(): return f.cast_t <= 0
        fx("spellcharge", f.x, floor_y(f), {"flip": f.face < 0, "follow": f, "until": _u5, "light": Color("#ffe27a"), "lr": 48.0})
    var key = f.sup_key
    if f.cls == "manava":
        if key == "brahmastra": sup_brahmastra(f, o)
        elif key == "narayanastra": sup_narayanastra(f, o)
        elif key == "pashupatastra": sup_pashupatastra(f, o)
        elif key == "nagastra": sup_nagastra(f, o)
        elif key == "garudastra": sup_garudastra(f, o)
    elif f.cls == "vanara":
        if key == "ajaya": sup_ajaya(f)
        elif key == "mahima": sup_mahima(f)
        elif key == "laghima": sup_laghima(f)
    elif f.cls == "devata":
        if key == "fire": sup_agni(f, o)
        elif key == "water": sup_varuna(f, o)
        elif key == "wind": sup_vayu(f, o)
        elif key == "lightning": sup_indra(f, o)
    elif f.cls == "asura":
        if key == "blackfire": sup_nova(f, o)
        elif key == "darkwater": sup_patala(f, o)
        elif key == "darkwind": sup_tempest(f, o)
        elif key == "darklightning": sup_kala(f, o)

func hazard(owner: int, life: float, step: Callable) -> Hazard:
    var h = Hazard.new()
    h.owner = owner; h.life = life; h.step = step
    G["hz"].append(h)
    return h

# an expanding ring that hits once
func ring(f: Fighter, x: float, z: float, r_of: Callable, life: float, dmg: float, knock: float, o := {}) -> void:
    var src = ghost(x, z)
    var step = func(h: Hazard, tgt: Fighter, _dt: float) -> void:
        if h.hit:
            return
        var d = Vector2(tgt.x - x, tgt.z - z).length()
        var r: float = r_of.call(h.t)
        if absf(d - r) < 16 and tgt.h < 16:
            h.hit = true
            damage(tgt, dmg, src, knock, o)
    hazard(f.id, life, step)

# something that drifts and hits repeatedly (tornadoes, whirlpools)
func roamer(f: Fighter, g: Ghost, life: float, opt: Dictionary) -> void:
    var step = func(h: Hazard, tgt: Fighter, dt: float) -> void:
        if opt.has("move"):
            opt["move"].call(g, tgt, dt, h)
        h.dec -= dt
        var el = opt.get("el", null)
        if h.dec <= 0:
            h.dec = 0.45
            decal(g.x, g.z, "void" if (el and el.get("dark", false)) else "swirl", el, 16)
        var dx = tgt.x - g.x
        var dz = tgt.z - g.z
        var d = Vector2(dx, dz * 0.5).length()
        var pull: float = opt.get("pull", 0.0)
        if pull > 0 and d < pull and tgt.giant <= 0 and tgt.shield <= 0 and G["phase"] == "fight":
            var dd = d if d > 0 else 1.0
            tgt.x -= (dx / dd) * 60 * dt; tgt.z -= (dz / dd) * 90 * dt
        h.tick -= dt
        if h.tick <= 0 and absf(dx) < float(opt.get("rx", 16.0)) and absf(dz) < float(opt.get("rz", 40.0)) and h.t > float(opt.get("from", 0.0)) and h.dealt < float(opt.get("cap", 99.0)):
            h.tick = float(opt.get("every", 0.35))
            var hp0 = tgt.hp
            damage(tgt, float(opt["dmg"]), g, float(opt.get("knock", 20.0)), {"launch": float(opt.get("launch", 0.0)), "el": el, "inv": 0.1, "stun": 0.3})
            h.dealt += hp0 - tgt.hp
    hazard(f.id, life, step)

func strike(f: Fighter, x: float, z: float, el: Dictionary, dmg: float, snd_name := "thunder") -> void:
    fx(fx_variant("strike_", el, "strike_lightning"), x, FLOOR + z * SY, {"light": elc(el), "lr": 70.0, "le": 0.6, "lh": 30.0})
    var pal: Array = el["pal"]
    mark(x, z, 0.76, pal[pal.size() - 3])
    var src = ghost(x, z)
    var step = func(h: Hazard, tgt: Fighter, _dt: float) -> void:
        if h.t >= 0.76 and not h.hit:
            h.hit = true
            sfx(snd_name); decal(x, z, "static", f.el, 14); G["shake"] = maxf(G["shake"], 4.0); G["flash"] = 0.2
            flash_light(x, FLOOR + z * SY - 30, elc(el), 90.0, 2.2, 0.3)
            if absf(tgt.x - x) < 20 * tgt.scale and absf(tgt.z - z) < 55:
                damage(tgt, dmg, src, 60.0, {"el": f.el, "stun": 0.5})
    hazard(f.id, 1.0, step)

func decal(x: float, z: float, kind, el, r := 10.0) -> void:
    if G == null or guest_mute():
        return
    if is_net_host():
        OUTBOX.append(["d", x, z, kind, el_small(el), r])
    var n: String = str(el["name"]) if el else ""
    if kind == null:
        kind = "scorch" if "FIRE" in n else ("puddle" if "WATER" in n else ("crack" if "EARTH" in n else ("static" if "LIGHTNING" in n else ("swirl" if "WIND" in n else "crack"))))
    if el and el.get("dark", false) and kind != "crack":
        kind = "void"
    G["decals"].append({"x": x, "z": z, "type": kind, "el": el, "r": r, "t": 0.0, "life": 5.0, "seed": randf() * 1000.0})
    if G["decals"].size() > 24:
        G["decals"].pop_front()

func impact_flash(x: float, y: float, r: float, el) -> void:
    if guest_mute():
        return
    if is_net_host():
        OUTBOX.append(["if", x, y, r, el_small(el)])
    G["flashes"].append({"x": x, "y": y, "r": r, "el": el, "t": 0.0, "life": 0.09})

func predict(o: Fighter, k := 0.45) -> Vector2:
    return Vector2(clampf(o.x + o.vx * k, XMIN, XMAX), clampf(o.z + o.vz * k, 0, ZMAX))

func sup_brahmastra(f: Fighter, o: Fighter) -> void:
    at(0.9, func():
        var p = predict(o, 0.3)
        fx("bigbang", p.x, FLOOR + p.y * SY, {"light": Color("#ffe27a"), "lr": 120.0, "le": 1.6, "lh": 30.0})
        mark(p.x, p.y, 0.75, "#ffe27a", 34)
        sfx("dark")
        var src = ghost(p.x, p.y)
        at(0.75, func():
            sfx("boom"); G["shake"] = 7.0; G["flash"] = 0.5
            decal(p.x, p.y, "void", {"glow": "#ffe27a", "dark": true, "name": ""}, 44)
            flash_light(p.x, FLOOR + p.y * SY - 30, Color("#fff0b0"), 160.0, 3.0, 0.6)
            if absf(o.x - p.x) < 70 and absf(o.z - p.y) < 110:
                damage(o, float(T()["sup"]["brahmastra"]), src, 150.0, {"launch": 190.0, "el": el_with("fire", COSMIC)})
        )
    )

func sup_narayanastra(f: Fighter, o: Fighter) -> void:
    at(0.9, func():
        var dir = f.face
        var w = ghost(f.x + dir * 18, o.z)
        w.face = dir
        sfx("wave")
        var _u6 = func(): return w.dead
        fx("tide", w.x, floor_y(w), {"flip": dir < 0, "follow": w, "until": _u6, "light": Color("#7ad4ff"), "lr": 70.0, "le": 1.0})
        var step = func(h: Hazard, tgt: Fighter, dt: float) -> void:
            w.x += dir * 165 * dt
            w.z = lerpf2(w.z, tgt.z, dt * 2)
            if h.t > 2:
                w.dead = true
            if floori(h.t * 5) != floori((h.t - dt) * 5):
                decal(w.x - dir * 10, w.z, "puddle", ELS["water"], 14)
            if not h.hit and tgt.h < 22 and absf(tgt.x - w.x) < 16:
                h.hit = true
                damage(tgt, float(T()["sup"]["narayanastra"]), ghost(w.x - dir * 20, tgt.z), 160.0, {"launch": 120.0, "el": el_with("water", OCEAN)})
        hazard(f.id, 2.1, step)
    )

func sup_pashupatastra(f: Fighter, o: Fighter) -> void:
    at(0.9, func():
        var p = predict(o, 0.6)
        var pts: Array = []
        for i in range(1, 5):
            pts.append(Vector2(lerpf2(f.x, p.x, i / 4.0), lerpf2(f.z, p.y, i / 4.0)))
        pts.append(Vector2(clampf(p.x + 26, XMIN, XMAX), p.y))
        pts.append(Vector2(clampf(p.x - 26, XMIN, XMAX), p.y))
        sfx("fire")
        for i in range(pts.size()):
            var q: Vector2 = pts[i]
            at(i * 0.16, func(): pillar(f, q.x, q.y))
    )

func pillar(f: Fighter, x: float, z: float) -> void:
    fx("pillar", x, FLOOR + z * SY, {"light": Color("#ff8a2a"), "lr": 60.0, "le": 1.3, "lh": 40.0})
    mark(x, z, 0.55, "#ff8a2a")
    var src = ghost(x, z)
    var step = func(h: Hazard, tgt: Fighter, _dt: float) -> void:
        if not h.hit and h.t >= 0.55 and h.t < 1.2 and absf(tgt.x - x) < 18 and absf(tgt.z - z) < 45:
            h.hit = true
            damage(tgt, float(T()["sup"]["pashupatastra"]), src, 60.0, {"launch": 150.0, "burn": 2.0, "el": ELS["fire"], "inv": 0.1})
    hazard(f.id, 1.3, step)
    at(0.55, func():
        sfx("fire"); G["shake"] = maxf(G["shake"], 2.5); decal(x, z, "scorch", ELS["fire"], 16)
    )

func sup_nagastra(f: Fighter, o: Fighter) -> void:
    at(0.9, func():
        var n: int = T()["sup"]["nagaN"]
        for k in range(n):
            var i = k - (n - 1) / 2.0 - 0.5
            var s = Shot.new()
            s.k = "serpent"; s.el = el_with("wind", POISON_PAL, "#9be3a4"); s.owner = f.id; s.x = f.x + f.face * 14; s.h = f.h + 27; s.z = clampf(f.z + (i + 0.5) * 40, 0, ZMAX)
            s.vx = f.face * 215; s.dmg = float(T()["sup"]["naga"]); s.turn = 1.9; s.knock = 40.0; s.weave = k + 1; s.life = 3.0; s.poison = 3.0
            shoot(s)
        sfx("arrow")
    )

func sup_garudastra(f: Fighter, o: Fighter) -> void:
    fx("wings", f.x, floor_y(f), {"follow": f, "light": Color("#ffe27a"), "lr": 60.0, "lh": 24.0, "ll": 2.4})
    at(0.9, func():
        var g = ghost(f.x + f.face * 24, f.z)
        sfx("tornado")
        var _u7 = func(): return g.dead
        fx("tornado_divine", g.x, floor_y(g), {"follow": g, "no_flip": true, "until": _u7, "light": Color("#ffd84a"), "lr": 50.0, "le": 0.9, "lh": 30.0})
        var mv = func(gg: Ghost, tgt: Fighter, dt: float, h: Hazard) -> void:
            gg.x += sgn(tgt.x - gg.x) * 85 * dt
            gg.z += clampf(tgt.z - gg.z, -1, 1) * 110 * dt
            if h.t > 3.3:
                gg.dead = true
        roamer(f, g, 3.4, {"dmg": 4.0, "cap": float(T()["sup"]["garudaCap"]), "every": 0.32, "launch": 140.0, "knock": 10.0, "rx": 18.0, "rz": 46.0, "el": el_with("wind", DIVINE_WIND), "move": mv})
    )

func sup_ajaya(f: Fighter) -> void:
    at(0.5, func():
        f.shield = float(T()["sup"]["ajaya"]); sfx("shield")
        var _u8 = func(): return f.shield <= 0 or f.hp <= 0
        fx("mandala", f.x, floor_y(f), {"follow": f, "until": _u8, "light": Color("#ffe9a0"), "lr": 48.0, "le": 1.0, "lh": 18.0})
    )

func sup_mahima(f: Fighter) -> void:
    at(0.9, func():
        f.giant = float(T()["sup"]["mahima"]); sfx("grow"); G["shake"] = 4.0; decal(f.x, f.z, "crack", f.el, 30)
        fx("slam", f.x, floor_y(f), {"back": true})
        var _r9 = func(t: float) -> float: return 104.0 * (1.0 - pow(1.0 - minf(1.0, t / 0.6), 2.0))
        ring(f, f.x, f.z, _r9, 0.7, 12.0, 90.0, {"el": f.el})
    )

func sup_laghima(f: Fighter) -> void:
    at(0.6, func():
        f.fly = 3.0; f.vh = 0.0; f.on_g = false; f.h = maxf(f.h, 2.0); sfx("wind")
        fx("feathers", f.x, scr_y(f) - 20)
        var _u10 = func(): return f.fly <= 0
        fx("haste_wind", f.x, floor_y(f), {"follow": f, "until": _u10})
    )

func skyfall(f: Fighter, o: Fighter) -> void:
    f.diving = false; f.land_t = 0.45
    decal(f.x, f.z, "crack", f.el, 34)
    fx("slam_big", f.x, floor_y(f), {"back": true})
    fx("land", f.x, floor_y(f))
    flash_light(f.x, floor_y(f) - 10, Color("#ffe6a0"), 90.0, 1.8, 0.4)
    sfx("quake"); sfx("heavy"); G["shake"] = 6.0; G["flash"] = 0.2
    var _r11 = func(t: float) -> float: return 130.0 * (1.0 - pow(1.0 - minf(1.0, t / 0.5), 2.0))
    ring(f, f.x, f.z, _r11, 0.6, float(T()["sup"]["laghima"]), 120.0, {"launch": 170.0, "el": f.el})

func sup_agni(f: Fighter, o: Fighter) -> void:
    var el = f.el
    for i in range(5):
        at(0.9 + i * 0.34, func():
            var p = predict(o, 0.62)
            var x = clampf(p.x + randf_range(-14, 14), XMIN, XMAX)
            var z = clampf(p.y + randf_range(-30, 30), 0, ZMAX)
            fx("meteor", x, FLOOR + z * SY, {"light": Color("#ffd84a"), "lr": 50.0, "le": 1.1, "lh": 20.0})
            mark(x, z, 0.62, "#ffd84a")
            var src = ghost(x, z)
            var step = func(h: Hazard, tgt: Fighter, _dt: float) -> void:
                if not h.hit and h.t >= 0.62:
                    h.hit = true
                    sfx("boom"); decal(x, z, "scorch", el, 18); G["shake"] = maxf(G["shake"], 4.0)
                    flash_light(x, FLOOR + z * SY - 10, Color("#ffb04a"), 70.0, 2.0, 0.35)
                    if absf(tgt.x - x) < 24 and absf(tgt.z - z) < 50:
                        damage(tgt, float(T()["sup"]["agni"]), src, 70.0, {"launch": 110.0, "burn": 1.0, "el": el, "inv": 0.1})
            hazard(f.id, 0.8, step)
        )

func sup_varuna(f: Fighter, o: Fighter) -> void:
    var el = f.el
    for d in [0.9, 1.6, 2.3]:
        at(d, func():
            var p = predict(o, 0.5)
            fx("geyser", p.x, FLOOR + p.y * SY, {"light": Color("#7ad4ff"), "lr": 50.0, "le": 1.0, "lh": 30.0})
            mark(p.x, p.y, 1.1, "#7ad4ff", 20)
            var src = ghost(p.x, p.y)
            var step = func(h: Hazard, tgt: Fighter, _dt: float) -> void:
                if not h.hit and h.t >= 1.12 and h.t < 1.5 and absf(tgt.x - p.x) < 22 and absf(tgt.z - p.y) < 48:
                    h.hit = true
                    sfx("splash")
                    damage(tgt, float(T()["sup"]["varuna"]), src, 20.0, {"launch": 300.0, "el": el, "inv": 0.1})
            hazard(f.id, 1.6, step)
            at(1.12, func():
                sfx("splash"); G["shake"] = maxf(G["shake"], 2.0); decal(p.x, p.y, "puddle", el, 20)
            )
        )

func sup_vayu(f: Fighter, o: Fighter) -> void:
    var el = f.el
    at(0.9, func():
        sfx("tornado")
        for side in [-1.0, 1.0]:
            var g = ghost(clampf(o.x + side * 120, XMIN, XMAX), o.z)
            var _u12 = func(): return g.dead
            fx("tornado_wind", g.x, floor_y(g), {"follow": g, "no_flip": true, "until": _u12, "light": Color("#c8fff0"), "lr": 44.0, "le": 0.7, "lh": 30.0})
            var mv = func(gg: Ghost, tgt: Fighter, dt: float, h: Hazard) -> void:
                gg.x += clampf(tgt.x - gg.x, -1, 1) * 70 * dt
                gg.z += clampf(tgt.z - gg.z, -1, 1) * 90 * dt
                if h.t > 2.9:
                    gg.dead = true
            roamer(f, g, 3.0, {"dmg": 4.0, "cap": float(T()["sup"]["vayuCap"]) / 2.0, "every": 0.34, "launch": 130.0, "rx": 18.0, "rz": 44.0, "el": el, "move": mv})
    )

func sup_indra(f: Fighter, o: Fighter) -> void:
    var el = f.el
    at(0.7, func():
        var g = ghost(o.x, o.z)
        var _u13 = func(): return g.dead
        fx("storm", g.x, FLOOR + g.z * SY - 50, {"follow": g, "dy": -50.0, "no_flip": true, "until": _u13, "light": Color("#bfe0ff"), "lr": 60.0, "le": 0.6})
        var step = func(h: Hazard, tgt: Fighter, dt: float) -> void:
            g.x = lerpf2(g.x, tgt.x, dt * 1.6)
            g.z = lerpf2(g.z, tgt.z, dt * 1.6)
            if h.t > 3.1:
                g.dead = true
        hazard(f.id, 3.2, step)
        for i in range(5):
            at(0.3 + i * 0.5, func(): strike(f, g.x + randf_range(-6, 6), g.z, el, float(T()["sup"]["indra"])))
    )

func sup_nova(f: Fighter, o: Fighter) -> void:
    var el = f.el
    at(0.9, func():
        fx("darkexplosion", f.x, floor_y(f), {"light": Color("#b25ae0"), "lr": 80.0, "le": 1.2})
        fx("firering_black", f.x, floor_y(f), {"back": true})
        sfx("dark"); sfx("fire"); G["shake"] = 4.0
        var cx = f.x
        var cz = f.z
        var REACH = 112.0
        for i in range(8):
            var a = (i / 8.0) * TAU
            at(0.5, func(): decal(clampf(cx + cos(a) * 70, XMIN, XMAX), clampf(cz + sin(a) * 70, 0, ZMAX), "void", el, 14))
        var src = ghost(cx, cz)
        var step = func(h: Hazard, tgt: Fighter, _dt: float) -> void:
            if h.hit:
                return
            var d = Vector2(tgt.x - cx, tgt.z - cz).length()
            var hit_at = 0.32 + 0.75 * (1.0 - pow(1.0 - minf(1.0, d / REACH), 1.0 / 3.0))
            if d <= REACH + 8 and h.t >= hit_at and h.t <= hit_at + 0.35 and tgt.h < 20:
                h.hit = true
                damage(tgt, float(T()["sup"]["nova"]), src, 110.0, {"launch": 140.0, "burn": 3.0, "el": el})
        hazard(f.id, 1.7, step)
    )

func sup_patala(f: Fighter, o: Fighter) -> void:
    var el = f.el
    at(0.9, func():
        var g = ghost(o.x, o.z)
        sfx("wave"); sfx("dark")
        var _u14 = func(): return g.dead
        fx("whirlpool", g.x, floor_y(g), {"back": true, "follow": g, "no_flip": true, "until": _u14, "light": Color("#4a6ae0"), "lr": 50.0, "le": 0.8, "lh": 2.0})
        var mv = func(gg: Ghost, tgt: Fighter, dt: float, h: Hazard) -> void:
            gg.x = lerpf2(gg.x, tgt.x, dt * 0.5)
            gg.z = lerpf2(gg.z, tgt.z, dt * 0.5)
            if h.t > 3.1:
                gg.dead = true
        roamer(f, g, 3.2, {"dmg": 3.0, "cap": float(T()["sup"]["patalaCap"]) - 9.0, "every": 0.4, "pull": 90.0, "rx": 26.0, "rz": 60.0, "el": el, "move": mv})
        at(3.1, func():
            fx("tendrils", g.x, floor_y(g))
            fx(fx_variant("splash_", el, "splash_darkwater"), g.x, floor_y(g))
            sfx("splash")
            if absf(o.x - g.x) < 30 and absf(o.z - g.z) < 60:
                damage(o, 9.0, g, 40.0, {"launch": 220.0, "el": el, "inv": 0.1})
        )
    )

func sup_tempest(f: Fighter, o: Fighter) -> void:
    var el = f.el
    at(0.9, func():
        var g = ghost(f.x + f.face * 20, f.z)
        sfx("tornado"); sfx("dark")
        var _u15 = func(): return g.dead
        fx("tornado_dark", g.x, floor_y(g), {"follow": g, "no_flip": true, "until": _u15, "light": Color("#7aa090"), "lr": 44.0, "le": 0.5, "lh": 30.0, "bright": 1.0})
        var mv = func(gg: Ghost, tgt: Fighter, dt: float, h: Hazard) -> void:
            gg.x += sgn(tgt.x - gg.x) * 105 * dt
            gg.z += clampf(tgt.z - gg.z, -1, 1) * 120 * dt
            if h.t > 3.3:
                gg.dead = true
        roamer(f, g, 3.4, {"dmg": 4.0, "cap": float(T()["sup"]["tempestCap"]), "every": 0.3, "pull": 110.0, "launch": 110.0, "rx": 18.0, "rz": 46.0, "el": el, "move": mv})
    )

func sup_kala(f: Fighter, o: Fighter) -> void:
    var el = f.el
    at(0.9, func():
        fx("thunderclap", f.x, floor_y(f), {"back": true, "light": Color("#c05aff"), "lr": 80.0, "le": 1.2, "ll": 0.5})
        sfx("thunder"); G["shake"] = 4.0
        var _r16 = func(t: float) -> float: return 104.0 * minf(1.0, t / 0.3)
        ring(f, f.x, f.z, _r16, 0.4, float(T()["sup"]["kalaRing"]), 130.0, {"el": el, "launch": 100.0})
        var p = predict(o, 0.8)
        var offs = [Vector2(0, 0), Vector2(-26, -50), Vector2(26, 50)]
        for i in range(3):
            var q: Vector2 = offs[i]
            at(0.35 + i * 0.22, func(): strike(f, clampf(p.x + q.x, XMIN, XMAX), clampf(p.y + q.y, 0, ZMAX), el, float(T()["sup"]["kalaBolt"])))
    )

# ---------------------------------------------------------------- projectiles
func shoot(s: Shot) -> void:
    var n = ""
    if s.k == "blast":
        n = fx_variant("projbig_" if s.big else "proj_", s.el, "proj_fire")
    elif s.k == "wave":
        n = "disc_wave"
    elif s.k == "serpent":
        n = "arrow_serpent"
    else:
        n = fx_variant("arrowbig_" if s.k == "big" else "arrow_", s.el, "arrow_fire")
    shot_seq += 1
    s.id = shot_seq
    s.fxn = n
    shot_visual(s)
    G["shots"].append(s)
    _place_shot(s)

func shot_visual(s: Shot) -> void:
    var n: String = s.fxn
    s.node = Node2D.new()
    world.add_child(s.node)
    var sp = FxSprite.new()
    sp.setup(n, fxt(n), s.vx < 0)
    var k = 1.5
    sp.modulate = Color(k, k, k, 1)
    s.node.add_child(sp)
    s.fx = sp
    s.light = PointLight2D.new()
    s.light.texture = light_tex
    s.light.color = elc(s.el)
    s.light.texture_scale = 1.3 if (s.big or s.k == "big") else 0.8
    s.light.energy = 0.5 if s.el.get("dark", false) else 0.9
    s.node.add_child(s.light)

func _place_shot(s: Shot) -> void:
    s.node.position = Vector2(roundf(s.x), roundf(FLOOR + s.z * SY))
    s.fx.position = Vector2(0, -roundf(s.h))
    s.light.position = s.fx.position
    s.fx.flip_h = s.vx < 0

func sim_shots(dt: float) -> void:
    for s in G["shots"]:
        if s.dead:
            continue
        s.t += dt
        var tgt: Fighter = G["f"][1 - s.owner]
        if s.turn > 0 and tgt.hp > 0 and (tgt.x - s.x) * sgn(s.vx) > 0:
            var tt = maxf(0.06, absf(tgt.x - s.x) / absf(s.vx))
            var k = minf(1.0, s.turn * dt)
            s.vz = lerpf2(s.vz, clampf((tgt.z - s.z) / tt, -600, 600), k); s.vh = lerpf2(s.vh, clampf((tgt.h + 22 * tgt.scale - s.h) / tt, -300, 300), k)
        s.x += s.vx * dt; s.z += s.vz * dt; s.h += s.vh * dt
        if s.weave > 0:
            s.z += cos(s.t * 12 + s.weave) * 140 * dt
        s.z = clampf(s.z, -10, ZMAX + 10)
        s.trail.append(Vector2(s.x, FLOOR + s.z * SY - s.h))
        if s.trail.size() > 7:
            s.trail.pop_front()
        if s.t > s.life or s.x < -40 or s.x > W + 40:
            s.dead = true
            continue
        if s.h < 0:
            s.dead = true
            hit_fx(s.el, s.x, FLOOR + s.z * SY, 2, sgn(s.vx), false)
            decal(s.x, s.z, null, s.el, 9.0 if s.big else 5.0)
            continue
        var hit_h = (tgt.h < 14) if s.k == "wave" else (s.h > tgt.h - 2 and s.h < tgt.h + 38 * tgt.scale)
        if not s.hit and absf(s.x - tgt.x) < 6 * tgt.scale + 5 and absf(s.z - tgt.z) < 30 * tgt.scale and hit_h:
            var o = {"proj": true, "el": s.el, "poison": s.poison}
            if s.k == "serpent":
                o["inv"] = 0.12
            if s.k == "arrow":
                o["sfx"] = "punch"
            var landed = damage(tgt, s.dmg, s, s.knock, o)
            if landed:
                shot_bonus(s, tgt)
            if landed or not s.pierce:
                if not s.pierce:
                    s.dead = true
                s.hit = true
        for p in G["shots"]:
            if p != s and p.owner != s.owner and not p.dead and not s.dead and absf(p.x - s.x) < 9 and absf(p.z - s.z) < 24 and absf(p.h - s.h) < 10:
                if p.big and not s.big:
                    s.dead = true
                elif s.big and not p.big:
                    p.dead = true
                else:
                    p.dead = true
                    s.dead = true
                fx("spark_fire", s.x, FLOOR + s.z * SY - s.h)
                flash_light(s.x, FLOOR + s.z * SY - s.h, GOLD, 30.0, 1.4, 0.2)
                sfx("swing")
        _place_shot(s)
        s.fx.step(dt)
    var keep: Array = []
    for s in G["shots"]:
        if s.dead:
            s.node.queue_free()
        else:
            keep.append(s)
    G["shots"] = keep
    var hz: Array = []
    var tg: Array = G["f"]
    for h in G["hz"]:
        h.t += dt
        h.step.call(h, tg[1 - h.owner], dt)
        if h.t <= h.life:
            hz.append(h)
    G["hz"] = hz
    var mk: Array = []
    for m in G["marks"]:
        m["t"] += dt
        if m["t"] < m["until"]:
            mk.append(m)
    G["marks"] = mk

# ---------------------------------------------------------------- the computer opponent
func ai_input(f: Fighter, o: Fighter, dt: float) -> Dictionary:
    if f.ai == null:
        f.ai = {"t": 0.0, "hold_t": 0.0, "strafe": 1.0 if randf() < 0.5 else -1.0, "react": 0.0, "think": 0.0, "mx": 0.0, "mz": 0.0, "style": randf()}
    var a: Dictionary = f.ai
    a["t"] += dt; a["react"] -= dt; a["think"] -= dt
    var dx = o.x - f.x
    var dz = o.z - f.z
    var adx = absf(dx)
    var adz = absf(dz)
    var close = adx < 30 and adz < 30
    var ranged = f.archer or (f.mage and not (o.vanara and close) and sin(a["t"] * 0.4 + a["style"] * 6) > -0.4)
    var want = 115.0 if f.archer else ((90.0 if ranged else 16.0) if f.mage else 14.0)
    var out = {"mx": 0.0, "mz": 0.0, "atk_held": false, "jump_p": false, "atk_p": false, "sup_p": false, "roll_p": false}
    if a["think"] <= 0:
        a["think"] = randf_range(0.1, 0.25)
        a["mx"] = sgn(dx) if adx > want + 14 else (-sgn(dx) if adx < want - 30 else 0.0)
        a["mz"] = sgn(dz) * (0.7 if ranged else 1.0) if adz > 16 else 0.0
        if ranged and sin(a["t"] * 0.9 + a["style"] * 3) > 0.5:
            a["mz"] += a["strafe"] * 0.8
        if (f.x < 36 or f.x > 284) and ranged:
            a["mx"] = sgn(160 - f.x)
    out["mx"] = a["mx"]; out["mz"] = a["mz"]
    var incoming = false
    for s in G["shots"]:
        if s.owner != f.id and (f.x - s.x) * sgn(s.vx) > 0 and absf(f.x - s.x) < 70 and absf(s.z - f.z) < 36:
            incoming = true
    var swing: bool = o.atk != null and o.atk["t"] < o.atk["on"][0] and adx < 34 and adz < 34
    var area = false
    for m in G["marks"]:
        if absf(m["x"] - f.x) < m["r"] + 14 and absf(m["z"] - f.z) < 60:
            area = true
    for h in G["hz"]:
        if h.owner != f.id:
            area = true
    if (incoming or swing or area) and a["react"] <= 0:
        a["react"] = randf_range(0.5, 0.9)
        if randf() < 0.5:
            if area or (incoming and f.vanara):
                out["jump_p"] = true
            else:
                out["roll_p"] = true
    if f.vanara and not f.on_g and f.vh < 0 and f.jumps == 1 and incoming and randf() < 0.5:
        out["jump_p"] = true
    if f.meter >= 100 and randf() < dt * 1.5:
        var k = f.sup_key
        if (adx < 60) if (k == "ajaya" or k == "mahima") else (adx < 180):
            out["sup_p"] = true
    if f.fly > 0:
        out["mx"] = sgn(dx); out["mz"] = sgn(dz) * 0.8
        if adx < 12 and adz < 26:
            out["atk_p"] = true
        return out
    if f.mage and close and o.vanara and f.dodge_cd <= 0 and randf() < dt * 3:
        out["roll_p"] = true; out["mx"] = -sgn(dx)
    if f.archer:
        if close and f.bash_cd <= 0 and not f.aiming:
            out["atk_p"] = true
            return out
        if close and randf() < dt * 2:
            out["roll_p"] = true
    if f.archer or (f.mage and not close):
        a["hold_t"] += dt
        out["atk_held"] = a["hold_t"] < 0.7
        if a["hold_t"] > 1:
            a["hold_t"] = randf_range(-0.3, 0.1)
        if adz > 60:
            out["atk_held"] = false
        if a["hold_t"] < dt * 2 and out["atk_held"]:
            out["atk_p"] = true
    elif close and randf() < dt * 7:
        out["atk_p"] = true
    if f.vanara and adx < 60 and adx > 30 and adz < 30 and f.on_g and randf() < dt * 1.2:
        out["jump_p"] = true
    if f.vanara and not f.on_g and adx < 16 and adz < 30 and f.vh < 60:
        out["atk_p"] = true
    return out

# ---------------------------------------------------------------- the round
func phase_update(dt: float, real: float) -> void:
    G["phase_t"] += real
    var ph: String = G["phase"]
    if ph == "intro":
        if G["phase_t"] > 0.9 and not G["counted"]:
            G["counted"] = true
            fx("countdown", 160, 74, {"hud": true})
            for d in [0.0, 0.63, 1.23]:
                get_tree().create_timer(d).timeout.connect(func(): sfx("beep"))
        if G["phase_t"] > 0.9 + 1.87:
            G["phase"] = "fight"; G["phase_t"] = 0.0; sfx("go")
    elif ph == "fight":
        G["timer"] -= dt
        var a: Fighter = G["f"][0]
        var b: Fighter = G["f"][1]
        if a.hp <= 0 or b.hp <= 0:
            round_end(-1 if (a.hp <= 0 and b.hp <= 0) else (1 if a.hp <= 0 else 0))
        elif G["timer"] <= 0:
            G["timer"] = 0.0
            var ra = a.hp / a.max_hp
            var rb = b.hp / b.max_hp
            round_end(-1 if absf(ra - rb) < 0.005 else (0 if ra > rb else 1), true)
    elif ph == "ko":
        if G["phase_t"] > 2.4 and G["iris"] < 0:
            if G["wins"][0] >= 2 or G["wins"][1] >= 2:
                G["phase"] = "end"; G["phase_t"] = 0.0; G["winner"] = 0 if G["wins"][0] >= 2 else 1; G["menu"] = 0
                var w: Fighter = G["f"][G["winner"]]
                fx("confetti", w.x, floor_y(w))
                var sub = ("VICTORY" if G["winner"] == 0 else "THE COMPUTER WINS") if G["mode"] == "cpu" else "PLAYER %d TAKES THE DUEL" % (G["winner"] + 1)
                G["banner"] = {"text": "%s WINS!" % w.name, "sub": sub, "t": 0.0, "dur": 99.0}
                sfx("win")
            else:
                G["iris"] = 0.0
        if G["iris"] >= 0:
            G["iris"] += real
            if G["iris"] > 1.02:
                G["iris"] = -1.0; G["round"] += 1; round_start()
    elif ph == "end":
        if G["phase_t"] > 2.2:
            G["show_results"] = true

func round_end(winner: int, time := false) -> void:
    G["phase"] = "ko"; G["phase_t"] = 0.0
    if winner >= 0:
        G["wins"][winner] += 1
    if winner < 0:
        G["banner"] = {"text": "DRAW!", "sub": "THIS ROUND DOES NOT COUNT", "t": 0.0, "dur": 2.4}
    else:
        G["banner"] = {"text": "TIME!" if time else "K.O.!", "sub": "%s WINS THE ROUND" % G["f"][winner].name, "t": 0.0, "dur": 2.4}
    if time:
        sfx("bell")

func simulate(real: float) -> void:
    if G["hitstop"] > 0:
        G["hitstop"] -= real
        return
    var sc = G["super_cast"]
    if sc != null:
        sc["t"] += real
    var slow = 1.0
    if sc != null and sc["t"] < 0.9:
        slow = 0.3
    elif G["phase"] == "ko" and G["phase_t"] < 1.2:
        slow = 0.35
    var dt = real * slow
    G["t"] += dt
    if sc != null and sc["t"] > 2:
        G["super_cast"] = null
    var i = 0
    while i < G["timers"].size():
        var tm: Dictionary = G["timers"][i]
        if G["t"] >= tm["at"]:
            G["timers"].remove_at(i)
            tm["fn"].call()
            if G == null:
                return
        else:
            i += 1
    var a: Fighter = G["f"][0]
    var b: Fighter = G["f"][1]
    var ia = to_fight(IN[0])
    var ib
    if G["mode"] == "online":
        ia = neutral_input() if G["net_menu"] else ia
        ib = remote_input()
    elif G["mode"] != "2p":
        ib = ai_input(b, a, dt)
    else:
        ib = to_fight(IN[1])
    fighter_update(a, b, ia, dt)
    fighter_update(b, a, ib, dt)
    sim_shots(dt)
    step_fx(dt)
    phase_update(dt, real)
    for f in G["f"]:
        f.hp_show = maxf(f.hp, f.hp_show - real * (0.0 if f.hurt_t > 0 else 40.0)) if f.hp_show > f.hp else f.hp

# ---------------------------------------------------------------- how each fighter looks this frame
func pose_for(f: Fighter) -> Array:
    # [anim, frame, rot]
    if f.hp <= 0 and f.ko:
        return ["ko" if f.on_g else "hurt", 0, 0]
    if G != null and G["phase"] == "end" and G["winner"] == f.id:
        return ["win", int(f.at * 3) % 2, 0]
    if f.rolling:
        return ["roll", 0, int((f.roll_t / 0.4) * 4) % 4]
    if f.hurt_t > 0:
        return ["hurt", 0, 0]
    if f.cast_t > 0:
        return ["cast", 0, 0]
    if f.diving:
        return ["slam", 0, 0]
    if f.fly > 0:
        return ["fly", 0, 0]
    if f.atk != null:
        return ["atk%d" % int(f.atk["i"]), int(f.atk["t"] * 20), 0]
    if f.slamming:
        return ["slam", 0, 0]
    if f.land_t > 0:
        return ["land", 0, 0]
    if f.aiming:
        if f.mage:
            return ["charge", 0, 0]
        return ["drawn" if f.charge > 0.2 else "aim", 0, 0]
    if f.loosed_t > 0:
        return ["blast" if f.mage else "loosed", 0, 0]
    if not f.on_g:
        return ["jump_up" if f.vh > 0 else "jump_down", 0, 0]
    if Vector2(f.vx, f.vz * 0.45).length() > 14:
        return ["run", int(fposmod(f.at * 11.0 / TAU * 8.0, 8.0)), 0]
    return ["idle", int(f.at * 2.5) % 2, 0]

func frame_rect(key: String, anim: String, frame: int) -> Rect2:
    var sets: Dictionary = D.FIGHTERS["sets"][key]
    var a: Dictionary = sets.get(anim, sets["idle"])
    var i: int = int(a["start"]) + clampi(frame, 0, int(a["count"]) - 1)
    return Rect2((i % 12) * 88, int(i / 12) * 80, 88, 80)

func sync_fighter(f: Fighter) -> void:
    var p = pose_for(f)
    var sc = 2.0 if f.scale > 1.5 else 1.0
    f.node.position = Vector2(roundf(f.x), roundf(floor_y(f)))
    f.spr.region_rect = frame_rect(f.key, p[0], p[1])
    f.spr.flip_h = f.face < 0
    f.squash = maxf(0.0, f.squash - STEP)
    f.spr.scale = Vector2(sc * (1.0 + f.squash * 0.5), sc * (1.0 - f.squash))
    var rot: int = p[2]
    if rot != 0:
        f.spr.offset = Vector2(-44, -56)
        f.spr.position = Vector2(0, -roundf(f.h) - 14 * sc)
        f.spr.rotation = rot * PI / 2 * f.face
    else:
        f.spr.offset = Vector2(-44, -70)
        f.spr.position = Vector2(0, -roundf(f.h))
        f.spr.rotation = 0.0
    var m: ShaderMaterial = f.spr.material
    var blinking = f.inv > 0 and f.hp > 0 and not f.rolling and f.hurt_t <= 0 and int(f.at * 20) % 2 == 1
    m.set_shader_parameter("flash", 0.85 if f.flash > 0 else (0.35 if blinking else 0.0))
    var tint = Color(0, 0, 0, 0)
    var sc_ = G["super_cast"] if G != null else null
    if sc_ != null and sc_["f"] != f.id and sc_["t"] < 1.1:
        tint = Color(INK, 0.45)
    if f.giant > 0:
        tint = Color(Color("#ffb04a"), 0.12 + 0.08 * sin(f.at * 10))
    if f.shield > 0:
        tint = Color(Color("#fff0b0"), 0.18 + 0.1 * sin(f.at * 12))
    m.set_shader_parameter("tint", tint)
    f.node.z_index = 1 if (sc_ != null and sc_["f"] == f.id) else 0
    # afterimages: rolls, blinks, dives, skyfall, knockbacks
    var lie: bool = p[0] == "ko"
    var fast = f.rolling or f.diving or f.fly > 0 or absf(f.vx) > 140 or f.vh < -300
    if fast and not lie:
        f.trail_pos.append([f.node.position + f.spr.position, f.spr.region_rect, f.spr.rotation])
    elif f.trail_pos.size() > 0:
        f.trail_pos.pop_front()
    if f.trail_pos.size() > 4:
        f.trail_pos.pop_front()
    for gi in range(2):
        var g: Sprite2D = f.ghosts[gi]
        var ti = gi * 2
        if ti < f.trail_pos.size() - 1:
            var tp: Array = f.trail_pos[ti]
            g.visible = true
            g.global_position = tp[0]
            g.region_rect = tp[1]
            g.rotation = tp[2]
            g.offset = f.spr.offset
            g.flip_h = f.spr.flip_h
            g.scale = Vector2(sc, sc)
            g.z_index = -1
        else:
            g.visible = false
    # a light that the fighter carries: the element glows when the super is ready
    var e = 0.0
    if f.meter >= 100 and f.hp > 0:
        e = 0.55 + 0.25 * sin(f.at * 6)
    if f.aiming:
        e = maxf(e, 0.3 + 0.6 * minf(1.0, f.charge / 0.6))
    if f.giant > 0:
        e = maxf(e, 0.7)
    f.aura.energy = e
    f.aura.position = Vector2(0, -20 * sc - f.h)
    f.aura.color = Color("#ffb04a") if f.giant > 0 else Color(f.el["glow"])

# ---------------------------------------------------------------- drawing helpers
func glow(ci: CanvasItem, x: float, y: float, r: float, c: Color, a: float) -> void:
    if a <= 0.0 or r <= 0.0:
        return
    ci.draw_texture_rect(light_tex, Rect2(x - r, y - r, r * 2, r * 2), false, Color(c.r, c.g, c.b, clampf(a, 0.0, 1.0)))

func ellipse(ci: CanvasItem, x: float, y: float, rx: float, ry: float, c: Color, a := 1.0) -> void:
    if rx <= 0 or ry <= 0:
        return
    ci.draw_set_transform(Vector2(roundf(x), roundf(y)), 0.0, Vector2(1.0, ry / rx))
    ci.draw_circle(Vector2.ZERO, rx, Color(c, a * c.a))
    ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func box(ci: CanvasItem, x: float, y: float, w: float, h: float, c: Color, a := 1.0) -> void:
    ci.draw_rect(Rect2(roundf(x), roundf(y), roundf(w), roundf(h)), Color(c, a))

func frame_box(ci: CanvasItem, x: float, y: float, w: float, h: float, fill: Color, edge: Color, filled := true) -> void:
    if filled:
        box(ci, x, y, w, h, fill)
    box(ci, x, y, w, 1, edge); box(ci, x, y + h - 1, w, 1, edge); box(ci, x, y, 1, h, edge); box(ci, x + w - 1, y, 1, h, edge)

func text(s: String, x: float, y: float, c: Color, align := 0, scale := 1, shadow = null, outline = INK) -> void:
    font.draw(hud, s, x, y, c, "big", align, scale, outline, shadow)

func small(s: String, x: float, y: float, c: Color, align := 0) -> void:
    font.draw(hud, s, x, y, c, "mini", align, 1, INK, null)

func deva(s: String, x: float, y: float, size: int, c: Color, align := 1) -> void:
    var l: Label
    if deva_used < deva_labels.size():
        l = deva_labels[deva_used]
    else:
        l = Label.new()
        l.add_theme_font_override("font", deva_font)
        l.add_theme_color_override("font_outline_color", INK)
        l.add_theme_constant_override("outline_size", 3)
        hud_layer.add_child(l)
        deva_labels.append(l)
    deva_used += 1
    l.visible = true
    l.text = s
    l.add_theme_font_size_override("font_size", size)
    l.add_theme_color_override("font_color", c)
    var w: float = deva_font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
    l.position = Vector2(roundf(x - (w / 2.0 if align == 1 else (w if align == 2 else 0.0))), roundf(y - size * 0.35))

func draw_fighter_at(ci: CanvasItem, key: String, anim: String, frame: int, x: float, y: float, flip := false, scale := 1.0) -> void:
    var r = frame_rect(key, anim, frame)
    ci.draw_set_transform(Vector2(roundf(x), roundf(y)), 0.0, Vector2(-scale if flip else scale, scale))
    ci.draw_texture_rect_region(sheet(key), Rect2(-44, -70, 88, 80), r)
    ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

# ---------------------------------------------------------------- the world layers
func _draw_sky() -> void:
    if G == null or G["sky"] == null:
        return
    var s: Dictionary = G["sky"]
    var k = minf(1.0, minf(s["t"] * 3.0, (s["life"] - s["t"]) * 1.5))
    if s["dark"]:
        box(sky_node, 0, 0, W, FLOOR - 4, INK, 0.5 * k)
        box(sky_node, 0, 0, W, FLOOR - 4, Color(s["glow"]), 0.12 * k)
    else:
        box(sky_node, 0, 0, W, FLOOR - 4, Color("#ffd890"), 0.22 * k)

func _draw_dim() -> void:
    if G == null or G["super_cast"] == null:
        return
    var t: float = G["super_cast"]["t"]
    if t < 1.1:
        var a = 0.5 * minf(1.0, t * 6) * ((1.1 - t) * 5 if t > 0.9 else 1.0)
        box(dim_node, -20, -20, W + 40, H + 40, INK, a)

func _draw_atmo() -> void:
    var p = atmo_node
    var t = scene_t
    if arena_key == "kishkindha":
        for i in range(5):
            var cx = fmod(i * 78 + t * (3 + (i % 2) * 2), 400.0) - 40
            var cy = 16 + (i % 3) * 13
            for j in range(4):
                p.draw_circle(Vector2(roundf(cx + j * 7 - 10), roundf(cy + (j % 2) * 2)), 6 + (j % 2) * 3, Color(Color("#fff6e8"), 0.35))
    elif arena_key == "kurukshetra":
        for i in range(16):
            var x = fmod(i * 41 + t * (14 + (i % 3) * 6), 340.0) - 10
            var y = 70 + ((i * 23) % 50) + sin(t + i) * 4
            p.draw_circle(Vector2(roundf(x), roundf(y)), 1 + (i % 2), Color(Color("#f4dca8"), 0.35))
    elif arena_key == "manthan":
        for i in range(10):
            var x = fmod(i * 37 + t * 8, 320.0)
            if sin(t * 4 + i * 1.3) > 0.6:
                box(p, x, 92 + (i % 4) * 5, 1, 1, Color.WHITE, 0.9)

func _draw_atmo_add() -> void:
    var p = atmo_add
    var t = scene_t
    if arena_key == "kishkindha":
        for i in range(4):
            var sx = 52 + i * 70 + sin(t * 0.4 + i) * 6
            p.draw_line(Vector2(sx, 0), Vector2(sx + 30, FLOOR - 4), Color(Color("#ffe6a0"), 0.07), 9.0)
    elif arena_key == "lanka":
        glow(p, 60, 30, 30, Color("#d8e0ff"), 0.25)
        for i in range(14):
            var ph = fmod(t * 14 + i * 19, 95.0)
            var x = fmod(i * 29 + sin(t * 0.8 + i) * 12 + 320, 320.0)
            glow(p, x, FLOOR - 6 - ph, 2.0, Color("#ffd86a"), 0.7 * (1 - ph / 95))
    elif arena_key == "battle":
        glow(p, 160, 96, 70, Color("#ff8a2a"), 0.2 + 0.05 * sin(t * 3))
        for i in range(18):
            var ph = fmod(t * 22 + i * 13, 105.0)
            var x = fmod(i * 23 + t * 18 + sin(t * 2 + i) * 8, 320.0)
            glow(p, x, FLOOR - 4 - ph, 1.8, Color("#ffb04a") if i % 2 else Color("#ff4a2a"), 0.9 * (1 - ph / 105))
    elif arena_key == "kailash":
        glow(p, 160, 40, 50, Color("#c8d8ff"), 0.14)
        for i in range(12):
            var x = (i * 27 + 13) % 320
            var y = 20 + ((i * 37) % 60)
            if sin(t * 3 + i * 2.1) > 0.85:
                glow(p, x, y, 3, Color.WHITE, 0.9)
    elif arena_key == "kurukshetra":
        glow(p, 96, 40, 40, Color("#fff4d8"), 0.22)
    elif arena_key == "manthan":
        glow(p, 160, 22, 18, Color("#8af07a"), 0.22 + 0.06 * sin(t * 2))
        for i in range(14):
            var ph = fmod(t * 10 + i * 17, 70.0)
            var x = 120 + ((i * 29) % 80) + sin(t + i) * 4
            glow(p, x, 94 - ph, 2.0, Color("#ffd84a"), 0.8 * (1 - ph / 70))
    else:
        for i in range(10):
            var ph = fmod(t * 6 + i * 11, 70.0)
            var x = fmod(i * 33 + sin(t * 0.7 + i * 1.7) * 14 + 320, 320.0)
            glow(p, x, FLOOR - 12 - ph, 2.0, Color("#c8ffb0"), 0.4 + 0.3 * sin(t * 4 + i))

func _rr(state: Array) -> float:
    state[0] = fmod(state[0] * 9301.0 + 49297.0, 233280.0)
    return state[0] / 233280.0

func _draw_floor() -> void:
    if G == null:
        return
    var p = floor_node
    for d in G["decals"]:
        var fade = minf(1.0, (d["life"] - d["t"]) / 1.5)
        var x: float = d["x"]
        var y: float = FLOOR + d["z"] * SY
        var r: float = d["r"]
        var gc = elc(d["el"]) if d["el"] else Color("#ffb04a")
        var st = [floorf(d["seed"])]
        var ty: String = d["type"]
        if ty == "scorch":
            ellipse(p, x, y, r, r * 0.26, INK, 0.5 * fade); ellipse(p, x, y, r * 0.6, r * 0.16, Color("#2a140c"), 0.6 * fade)
            for i in range(7):
                var a = _rr(st) * TAU
                var q = _rr(st) * r * 0.8
                if int(d["t"] * 6 + i) % 3 != 0 and fade > 0.3:
                    box(p, x + cos(a) * q, y + sin(a) * q * 0.26, 1, 1, Color("#ffb04a") if i % 2 else Color("#ff5a2a"), fade)
        elif ty == "puddle":
            var pc = Color(d["el"]["pal"][3]) if d["el"] else Color("#1c76bc")
            ellipse(p, x, y, r, r * 0.26, pc, 0.35 * fade)
            var rp = fmod(d["t"] * 0.8, 1.0)
            ellipse(p, x, y, r * (0.4 + rp * 0.6), r * 0.26 * (0.4 + rp * 0.6), Color("#78ccf4"), 0.14 * fade * (1 - rp))
        elif ty == "static" or ty == "crack":
            var n = 6 if ty == "static" else 5
            var lc = INK if ty == "static" else Color("#1e140e")
            for i in range(n):
                var a = (i / float(n)) * TAU + _rr(st)
                var px = x
                var py = y
                for j in range(3):
                    var nx = px + cos(a + (_rr(st) - 0.5) * 0.8) * r * 0.32
                    var ny = py + sin(a + (_rr(st) - 0.5) * 0.8) * r * 0.09
                    p.draw_line(Vector2(px, py), Vector2(nx, ny), Color(lc, 0.75 * fade), 1.0)
                    if ty == "crack":
                        box(p, nx, ny - 1, 1, 1, Color("#8e6638"), 0.6 * fade)
                    px = nx
                    py = ny
        elif ty == "swirl":
            for i in range(3):
                p.draw_set_transform(Vector2(x, y), 0.0, Vector2(1.0, 0.26))
                p.draw_arc(Vector2.ZERO, r * (0.4 + i * 0.25), d["t"] * 2 + i * 2, d["t"] * 2 + i * 2 + 2.2, 10, Color(Color("#e0fff4"), 0.3 * fade), 1.0)
                p.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
        else:
            ellipse(p, x, y, r, r * 0.26, INK, 0.65 * fade)
            ellipse(p, x, y, r * 0.6, r * 0.16, gc, 0.18 * fade * (0.7 + 0.3 * sin(d["t"] * 6)))
    for f in G["f"]:
        var r = 9 * f.scale - minf(5.0, f.h * 0.06)
        ellipse(p, f.x, floor_y(f), r, maxf(1.0, r * 0.28), INK, 0.4)
        if f.ring != "" and f.hp > 0:
            var rc = Color(f.ring)
            var sc = 2.0 if f.scale > 1.5 else 1.0
            var a = 0.0
            while a < TAU:
                box(p, f.x + cos(a) * 10 * sc, floor_y(f) + sin(a) * 2.6 * sc, 1, 1, rc, 0.7)
                a += 0.2
    for s in G["shots"]:
        ellipse(p, s.x, FLOOR + s.z * SY, 3, 1, INK, 0.25)
    for m in G["marks"]:
        var k = int(m["t"] * 16) % 2
        ellipse(p, m["x"], FLOOR + m["z"] * SY, m["r"], m["r"] * 0.24, m["c"] if k else INK, 0.5)

func weapon_tip(f: Fighter, k: float) -> Array:
    # where the swung weapon's head is: a sweep from overhead to the front
    var sc = 2.0 if f.scale > 1.5 else 1.0
    var wl = (17.0 if f.mage else 22.0) * sc
    var ang = lerpf2(-1.9, 0.5, clampf(k, 0.0, 1.0))
    var sx = f.x + f.face * 4 * sc
    var sy = scr_y(f) - 24 * sc
    var tx = sx + f.face * cos(ang) * wl
    var ty = sy + sin(ang) * wl
    var mx = sx + f.face * cos(ang) * wl * 0.45
    var my = sy + sin(ang) * wl * 0.45
    return [Vector2(tx, ty), Vector2(mx, my)]

func _draw_over() -> void:
    if G == null:
        return
    var p = over_add
    for f in G["f"]:
        var lie: bool = f.hp <= 0 and f.ko and f.on_g
        var sc = 2.0 if f.scale > 1.5 else 1.0
        var gc = elc(f.el)
        if f.halo != "" and not lie:
            glow(p, f.x - f.face, scr_y(f) - 38 * sc, 9, gc, 0.3)
        # swing trail: a smear in the element's colour behind the weapon head
        if f.atk != null and not lie and (f.vanara or f.mage):
            var a: Dictionary = f.atk
            var on0: float = a["on"][0]
            var on1: float = a["on"][1]
            if a["t"] < on0:
                var tip: Array = weapon_tip(f, 0.0)
                glow(p, tip[0].x, tip[0].y, 2 + 5 * (a["t"] / on0), gc, 0.3 + 0.45 * (a["t"] / on0))
                f.trail = []
            elif a["t"] <= on1 + 0.08:
                f.trail.append(weapon_tip(f, (a["t"] - on0) / maxf(0.01, on1 - on0)))
                if f.trail.size() > 6:
                    f.trail.pop_front()
        elif f.trail.size() > 0:
            f.trail.pop_front()
        if f.trail.size() > 1:
            var edge = Color(f.el["pal"][f.el["pal"].size() - 2])
            for i in range(1, f.trail.size()):
                var k = float(i) / f.trail.size()
                var A: Array = f.trail[i - 1]
                var B: Array = f.trail[i]
                p.draw_colored_polygon(PackedVector2Array([A[0], B[0], B[1], A[1]]), Color(gc, 0.4 * k))
                p.draw_line(A[0], B[0], Color(edge, 0.9 * k), 1.0)
        if f.cast_t > 0:
            var cx = f.x
            var cy = scr_y(f) - 20 * f.scale
            var kk = maxf(0.0, f.cast_t)
            for i in range(16):
                var ph = fmod((1 - kk) * 1.6 + i / 16.0, 1.0)
                var an = i * 2.39996
                var rr = 46 * (1 - ph)
                glow(p, cx + cos(an) * rr, cy + sin(an) * rr * 0.6, 1.5 + ph * 1.5, gc, 0.3 + 0.5 * ph)
        if f.meter >= 100 and not lie and f.hp > 0:
            glow(p, f.x, scr_y(f) - 20 * sc, 16 * sc, gc, 0.16 + 0.08 * sin(f.at * 6))
            if int(f.at * 8) % 3 == 0:
                glow(p, f.x + sin(f.at * 13) * 8, scr_y(f) - 8 - fmod(f.at * 30, 30.0), 1.5, gc, 0.9)
        if f.aiming:
            var k = minf(1.0, f.charge / (0.6 if f.mage else 0.55))
            if f.mage:
                glow(p, f.x + f.face * 6, scr_y(f) - 31, 4 + k * 6, gc, 0.45 + 0.3 * k)
                if k >= 1:
                    glow(p, f.x + f.face * 6, scr_y(f) - 31, 12, gc, 0.3 + 0.2 * sin(f.at * 30))
            elif k >= 1:
                glow(p, f.x + f.face * 17 * sc, scr_y(f) - 28 * sc, 6, gc, 0.55 + 0.2 * sin(f.at * 30))
        if f.mage and f.atk != null:
            glow(p, f.x + f.face * 18, scr_y(f) - 22, 10, gc, 0.3)
        if f.mage and f.loosed_t > 0:
            glow(p, f.x + f.face * 21, scr_y(f) - 27, 8, gc, f.loosed_t * 2.5)
        if f.weapon_key == "sarvaghatini" and not lie:
            glow(p, f.x + f.face * 10, scr_y(f) - 30, 7, Color("#ff8a2a"), 0.2)
        if f.giant > 0:
            glow(p, f.x, scr_y(f) - 36, 30, Color("#ffb04a"), 0.14)
    for s in G["shots"]:
        var wide = 3.5 if (s.k == "big" or s.big) else (1.5 if s.k == "arrow" else 2.5)
        var c = elc(s.el)
        for i in range(1, s.trail.size()):
            p.draw_line(s.trail[i - 1], s.trail[i], Color(c, (0.07 if s.k == "arrow" else 0.14) * i), wide)
    for fl in G["flashes"]:
        var k: float = 1.0 - fl["t"] / fl["life"]
        var r: float = fl["r"] * (0.6 + 0.6 * (1.0 - k))
        var gc = elc(fl["el"]) if fl["el"] else Color.WHITE
        if fl["el"] and fl["el"].get("dark", false):
            p.draw_arc(Vector2(fl["x"], fl["y"]), r + 1, 0, TAU, 16, Color(gc, k), 1.2)
            glow(p, fl["x"], fl["y"], r * 2, gc, 0.4 * k)
        else:
            p.draw_circle(Vector2(fl["x"], fl["y"]), r * 0.7, Color(CREAM, k))
            glow(p, fl["x"], fl["y"], r * 1.8, gc, 0.5 * k)

# ---------------------------------------------------------------- the HUD
func hp_color(v: float) -> Color:
    return Color("#ffd84a") if v > 50 else (Color("#ff8a2a") if v > 25 else Color("#ff3a3a"))

func draw_bar(x: float, y: float, w: float, f: Fighter, right: bool, label: String) -> void:
    var c = hud
    box(c, x - 1, y - 1, w + 2, 9, INK)
    box(c, x, y, w, 7, Color("#3a2232"))
    var show = roundf(w * f.hp_show / f.max_hp)
    var hp = roundf(w * f.hp / f.max_hp)
    var pc = f.hp / f.max_hp * 100.0
    if right:
        box(c, x + w - show, y, show, 7, CREAM); box(c, x + w - hp, y, hp, 7, hp_color(pc)); box(c, x + w - hp, y, hp, 2, Color("#fff6c8"), 0.55)
    else:
        box(c, x, y, show, 7, CREAM); box(c, x, y, hp, 7, hp_color(pc)); box(c, x, y, hp, 2, Color("#fff6c8"), 0.55)
    for i in range(1, 10):
        box(c, x + roundf(w * i / 10.0), y, 1, 7, INK, 0.35)
    var mw = roundf(w * 0.72)
    var mx = x + w - mw if right else x
    var m = roundf(mw * f.meter / 100.0)
    var full = f.meter >= 100
    box(c, mx - 1, y + 9, mw + 2, 5, INK); box(c, mx, y + 10, mw, 3, Color("#1e1a3a"))
    var mc = (Color("#fff3a6") if int(scene_t * 8) % 2 else Color("#ffb04a")) if full else elc(f.el)
    if right:
        box(c, mx + mw - m, y + 10, m, 3, mc)
    else:
        box(c, mx, y + 10, m, 3, mc)
    if full:
        small(label, mx - 3 if right else mx + mw + 3, y + 9, Color("#fff3a6"), 2 if right else 0)
    else:
        small("%s - %s" % [f.cls_name, f.wname], x + w if right else x, y + 16, DIM, 2 if right else 0)
    var st: Array = []
    if f.shield > 0: st.append(["AJAYA", "#ffe9a0"])
    if f.burn > 0: st.append(["BURN", "#ff8a2a"])
    if f.poison > 0: st.append(["VENOM", "#9be3a4"])
    if f.giant > 0: st.append(["MAHIMA", "#ffb04a"])
    if f.fly > 0: st.append(["LAGHIMA", "#c8fff0"])
    for i in range(st.size()):
        small(st[i][0], x + w - i * 34 if right else x + i * 34, y + 23, Color(st[i][1]), 2 if right else 0)

func super_key(i: int) -> String:
    if G["mode"] == "online":
        if i != ON["side"]:
            return "SUPER!"
        return "SUPER! (Y)" if pad_for(0) >= 0 else "SUPER! (%s)" % key_of(0, "sup")
    if G["mode"] == "cpu" and i == 1:
        return "SUPER!"
    if pad_for(0 if G["mode"] == "cpu" else i) >= 0:
        return "SUPER! (Y)"
    return "SUPER! (%s)" % key_of(i, "sup")

func draw_fight_hud() -> void:
    var a: Fighter = G["f"][0]
    var b: Fighter = G["f"][1]
    var two: bool = G["mode"] == "2p"
    text(a.name, 6, 3, a.hud, 0, 1, INK)
    text(b.name, W - 6, 3, b.hud, 2, 1, INK)
    var la = "P1" if two else "YOU"
    var lb = "P2" if two else "CPU"
    if G["mode"] == "online":
        la = "YOU" if ON["side"] == 0 else "FRIEND"
        lb = "YOU" if ON["side"] == 1 else "FRIEND"
    small(la, 6 + font.measure(a.name) + 4, 5, CREAM)
    small(lb, W - 10 - font.measure(b.name) - 4, 5, CREAM, 2)
    draw_bar(6, 12, 124, a, false, super_key(0))
    draw_bar(W - 130, 12, 124, b, true, super_key(1))
    frame_box(hud, 146, 2, 28, 18, Color("#1e1424"), GOLD)
    var tsec = int(ceil(G["timer"]))
    var tc = CREAM
    if tsec <= 10 and G["phase"] == "fight" and int(scene_t * 4) % 2:
        tc = Color("#ff5a4a")
    text("%02d" % tsec, 160, 4, tc, 1, 2, INK, null)
    for i in range(2):
        for side in [-1, 1]:
            var wv: int = G["wins"][0 if side < 0 else 1]
            var x = 160 + side * (20 + i * 7)
            var on = wv > i
            box(hud, x - 2, 22, 5, 5, INK); box(hud, x - 1, 23, 3, 3, GOLD if on else Color("#3a2a40"))
    # combos
    for i in range(2):
        var f: Fighter = G["f"][i]
        if not (f.combo >= 2 and f.combo_t > G["t"]):
            continue
        var x = W - 8 if i else 8
        var al = 2 if i else 0
        var c = Color("#ff5a4a") if f.combo >= 5 else (GOLD if f.combo >= 3 else CREAM)
        f.combo_pop = maxf(0.0, f.combo_pop - STEP)
        text("%d HITS" % f.combo, x, 44 - roundf(f.combo_pop * 12), c, al, 2 if f.combo >= 5 else 1, INK)
        small("UNSTOPPABLE!" if f.combo >= 5 else ("BLITZ!" if f.combo >= 3 else "COMBO"), x, 61 if f.combo >= 5 else 53, c, al)

func draw_nums() -> void:
    var keep: Array = []
    for n in nums:
        n["t"] += STEP
        if n["t"] < 0.8:
            keep.append(n)
            var k: float = n["t"]
            var y: float = n["y"] - 16 * (1 - pow(1 - minf(1.0, k / 0.5), 3))
            var c: Color = n["c"]
            c.a = clampf((0.8 - k) / 0.25, 0.0, 1.0)
            font.draw(hud, n["s"], n["x"], y, c, "big", 1, 1, Color(INK, c.a), null)
    nums = keep

func draw_banner() -> void:
    var bn = G["banner"]
    if bn == null:
        return
    bn["t"] += STEP
    if bn["t"] > bn["dur"]:
        G["banner"] = null
        return
    var k = minf(1.0, bn["t"] * 8.0)
    var y = 58.0
    box(hud, 0, y - 4, W, 30 * k, INK, 0.6)
    box(hud, 0, y - 4, W, 1, GOLD, 0.8 * k); box(hud, 0, y - 4 + 30 * k, W, 1, GOLD, 0.8 * k)
    if k >= 1:
        var shift = maxf(0.0, (0.12 - bn["t"]) * 600)
        var s: String = bn["text"]
        text(s, 160 + shift, y, Color("#ffe27a"), 1, 1 if s.length() > 14 else 2, Color("#8a3a10"))
        small(bn["sub"], 160 - shift, y + 18, CREAM, 1)

func draw_card() -> void:
    var c = G["card"]
    if c == null:
        return
    c["t"] += STEP
    if c["t"] < 0:
        return
    if c["t"] > 1.7:
        G["card"] = null
        return
    var f: Fighter = G["f"][c["f"]]
    var left = f.face > 0
    var k = minf(1.0, c["t"] * 7.0)
    var out: float = (c["t"] - 1.45) * 4 if c["t"] > 1.45 else 0.0
    var y = 34.0
    var off = (-1.0 if left else 1.0) * (1 - k + out) * W
    var sc = Color(f.sup["col"])
    box(hud, off, y, W, 40, INK, 0.82)
    box(hud, off, y, W, 2, sc); box(hud, off, y + 38, W, 2, sc)
    for i in range(12):
        box(hud, fmod(i * 37 + c["t"] * 400, W + 40.0) - 20 + off, y + 6 + (i % 4) * 8, 18, 1, sc, 0.25)
    var px = 40.0 if left else 280.0
    draw_fighter_at(hud, f.key, "cast", 0, px + off, y + 39, not left)
    var tx = 70.0 if left else 250.0
    var nm: String = f.sup["name"]
    text(nm, tx + off, y + 8, sc, 0 if left else 2, 1 if nm.length() > 12 else 2, INK)
    deva(f.sup["dev"], tx + off, y + 27, 13, sc, 0 if left else 2)

func draw_match_menu(title: String, items: Array) -> void:
    box(hud, 0, 0, W, H, INK, 0.45)
    var h = 26 + items.size() * 14
    var y = 90 - h / 2.0 + 20
    frame_box(hud, 90, y, 140, h, Color("#1e1424"), GOLD)
    text(title, 160, y + 6, Color("#ffe27a"), 1)
    for i in range(items.size()):
        text(items[i], 160, y + 22 + i * 14, Color("#ffe27a") if G["menu"] == i else DIM, 1)
    text(">", 98 + int(scene_t * 4) % 2, y + 22 + G["menu"] * 14, GOLD)
    if title == "PAUSED":
        small("ESC / P / START TO RESUME", 160, y + h + 6, CREAM, 1)

# ---------------------------------------------------------------- menus
func cursor_move(r: Dictionary, n: int, cur: int) -> int:
    var p: Dictionary = r["pressed"]
    if p["left"] or p["up"]:
        sfx("menu")
        return (cur + n - 1) % n
    if p["right"] or p["down"]:
        sfx("menu")
        return (cur + 1) % n
    return cur

func ok(r) -> bool:
    return r != null and (r["pressed"]["atk"] or r["pressed"]["jump"] or r["pressed"]["enter"])

func back(r) -> bool:
    return r != null and (r["pressed"]["back"] or r["pressed"]["roll"])

func any_ok() -> bool:
    return ok(IN[0]) or ok(IN[1])

func any_back() -> bool:
    return back(IN[0]) or back(IN[1])

func title_scene() -> void:
    var go = any_key
    for r in IN:
        if r != null:
            for k in r["pressed"]:
                if r["pressed"][k]:
                    go = true
    if go and scene_t > 0.4:
        sfx("confirm"); snd.set_music(true); scene_name = "mode"; scene_t = 0.0

func draw_title() -> void:
    var t = scene_t
    box(hud, 0, 0, W, H, INK, 0.25)
    var k0 = sheet_key(title_def[0], 0)
    var k1 = sheet_key(title_def[1], 1)
    ellipse(hud, 96, 152, 9, 2.5, INK, 0.35); ellipse(hud, 226, 152, 9, 2.5, INK, 0.35)
    draw_fighter_at(hud, k0, "idle", int(t * 2.5) % 2, 96, 152)
    draw_fighter_at(hud, k1, "idle", int((t + 0.3) * 2.5) % 2, 226, 152, true)
    text("ASTRA", 160, 22, Color("#ffe27a"), 1, 5, Color("#8a3a10"))
    text("ARENA", 160, 62, CREAM, 1, 2, INK)
    deva("अस्त्र रणभूमि", 160, 84, 16, Color("#ffb04a"))
    if int(t * 2) % 2 == 0:
        text("PRESS ANY KEY OR BUTTON", 160, 160, CREAM, 1)
    small("MYTHIC 1V1 DUELS - ONE KEYBOARD OR TWO CONTROLLERS", 160, 172, DIM, 1)

const MODES = [["2 PLAYERS", "ONE KEYBOARD OR TWO CONTROLLERS"], ["VS COMPUTER", "PRACTICE AGAINST THE CPU"], ["ONLINE", "CREATE OR JOIN A ROOM WITH A FRIEND"], ["CONTROLS", "SEE AND CHANGE EVERY KEY"]]

func mode_scene() -> void:
    if MENU["ctrl"]:
        controls_scene()
        return
    for r in IN:
        if r != null:
            MENU["mode"] = cursor_move(r, MODES.size(), MENU["mode"])
    if any_ok():
        sfx("confirm")
        if MENU["mode"] == 2:
            mode = "online"; scene_name = "online"; scene_t = 0.0; ON["sub"] = "menu"; ON["row"] = 0
            return
        if MENU["mode"] == 3:
            MENU["ctrl"] = true; CTL["row"] = 0; CTL["col"] = 0; CTL["waiting"] = null
            return
        mode = "2p" if MENU["mode"] == 0 else "cpu"
        open_forge(0)
    elif any_back():
        sfx("back"); scene_name = "title"; scene_t = 0.0

func draw_mode() -> void:
    box(hud, 0, 0, W, H, INK, 0.45)
    text("ASTRA ARENA", 160, 14, Color("#ffe27a"), 1, 2, Color("#8a3a10"))
    if MENU["ctrl"]:
        draw_controls()
        return
    for i in range(MODES.size()):
        var y = 40 + i * 29
        var on: bool = MENU["mode"] == i
        frame_box(hud, 70, y, 180, 25, Color("#3a1e2a") if on else Color("#1e1424"), GOLD if on else Color("#5a4a6a"))
        text(MODES[i][0], 160, y + 5, Color("#ffe27a") if on else CREAM, 1)
        small(MODES[i][1], 160, y + 15, CREAM if on else DIM, 1)
        if on:
            var bob = int(scene_t * 4) % 2
            text(">", 76 + bob, y + 8, GOLD); text("<", 240 - bob, y + 8, GOLD)
    var n = Input.get_connected_joypads().size()
    small(("%d CONTROLLER%s CONNECTED" % [n, "S" if n > 1 else ""]) if n else "PLUG IN CONTROLLERS ANY TIME", 160, 164, Color("#9be3a4") if n else DIM, 1)
    small("M: SOUND ON/OFF   F11: FULL SCREEN", 160, 172, DIM, 1)

const ACT_LABEL = {"up": "UP (INTO SCREEN)", "down": "DOWN (TOWARD YOU)", "left": "LEFT", "right": "RIGHT", "jump": "JUMP", "atk": "ATTACK", "sup": "SUPER", "roll": "ROLL / BLINK"}
const PAD_LABEL = {"up": "STICK / D-PAD", "down": "STICK / D-PAD", "left": "STICK / D-PAD", "right": "STICK / D-PAD", "jump": "A", "atk": "X", "sup": "Y / LT", "roll": "B / BUMPERS"}

func move_name(who: int) -> String:
    var k: Dictionary = KEYS["p2" if who else "p1"]
    var n: Array = []
    for a in ["up", "left", "down", "right"]:
        n.append(key_name(k[a]))
    if n == ["UP", "LEFT", "DOWN", "RIGHT"]:
        return "ARROWS"
    var one = true
    for s in n:
        if s.length() != 1:
            one = false
    return "".join(n) if one else "/".join(n)

func controls_scene() -> void:
    if CTL["waiting"] != null:
        return
    CTL["msg_t"] -= STEP
    var rows = BIND_ACTIONS.size() + 2
    for r in IN:
        if r == null:
            continue
        if r["pressed"]["up"]:
            CTL["row"] = (CTL["row"] + rows - 1) % rows; sfx("menu")
        if r["pressed"]["down"]:
            CTL["row"] = (CTL["row"] + 1) % rows; sfx("menu")
        if (r["pressed"]["left"] or r["pressed"]["right"]) and CTL["row"] < BIND_ACTIONS.size():
            CTL["col"] = 1 - CTL["col"]; sfx("menu")
    if any_ok():
        if CTL["row"] == BIND_ACTIONS.size():
            KEYS = default_keys(); save_cfg(); CTL["msg"] = "KEYS RESET TO DEFAULTS"; CTL["msg_t"] = 2.0; sfx("confirm")
            return
        if CTL["row"] == BIND_ACTIONS.size() + 1:
            MENU["ctrl"] = false; sfx("back")
            return
        var p = "p2" if CTL["col"] else "p1"
        var a: String = BIND_ACTIONS[CTL["row"]]
        CTL["waiting"] = {"p": p, "a": a}; sfx("confirm")
        text_hook = func(e: InputEventKey) -> void:
            if e.physical_keycode == KEY_ESCAPE:
                CTL["waiting"] = null; text_hook = Callable(); sfx("back")
                return
            var code = key_code(e)
            if bind_key(p, a, code):
                CTL["msg"] = "%s %s: %s" % ["PLAYER 1" if p == "p1" else "PLAYER 2", ACT_LABEL[a], key_name(code)]; sfx("confirm")
            else:
                CTL["msg"] = "%s IS RESERVED - TRY ANOTHER" % key_name(code); sfx("back")
            CTL["msg_t"] = 2.5; CTL["waiting"] = null; text_hook = Callable()
            held_keys.clear()
    elif any_back():
        MENU["ctrl"] = false; sfx("back")

func draw_controls() -> void:
    frame_box(hud, 10, 32, 300, 146, Color("#1e1424"), GOLD)
    var cx = [18, 132, 192, 252]
    var y0 = 50
    var rh = 11
    text("ACTION", cx[0], 37, Color("#ffe27a")); text("PLAYER 1", cx[1], 37, Color(D.PLAYER_COL[0])); text("PLAYER 2", cx[2], 37, Color(D.PLAYER_COL[1])); text("PAD", cx[3], 37, Color("#9be3a4"))
    for i in range(BIND_ACTIONS.size()):
        var a: String = BIND_ACTIONS[i]
        var y = y0 + i * rh
        var on: bool = CTL["row"] == i
        if on:
            box(hud, 14, y - 2, 292, rh, Color("#3a1e2a"))
        small(ACT_LABEL[a], cx[0], y, CREAM if on else DIM)
        for c in range(2):
            var sel: bool = on and CTL["col"] == c
            var w = CTL["waiting"]
            var wait: bool = w != null and w["a"] == a and w["p"] == ("p2" if c else "p1")
            var label = ("PRESS A KEY" if int(scene_t * 4) % 2 else "") if wait else key_name(KEYS["p2" if c else "p1"][a])
            if sel:
                frame_box(hud, cx[c + 1] - 4, y - 2, 56, rh, INK, Color(D.PLAYER_COL[c]), false)
            small(label, cx[c + 1], y, Color("#ffe27a") if (wait or sel) else CREAM)
        small(PAD_LABEL[a], cx[3], y, DIM)
    var yb = y0 + BIND_ACTIONS.size() * rh + 3
    var items = ["RESET TO DEFAULTS", "BACK"]
    for i in range(2):
        var on: bool = CTL["row"] == BIND_ACTIONS.size() + i
        text(items[i], 160, yb + i * 11, Color("#ffe27a") if on else DIM, 1)
        if on:
            text(">", 160 - font.measure(items[i]) / 2.0 - 10 + int(scene_t * 4) % 2, yb + i * 11, GOLD)
    var msg: String = "PRESS THE NEW KEY - ESC CANCELS" if CTL["waiting"] != null else (CTL["msg"] if CTL["msg_t"] > 0 else "CHOOSE A KEY AND PRESS ATTACK OR ENTER TO CHANGE IT")
    small(msg, 160, 170, Color("#9be3a4") if (CTL["msg_t"] > 0 and CTL["waiting"] == null) else DIM, 1)

# ---- the forge: character creation
const ROWS = ["NAME", "CLASS", "WEAPON", "SPECIAL", "RANDOMIZE", "READY"]

func open_forge(who: int) -> void:
    FORGE["who"] = who; FORGE["row"] = 0; FORGE["editing"] = false
    FORGE["lo"] = random_loadout() if (mode == "cpu" and who == 1 and not cpu_set) else fix_loadout(LO[who])
    if mode == "online":
        ON["ready"] = false
    scene_name = "forge"; scene_t = 0.0

func forge_input() -> void:
    var cpu = mode == "cpu"
    var r = IN[0] if (cpu or mode == "online") else IN[FORGE["who"]]
    if r == null:
        return
    var lo: Dictionary = FORGE["lo"]
    var C: Dictionary = D.CLASSES[lo["cls"]]
    if FORGE["editing"]:
        if r["pressed"]["jump"] or r["pressed"]["atk"]:
            stop_typing()
        return
    var row: int = FORGE["row"]
    if r["pressed"]["up"]:
        row = (row + ROWS.size() - 1) % ROWS.size(); sfx("menu")
    if r["pressed"]["down"]:
        row = (row + 1) % ROWS.size(); sfx("menu")
    FORGE["row"] = row
    var step = -1 if r["pressed"]["left"] else (1 if r["pressed"]["right"] else 0)
    if step != 0:
        if row == 0:
            var list: Array = D.NAMES[lo["cls"]]
            FORGE["name_idx"] = (FORGE["name_idx"] + step + list.size()) % list.size(); lo["name"] = list[FORGE["name_idx"]]; sfx("type")
        if row == 1:
            var was_default: bool = lo["name"] in D.NAMES[lo["cls"]]
            var order: Array = D.CLASS_ORDER
            lo["cls"] = order[(order.find(lo["cls"]) + step + order.size()) % order.size()]
            lo["weapon"] = first_key(D.WEAPONS[lo["cls"]]); lo["special"] = first_key(D.SPECIALS[lo["cls"]])
            if was_default:
                lo["name"] = D.NAMES[lo["cls"]][0]
            sfx("menu")
        if row == 2:
            var ks: Array = D.WEAPONS[lo["cls"]].keys()
            lo["weapon"] = ks[(ks.find(lo["weapon"]) + step + ks.size()) % ks.size()]; sfx("menu")
        if row == 3 and C["style"] != "mage":
            var ks: Array = D.SPECIALS[lo["cls"]].keys()
            lo["special"] = ks[(ks.find(lo["special"]) + step + ks.size()) % ks.size()]; sfx("menu")
        FORGE["lo"] = fix_loadout(lo)
    if ok(r):
        if row == 0:
            start_typing()
            return
        if row == 4:
            var keep: String = FORGE["lo"]["name"]
            FORGE["lo"] = random_loadout()
            if keep != "" and not (keep in D.NAMES[FORGE["lo"]["cls"]]):
                FORGE["lo"]["name"] = keep
            sfx("confirm")
            return
        if row == 5 and mode == "online":
            sfx("confirm")
            LO[FORGE["who"]] = FORGE["lo"].duplicate()
            save_cfg()
            net.ctrl({"t": "lo", "lo": FORGE["lo"]})
            ON["ready"] = true
            scene_name = "online"; scene_t = 0.0; ON["sub"] = "ready_wait"
            check_both_ready()
            return
        if row == 5:
            sfx("confirm")
            LO[FORGE["who"]] = FORGE["lo"].duplicate()
            if cpu and FORGE["who"] == 1:
                cpu_set = true
            save_cfg()
            if FORGE["who"] == 0:
                open_forge(1)
            else:
                scene_name = "arena"; scene_t = 0.0; MENU["arena"] = D.ARENA_ORDER.find(arena_key)
            return
        FORGE["row"] = mini(5, row + 1); sfx("menu")
    elif back(r):
        sfx("back")
        if mode == "online":
            leave_room("")
        elif FORGE["who"] == 1:
            open_forge(0)
        else:
            scene_name = "mode"; scene_t = 0.0

func start_typing() -> void:
    FORGE["editing"] = true; FORGE["typed"] = ""; sfx("confirm")
    text_hook = func(e: InputEventKey) -> void:
        var k = e.physical_keycode
        if k == KEY_ENTER or k == KEY_KP_ENTER or k == KEY_ESCAPE or k == KEY_TAB:
            stop_typing()
            return
        if k == KEY_BACKSPACE:
            FORGE["typed"] = FORGE["typed"].left(FORGE["typed"].length() - 1); sfx("type")
            return
        var ch = String.chr(e.unicode).to_upper() if e.unicode > 0 else ""
        if ch.length() == 1 and ((ch >= "A" and ch <= "Z") or (ch >= "0" and ch <= "9") or ch == " ") and FORGE["typed"].length() < 10:
            FORGE["typed"] += ch; sfx("type")

func stop_typing() -> void:
    text_hook = Callable(); FORGE["editing"] = false
    held_keys.clear()
    var n: String = FORGE["typed"].strip_edges()
    if n != "":
        FORGE["lo"]["name"] = n
    FORGE["lo"] = fix_loadout(FORGE["lo"]); sfx("confirm")

func draw_forge() -> void:
    box(hud, 0, 0, W, H, INK, 0.55)
    var lo: Dictionary = FORGE["lo"]
    var C: Dictionary = D.CLASSES[lo["cls"]]
    var Wp: Dictionary = D.WEAPONS[lo["cls"]][lo["weapon"]]
    var sp: Dictionary = D.SPECIALS[lo["cls"]][lo["special"]]
    var who: int = FORGE["who"]
    var cpu = mode == "cpu"
    var pc = Color(D.PLAYER_COL[who])
    var is_mage: bool = C["style"] == "mage"
    var el: Dictionary = ELS[Wp["el"]]
    var online = mode == "online"
    var title_s = "FORGE THE CPU WARRIOR" if (cpu and who == 1) else ("ONLINE - FORGE YOUR WARRIOR" if online else "PLAYER %d - FORGE YOUR WARRIOR" % (who + 1))
    text(title_s, 8, 5, pc, 0, 1, INK)
    if online:
        small("ROOM %s" % ON["code"], W - 6, 7, DIM, 2)
    elif not cpu:
        small("%s + %s / PAD %d" % [move_name(who), key_of(who, "atk"), who + 1], W - 6, 7, DIM, 2)
    var name_v: String = (FORGE["typed"] + ("_" if int(scene_t * 3) % 2 else " ")) if FORGE["editing"] else lo["name"]
    var vals = [name_v, C["name"], Wp["name"], sp["name"], "RANDOMIZE", "READY!"]
    var labels = ["NAME", "CLASS", C["weaponLabel"], C["specialLabel"], "", ""]
    for i in range(ROWS.size()):
        var y = 20 + i * 20
        var on: bool = FORGE["row"] == i
        var bob = int(scene_t * 4) % 2
        frame_box(hud, 6, y, 192, 18, Color("#3a1e2a") if on else Color("#1e1424"), pc if on else Color("#4a3a5a"))
        if labels[i] != "":
            small(labels[i], 11, y + 6, CREAM if on else DIM)
        var vx = 102 if i >= 4 else 116
        var vc = Color("#9be3a4") if i == 5 else (Color("#ffe27a") if on else CREAM)
        text(vals[i], vx, y + 5, vc, 1)
        if on and i <= 3 and not (i == 3 and is_mage) and not FORGE["editing"]:
            text("<", 62 - bob, y + 5, pc); text(">", 186 + bob, y + 5, pc)
        if i == 3 and is_mage:
            small("LOCKED", 192, y + 7, DIM, 2)
    frame_box(hud, 6, 142, 192, 34, Color("#140e1c"), Color("#4a3a5a"))
    var desc: Array
    match int(FORGE["row"]):
        0:
            desc = ["TYPE A NAME (A-Z, 0-9), UP TO 10.", "ENTER TO FINISH, BACKSPACE TO ERASE."] if FORGE["editing"] else ["ATTACK: TYPE A NAME ON THE KEYBOARD.", "LEFT / RIGHT: PICK A NAME (CONTROLLERS)."]
        1:
            desc = ["%s - %s" % [C["role"], C["blurb"][0]], C["blurb"][1]]
        2:
            desc = ["%s: BLASTS AND A %s" % [Wp["name"], "DARK" if el.get("dark", false) else "DIVINE"], "SWORD INFUSED WITH THIS ELEMENT."] if is_mage else [Wp["line"], "ELEMENT: %s" % el["name"]]
        3:
            desc = [sp["line"], "THE ULTIMATE IS SET BY YOUR ELEMENT." if is_mage else "FILL THE GOLD BAR, THEN PRESS SUPER."]
        4:
            desc = ["ROLL A RANDOM CLASS, WEAPON AND SPECIAL.", "YOUR NAME STAYS."]
        _:
            desc = ["LOCK IN THIS WARRIOR.", "ROLL / ESC GOES BACK."]
    for i in range(desc.size()):
        small(desc[i], 12, 148 + i * 9, DIM if i else CREAM)
    # the preview: the warrior at twice the size, showing off its attack
    frame_box(hud, 204, 20, 110, 156, Color("#120c18"), pc)
    var t = scene_t
    var cyc = fmod(t, 2.6)
    var px = 252.0
    var py = 164.0
    var key = sheet_key(lo, who)
    ellipse(hud, px - 4, py + 1, 26, 6, Color("#2a2036"))
    var anim = "idle"
    var fr = int(t * 2.5) % 2
    if cyc > 1.5:
        if C["style"] == "archer":
            anim = "drawn" if cyc < 2.1 else "loosed"; fr = 0
        elif is_mage:
            if cyc < 2.05:
                if int(t / 2.6) % 2:
                    anim = "atk2"; fr = int((cyc - 1.5) * 0.8 * 20)
                else:
                    anim = "charge"; fr = 0
            else:
                anim = "blast"; fr = 0
        else:
            anim = "atk2"; fr = int(minf(0.5, (cyc - 1.5) * 0.6) * 20)
    draw_fighter_at(hud, key, anim, fr, px - 6, py, false, 2.0)
    if cyc > 2.05 and cyc < 2.1 and not FORGE["fired"]:
        FORGE["fired"] = true
        var hk: String = el.get("hit", "")
        var n = fx_variant("zap_", el, "zap_lightning") if hk == "zap" else ("blunt_stone" if hk == "rock" else fx_variant("spark_", el, "spark_fire"))
        fx(n, px + 44, py - 34, {"hud": true})
    if cyc < 2:
        FORGE["fired"] = false
    deva(C["dev"], px, 30, 14, pc)
    small("%s - %s" % [C["name"], C["role"]], px, 46, CREAM, 1)
    deva(Wp["dev"], px, 60, 11, Color(el["glow"]))

func arena_scene() -> void:
    for r in IN:
        if r != null:
            var n = cursor_move(r, D.ARENA_ORDER.size(), MENU["arena"])
            if n != MENU["arena"]:
                MENU["arena"] = n; set_arena(D.ARENA_ORDER[n])
    if any_ok():
        sfx("confirm")
        if mode == "online":
            var los = match_los()
            var key: String = D.ARENA_ORDER[MENU["arena"]]
            net.ctrl({"t": "start", "los": los, "arena": key})
            new_match(los, key, "online")
        else:
            new_match(LO, D.ARENA_ORDER[MENU["arena"]], mode)
    elif any_back():
        sfx("back")
        open_forge(0 if mode == "online" else 1)

func draw_arena() -> void:
    var a: Dictionary = D.ARENAS[D.ARENA_ORDER[MENU["arena"]]]
    box(hud, 0, 0, W, 34, INK, 0.6)
    text("CHOOSE THE ARENA", 160, 4, Color("#ffe27a"), 1)
    text(a["name"], 160, 16, CREAM, 1)
    small(a["sub"], 160, 26, DIM, 1)
    var bob = int(scene_t * 4) % 2
    text("<", 8 - bob, 84, GOLD, 0, 2); text(">", W - 16 + bob, 84, GOLD, 0, 2)
    var n: int = D.ARENA_ORDER.size()
    var dx0 = 160 - n * 7 / 2.0
    for i in range(n):
        box(hud, dx0 + i * 7, 170, 4, 4, INK); box(hud, dx0 + 1 + i * 7, 171, 2, 2, GOLD if i == MENU["arena"] else DIM)
    deva(a["dev"], 160, 150, 14, Color("#ffe27a"))
    var los = match_los()
    for i in range(2):
        var lo: Dictionary = los[i]
        var x = 236.0 if i else 84.0
        ellipse(hud, x, 136, 9, 2.5, INK, 0.35)
        draw_fighter_at(hud, sheet_key(lo, i), "idle", int((scene_t + i) * 2.5) % 2, x, 136, i == 1)
        small(lo["name"], x, 100, Color(D.LOOKS[sheet_key(lo, i)]["hud"]), 1)

const PAUSE = ["RESUME", "RESTART", "EDIT WARRIORS", "QUIT TO TITLE"]
const RESULTS = ["REMATCH", "EDIT WARRIORS", "CHANGE ARENA", "QUIT TO TITLE"]

func match_menu(items: Array) -> String:
    for r in IN:
        if r != null:
            if r["pressed"]["up"]:
                G["menu"] = (G["menu"] + items.size() - 1) % items.size(); sfx("menu")
            if r["pressed"]["down"]:
                G["menu"] = (G["menu"] + 1) % items.size(); sfx("menu")
    if any_ok():
        sfx("confirm")
        return items[G["menu"]]
    return ""

func do_choice(c: String) -> void:
    if c == "":
        return
    if c == "RESUME":
        G["paused"] = false
        snd.music.stream_paused = false
        for p in snd.pool:
            p.stream_paused = false
    elif c == "RESTART" or c == "REMATCH":
        snd.music.stream_paused = false
        new_match(G["los"], G["arena"], G["mode"])
    elif c == "EDIT WARRIORS":
        free_match(); open_forge(0)
    elif c == "CHANGE ARENA":
        free_match(); scene_name = "arena"; scene_t = 0.0
    elif c == "QUIT TO TITLE":
        free_match(); scene_name = "title"; scene_t = 0.0

func fight_scene(real: float) -> void:
    if G["mode"] == "online":
        online_fight(real)
        return
    var start: bool = esc_pressed or (IN[0] != null and IN[0]["pressed"]["start"]) or (IN[1] != null and IN[1]["pressed"]["start"])
    if G["show_results"]:
        do_choice(match_menu(RESULTS))
        if G != null:
            step_fx(real)
            for f in G["f"]:
                f.at += real
        return
    if start and G["phase"] != "end":
        G["paused"] = not G["paused"]; G["menu"] = 0; sfx("back" if G["paused"] else "confirm")
        snd.music.stream_paused = G["paused"]
        for p in snd.pool:
            p.stream_paused = G["paused"]
        if G["paused"]:
            return
    if G["paused"]:
        do_choice(match_menu(PAUSE))
        return
    simulate(real)
    if G != null:
        G["shake"] = maxf(0.0, G["shake"] - real * 14)
        G["flash"] = G["flash"] - real

# ---------------------------------------------------------------- the loop
func _physics_process(_delta: float) -> void:
    var cpu_side = (mode == "cpu" and (scene_name == "fight" or scene_name == "forge")) or (mode == "online" and scene_name in ["online", "forge", "arena", "fight"])
    if cpu_side:
        IN = [read_player(0, true), null]
    else:
        IN = [read_player(0), read_player(1)]
    scene_t += STEP
    net_tick()
    match scene_name:
        "title":
            title_scene()
        "mode":
            mode_scene()
        "online":
            online_scene()
        "forge":
            forge_input()
        "arena":
            arena_scene()
        "fight":
            fight_scene(STEP)
    any_key = false
    esc_pressed = false
    if scene_name != "fight" or G == null:
        step_fx(STEP)
    step_amb(STEP)
    step_lights(STEP)
    # the decals and flashes age in real time
    if G != null:
        var dk: Array = []
        for d in G["decals"]:
            d["t"] += STEP
            if d["t"] < d["life"]:
                dk.append(d)
        G["decals"] = dk
        var fk: Array = []
        for fl in G["flashes"]:
            fl["t"] += STEP
            if fl["t"] < fl["life"]:
                fk.append(fl)
        G["flashes"] = fk
        if G["mode"] == "online" and not G["net_host"]:
            var mk: Array = []
            for m in G["marks"]:
                m["t"] += STEP
                if m["t"] < m["until"]:
                    mk.append(m)
            G["marks"] = mk
        for f in G["f"]:
            sync_fighter(f)
    _camera()
    for n in [sky_node, atmo_node, atmo_add, floor_node, dim_node, over_add, hud]:
        n.queue_redraw()

func _camera() -> void:
    var off = Vector2.ZERO
    var zoom = 1.0
    var center = Vector2(W / 2.0, H / 2.0)
    if G != null and scene_name == "fight":
        var sh: float = G["shake"]
        if sh > 0.3:
            off = Vector2(roundf(randf_range(-sh, sh)), roundf(randf_range(-sh, sh)))
        var kk = G["kick"]
        if kk != null and kk["t"] > 0:
            off.x += kk["x"]
            kk["t"] -= STEP
        var z = G["zoom"]
        if z != null and not G["paused"]:
            z["t"] += STEP
            if z["t"] > z["life"]:
                G["zoom"] = null
            else:
                zoom = 2.0
                center = Vector2(clampf(roundf(z["x"]), W / 4.0, W * 0.75), clampf(roundf(z["y"]), H / 4.0, H * 0.75))
    cam.position = center
    cam.offset = off
    cam.zoom = Vector2(zoom, zoom)

func _draw_hud() -> void:
    deva_used = 0
    match scene_name:
        "title":
            draw_title()
        "mode":
            draw_mode()
        "forge":
            draw_forge()
        "arena":
            draw_arena()
        "online":
            draw_online()
        "fight":
            if G != null:
                if G["flash"] > 0:
                    box(hud, 0, 0, W, H, Color(1.0, 0.88, 0.67), minf(0.45, G["flash"] * 1.2))
                draw_fight_hud()
                if G["phase"] == "intro" and not G["paused"]:
                    small("ESC: PAUSE", 160, 172, DIM, 1)
                draw_nums()
                draw_banner()
                draw_card()
                if G["iris"] >= 0:
                    var k: float = G["iris"] / 1.02
                    box(hud, 0, 0, W, H, Color("#0b0a10"), 1.0 - absf(k * 2.0 - 1.0))
                if G["mode"] == "online":
                    if G["show_results"]:
                        draw_match_menu("DUEL OVER", RESULTS_ON if G["net_host"] else GUEST_RESULTS)
                        if not G["net_host"]:
                            small("THE ROOM'S HOST PICKS WHAT'S NEXT", 160, 150, CREAM, 1)
                    elif G["net_menu"]:
                        draw_match_menu("MENU", NET_MENU)
                        small("THE MATCH KEEPS GOING - ESC CLOSES THIS", 160, 150, CREAM, 1)
                elif G["paused"]:
                    draw_match_menu("PAUSED", PAUSE)
                elif G["show_results"]:
                    draw_match_menu("DUEL OVER", RESULTS)
    for i in range(deva_used, deva_labels.size()):
        deva_labels[i].visible = false

# ---------------------------------------------------------------- online play
const RESULTS_ON = ["REMATCH", "NEW WARRIORS", "CHANGE ARENA", "LEAVE ROOM"]
const GUEST_RESULTS = ["LEAVE ROOM"]
const NET_MENU = ["RESUME", "LEAVE ROOM"]
const ON_MENU = ["CREATE ROOM", "JOIN ROOM", "BACK"]

func neutral_input() -> Dictionary:
    return {"mx": 0.0, "mz": 0.0, "atk_held": false, "jump_p": false, "atk_p": false, "sup_p": false, "roll_p": false}

# the friend's inputs since last tick: the latest stick and held keys, and any press at all
func remote_input() -> Dictionary:
    var out = {"mx": remote_last[0], "mz": remote_last[1], "atk_held": remote_last[2], "jump_p": false, "atk_p": false, "sup_p": false, "roll_p": false}
    for a in REMOTE_Q:
        out["mx"] = a[0]; out["mz"] = a[1]; out["atk_held"] = a[2]
        if a[3]: out["jump_p"] = true
        if a[4]: out["atk_p"] = true
        if a[5]: out["sup_p"] = true
        if a[6]: out["roll_p"] = true
        remote_last = a
    REMOTE_Q.clear()
    return out

func match_los() -> Array:
    if mode != "online":
        return LO
    var rl = ON["remote_lo"] if ON["remote_lo"] != null else default_loadout(1 - ON["side"])
    return [LO[0], rl] if ON["side"] == 0 else [rl, LO[1]]

func start_online_forge() -> void:
    ON["remote_lo"] = null
    ON["ready"] = false
    open_forge(ON["side"])

func check_both_ready() -> void:
    if not ON["ready"] or ON["remote_lo"] == null:
        return
    if ON["side"] == 0:
        scene_name = "arena"; scene_t = 0.0; MENU["arena"] = maxi(0, D.ARENA_ORDER.find(arena_key))
    else:
        scene_name = "online"; scene_t = 0.0; ON["sub"] = "arena_wait"

func leave_room(msg: String) -> void:
    if text_hook.is_valid():
        text_hook = Callable()
    net.close()
    free_match()
    mode = "online"
    scene_name = "online"; scene_t = 0.0
    ON["sub"] = "menu"; ON["msg"] = msg; ON["msg_t"] = 4.0 if msg != "" else 0.0; ON["remote_lo"] = null; ON["ready"] = false; ON["code"] = ""
    snd.set_music(true)

func in_room() -> bool:
    return mode == "online" and scene_name in ["forge", "arena", "fight"] or (scene_name == "online" and ON["sub"] in ["waiting", "ready_wait", "arena_wait"])

func net_tick() -> void:
    if net.ws == null:
        return
    net.poll(STEP)
    var msgs = net.inbox.duplicate()
    net.inbox.clear()
    for m in msgs:
        if m.has("ctrl"):
            handle_ctrl(m["ctrl"])
            if net.ws == null:
                return
        elif G != null and G["mode"] == "online":
            var d: Dictionary = m["data"]
            if G["net_host"] and d.has("i"):
                REMOTE_Q.append(d["i"])
            elif not G["net_host"] and d.has("g"):
                SNAPQ.append(d)
    if net.state == "closed":
        if scene_name == "online" and ON["sub"] in ["connecting"]:
            net.close()
            ON["sub"] = "menu"; ON["msg"] = "COULD NOT REACH THE SERVER"; ON["msg_t"] = 4.0
        elif in_room():
            leave_room("LOST CONNECTION TO THE SERVER")

func handle_ctrl(d: Dictionary) -> void:
    var t: String = str(d.get("t", ""))
    match t:
        "created":
            ON["code"] = str(d.get("code", "")); ON["sub"] = "waiting"; ON["side"] = 0; sfx("confirm")
        "joined":
            ON["code"] = str(d.get("code", "")); ON["side"] = 1; sfx("confirm"); start_online_forge()
        "peer_joined":
            ON["side"] = 0; sfx("confirm"); start_online_forge()
        "error":
            net.close()
            ON["msg"] = str(d.get("msg", "SOMETHING WENT WRONG")); ON["msg_t"] = 4.0; sfx("back")
            ON["sub"] = "join" if ON["want"] == "join" else "menu"
            if ON["sub"] == "join":
                start_code_typing()
        "peer_left":
            leave_room("YOUR FRIEND LEFT THE ROOM")
        "lo":
            ON["remote_lo"] = fix_loadout(d.get("lo", {}))
            check_both_ready()
        "start":
            if ON["side"] == 1:
                var los = d.get("los", [])
                if los is Array and los.size() == 2:
                    new_match([fix_loadout(los[0]), fix_loadout(los[1])], str(d.get("arena", "lanka")), "online")
        "forge":
            free_match(); start_online_forge()
        "arena":
            if ON["side"] == 1:
                free_match(); scene_name = "online"; scene_t = 0.0; ON["sub"] = "arena_wait"

func connect_room(want: String) -> void:
    ON["want"] = want
    ON["sub"] = "connecting"
    ON["msg"] = ""
    net.open(NetConfig.RELAY_URL)

func start_code_typing() -> void:
    ON["pend"] = 0
    text_hook = func(e: InputEventKey) -> void:
        var k = e.physical_keycode
        if k == KEY_ESCAPE:
            text_hook = Callable(); ON["sub"] = "menu"; sfx("back")
            return
        if k == KEY_BACKSPACE:
            ON["code"] = ON["code"].left(ON["code"].length() - 1); sfx("type")
            return
        if k == KEY_ENTER or k == KEY_KP_ENTER:
            try_join()
            return
        var ch = String.chr(e.unicode).to_upper() if e.unicode > 0 else ""
        if ch == "0": ch = "O"
        if ch == "1": ch = "I"
        if ch.length() == 1 and CODE_CHARS.contains(ch) and ON["code"].length() < 4:
            ON["code"] += ch; sfx("type")

func try_join() -> void:
    if ON["code"].length() != 4:
        sfx("back")
        return
    text_hook = Callable()
    held_keys.clear()
    connect_room("join")

func online_scene() -> void:
    ON["msg_t"] -= STEP
    var r = IN[0]
    var sub: String = ON["sub"]
    if sub == "menu":
        if r != null:
            ON["row"] = cursor_move(r, ON_MENU.size(), ON["row"])
        if ok(r):
            sfx("confirm")
            if ON["row"] == 0:
                connect_room("create")
            elif ON["row"] == 1:
                ON["sub"] = "join"; ON["code"] = ""; ON["msg"] = ""; start_code_typing()
            else:
                mode = "2p"; scene_name = "mode"; scene_t = 0.0
        elif back(r):
            sfx("back"); mode = "2p"; scene_name = "mode"; scene_t = 0.0
    elif sub == "join":
        # controllers: up/down picks a letter, attack adds it, roll erases
        if r != null:
            var n = CODE_CHARS.length()
            if r["pressed"]["up"]:
                ON["pend"] = (ON["pend"] + 1) % n; sfx("menu")
            if r["pressed"]["down"]:
                ON["pend"] = (ON["pend"] + n - 1) % n; sfx("menu")
            if r["pressed"]["atk"] or r["pressed"]["jump"]:
                if ON["code"].length() < 4:
                    ON["code"] += CODE_CHARS[ON["pend"]]; sfx("type")
                else:
                    try_join()
            if r["pressed"]["roll"]:
                if ON["code"].length() > 0:
                    ON["code"] = ON["code"].left(ON["code"].length() - 1); sfx("type")
                else:
                    text_hook = Callable(); ON["sub"] = "menu"; sfx("back")
            if r["pressed"]["start"] and ON["code"].length() == 4:
                try_join()
    elif sub == "connecting":
        if net.state == "open":
            if ON["want"] == "create":
                net.ctrl({"t": "create"})
            else:
                net.ctrl({"t": "join", "code": ON["code"]})
            ON["sub"] = "asking"
        if back(r):
            net.close(); ON["sub"] = "menu"; sfx("back")
    elif sub == "asking" or sub == "waiting" or sub == "ready_wait" or sub == "arena_wait":
        if back(r):
            sfx("back"); leave_room("")

func draw_online() -> void:
    box(hud, 0, 0, W, H, INK, 0.55)
    text("ONLINE", 160, 12, Color("#ffe27a"), 1, 2, Color("#8a3a10"))
    var sub: String = ON["sub"]
    var bob = int(scene_t * 4) % 2
    if sub == "menu":
        for i in range(ON_MENU.size()):
            var y = 48 + i * 30
            var on: bool = ON["row"] == i
            frame_box(hud, 80, y, 160, 24, Color("#3a1e2a") if on else Color("#1e1424"), GOLD if on else Color("#5a4a6a"))
            text(ON_MENU[i], 160, y + 8, Color("#ffe27a") if on else CREAM, 1)
            if on:
                text(">", 86 + bob, y + 8, GOLD); text("<", 228 - bob, y + 8, GOLD)
        small("CREATE A ROOM AND SEND THE CODE TO A FRIEND, OR JOIN THEIRS.", 160, 140, CREAM, 1)
        small("SERVER: " + NetConfig.RELAY_URL.to_upper(), 160, 164, DIM, 1)
    elif sub == "join":
        text("ENTER THE ROOM CODE", 160, 46, CREAM, 1)
        for i in range(4):
            var x = 112 + i * 26
            frame_box(hud, x, 66, 20, 26, Color("#1e1424"), GOLD if i == ON["code"].length() else Color("#5a4a6a"))
            var ch = ""
            if i < ON["code"].length():
                ch = ON["code"][i]
            elif i == ON["code"].length() and Input.get_connected_joypads().size() > 0:
                ch = CODE_CHARS[ON["pend"]] if bob else ""
            text(ch, x + 10, 72, Color("#ffe27a"), 1, 2)
        small("TYPE THE 4 CHARACTERS, THEN PRESS ENTER. ESC GOES BACK.", 160, 108, CREAM, 1)
        small("CONTROLLER: UP/DOWN PICKS, A OR X ADDS, B ERASES, START JOINS.", 160, 118, DIM, 1)
    elif sub == "connecting" or sub == "asking":
        text("CONNECTING" + ".".repeat(int(scene_t * 3) % 4), 160, 70, CREAM, 1)
        if scene_t > 4.0:
            small("A SLEEPING FREE SERVER CAN TAKE UP TO A MINUTE TO WAKE UP.", 160, 92, DIM, 1)
        small("ROLL / ESC CANCELS", 160, 164, DIM, 1)
    elif sub == "waiting":
        text("ROOM CODE", 160, 44, CREAM, 1)
        frame_box(hud, 106, 58, 108, 34, Color("#1e1424"), GOLD)
        text(ON["code"], 160, 64, Color("#ffe27a"), 1, 3, Color("#8a3a10"))
        small("SEND THIS CODE TO YOUR FRIEND. THEY PICK ONLINE - JOIN ROOM.", 160, 104, CREAM, 1)
        text("WAITING FOR A FRIEND" + ".".repeat(int(scene_t * 3) % 4), 160, 122, DIM, 1)
        small("ROLL / ESC CLOSES THE ROOM", 160, 164, DIM, 1)
    elif sub == "ready_wait":
        text("YOU ARE READY", 160, 60, Color("#9be3a4"), 1)
        text("WAITING FOR YOUR FRIEND" + ".".repeat(int(scene_t * 3) % 4), 160, 80, CREAM, 1)
        small("ROLL / ESC LEAVES THE ROOM", 160, 164, DIM, 1)
    elif sub == "arena_wait":
        text("BOTH WARRIORS ARE READY", 160, 60, Color("#9be3a4"), 1)
        text("THE HOST IS CHOOSING THE ARENA" + ".".repeat(int(scene_t * 3) % 4), 160, 80, CREAM, 1)
        small("ROLL / ESC LEAVES THE ROOM", 160, 164, DIM, 1)
    if ON["msg_t"] > 0 and ON["msg"] != "":
        small(ON["msg"], 160, 152, Color("#ff8a6a"), 1)

func online_fight(real: float) -> void:
    var host: bool = G["net_host"]
    var r = IN[0]
    var esc = esc_pressed or (r != null and r["pressed"]["start"])
    if esc and not G["show_results"]:
        G["net_menu"] = not G["net_menu"]; G["menu"] = 0; snd.play("back" if G["net_menu"] else "confirm")
    elif G["net_menu"] and not G["show_results"]:
        var c = match_menu(NET_MENU)
        if c == "RESUME":
            G["net_menu"] = false
        elif c == "LEAVE ROOM":
            leave_room("")
            return
    if host:
        if G["show_results"]:
            var c = match_menu(RESULTS_ON)
            if c == "REMATCH":
                var los = G["los"]
                var ar = G["arena"]
                net.ctrl({"t": "start", "los": los, "arena": ar})
                new_match(los, ar, "online")
                return
            elif c == "NEW WARRIORS":
                net.ctrl({"t": "forge"}); free_match(); start_online_forge()
                return
            elif c == "CHANGE ARENA":
                net.ctrl({"t": "arena"}); free_match(); scene_name = "arena"; scene_t = 0.0; MENU["arena"] = maxi(0, D.ARENA_ORDER.find(arena_key))
                return
            elif c == "LEAVE ROOM":
                leave_room("")
                return
            step_fx(real)
            for f in G["f"]:
                f.at += real
        else:
            simulate(real)
            if G == null:
                return
            G["shake"] = maxf(0.0, G["shake"] - real * 14)
            G["flash"] = G["flash"] - real
        net.data(make_snap())
    else:
        if G["show_results"]:
            if match_menu(GUEST_RESULTS) == "LEAVE ROOM":
                leave_room("")
                return
        var inp = neutral_input() if (G["net_menu"] or G["show_results"] or r == null) else to_fight(r)
        net.data({"i": [inp["mx"], inp["mz"], inp["atk_held"], inp["jump_p"], inp["atk_p"], inp["sup_p"], inp["roll_p"]]})
        for i in range(SNAPQ.size()):
            replay(SNAPQ[i].get("e", []))
            if i == SNAPQ.size() - 1:
                apply_snap(SNAPQ[i])
        SNAPQ.clear()
        step_fx(real)

func make_snap() -> Dictionary:
    var g = {}
    for k in GSYNC:
        g[k] = G[k]
    var fs: Array = []
    for f in G["f"]:
        var a: Array = []
        for k in FSYNC:
            a.append(f.get(k))
        a.append([f.atk["i"], f.atk["t"], f.atk["on"], f.atk["dur"]] if f.atk != null else null)
        fs.append(a)
    var sh: Array = []
    for s in G["shots"]:
        sh.append([s.id, s.fxn, s.el.get("glow", "#ffffff"), s.k, s.big, s.x, s.z, s.h, s.vx, s.el.get("dark", false)])
    var tr: Array = []
    for s in FXL:
        if is_instance_valid(s) and s.has_meta("tracked"):
            tr.append([s.get_meta("nid"), s.position, s.flip_h, s.stopping >= 0])
    var out = {"g": g, "f": fs, "s": sh, "x": tr, "e": OUTBOX}
    OUTBOX = []
    return out

func replay(evs: Array) -> void:
    replaying = true
    for e in evs:
        match str(e[0]):
            "fx":
                var s = fx(e[2], e[3], e[4], e[5])
                if s != null and e[5].get("tracked", false):
                    NFX[e[1]] = s
            "s":
                sfx(e[1])
            "d":
                decal(e[1], e[2], e[3], e[4], e[5])
            "m":
                mark(e[1], e[2], e[3], e[4], e[5])
            "if":
                impact_flash(e[1], e[2], e[3], e[4])
            "n":
                num(e[1], e[2], e[3], e[4])
            "l":
                flash_light(e[1], e[2], e[3], e[4], e[5], e[6])
            "k":
                snd.duck(e[1])
    replaying = false

func apply_snap(d: Dictionary) -> void:
    var g: Dictionary = d["g"]
    for k in g:
        G[k] = g[k]
    for i in range(2):
        var f: Fighter = G["f"][i]
        var a: Array = d["f"][i]
        for j in range(FSYNC.size()):
            f.set(FSYNC[j], a[j])
        var at_ = a[FSYNC.size()]
        if at_ == null:
            f.atk = null
        else:
            f.atk = {"i": at_[0], "t": at_[1], "on": at_[2], "dur": at_[3]}
    # projectiles
    var seen = {}
    for a in d["s"]:
        var id = a[0]
        seen[id] = true
        var s = NSHOT.get(id, null)
        if s == null:
            s = Shot.new()
            s.id = id; s.fxn = a[1]; s.k = a[3]; s.big = a[4]; s.vx = a[8]
            s.el = {"glow": a[2], "dark": a[9]}
            shot_visual(s)
            NSHOT[id] = s
        s.x = a[5]; s.z = a[6]; s.h = a[7]; s.vx = a[8]
        s.trail.append(Vector2(s.x, FLOOR + s.z * SY - s.h))
        if s.trail.size() > 7:
            s.trail.pop_front()
        _place_shot(s)
        s.fx.step(STEP)
    for id in NSHOT.keys():
        if not seen.has(id):
            NSHOT[id].node.queue_free()
            NSHOT.erase(id)
    G["shots"] = NSHOT.values()
    # effects that move or end on the host's say-so
    var live = {}
    for a in d["x"]:
        live[a[0]] = true
        var s = NFX.get(a[0], null)
        if s != null and is_instance_valid(s):
            s.position = a[1]
            s.flip_h = a[2]
            if a[3]:
                s.stop()
    for id in NFX.keys():
        var s = NFX[id]
        if not is_instance_valid(s):
            NFX.erase(id)
        elif not live.has(id):
            s.stop()
            NFX.erase(id)
