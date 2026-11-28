# Sound effects and the Bhupali music loop, from the synthesized WAV files.
extends Node

const NAMES = ["punch", "heavy", "swing", "arrow", "bigarrow", "charged", "jump", "land", "roll", "super", "ko", "bell", "beep", "go", "thunder", "fire", "quake", "holy", "grow", "zap", "rock", "splash", "wind", "blast", "summon", "boom", "wave", "shield", "tornado", "dark", "type", "inhale", "menu", "confirm", "back", "win"]
var streams := {}
var pool: Array[AudioStreamPlayer] = []
var music: AudioStreamPlayer
var on := true
var music_on := false
const MUSIC_DB := -2.0

func _ready() -> void:
    for n in NAMES:
        var s = load("res://assets/sfx/%s.wav" % n)
        if s:
            streams[n] = s
    for i in range(14):
        var p = AudioStreamPlayer.new()
        add_child(p)
        pool.append(p)
    music = AudioStreamPlayer.new()
    add_child(music)
    var m = load("res://assets/sfx/music.wav")
    if m is AudioStreamWAV:
        m.loop_mode = AudioStreamWAV.LOOP_FORWARD
        m.loop_begin = 0
        m.loop_end = int(m.get_length() * m.mix_rate)
    music.stream = m
    music.volume_db = MUSIC_DB

func play(n: String) -> void:
    if not on or not streams.has(n):
        return
    var best: AudioStreamPlayer = pool[0]
    var best_pos = -1.0
    for p in pool:
        if not p.playing:
            best = p
            break
        if p.get_playback_position() > best_pos:
            best_pos = p.get_playback_position()
            best = p
    best.stream = streams[n]
    best.play()

func set_music(v: bool) -> void:
    music_on = v
    if v and on and not music.playing:
        music.play()
    if not v:
        music.stop()

func toggle() -> bool:
    on = not on
    if not on:
        music.stop()
        for p in pool:
            p.stop()
    elif music_on:
        music.play()
    return on

func duck(sec: float) -> void:
    var tw = create_tween()
    music.volume_db = -24.0
    tw.tween_property(music, "volume_db", MUSIC_DB, sec + 0.4)
