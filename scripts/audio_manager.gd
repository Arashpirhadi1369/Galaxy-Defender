extends Node
## Offline game sound: original generated sound effects and looping ambient soundtrack.
const SOUNDS = {
    "shot": preload("res://assets/audio/shot.wav"),
    "laser": preload("res://assets/audio/laser.wav"),
    "missile": preload("res://assets/audio/missile.wav"),
    "hit": preload("res://assets/audio/hit.wav"),
    "hurt": preload("res://assets/audio/hurt.wav"),
    "pickup": preload("res://assets/audio/pickup.wav"),
    "explode": preload("res://assets/audio/explode.wav"),
    "boss_warning": preload("res://assets/audio/boss_warning.wav"),
    "ui": preload("res://assets/audio/ui.wav"),
    "victory": preload("res://assets/audio/victory.wav")
}
const THEME = preload("res://assets/audio/theme.ogg")
const CHANNELS = 12
var music: AudioStreamPlayer
var players: Array[AudioStreamPlayer] = []
var next_player: int = 0
var music_enabled: bool = true
var effects_enabled: bool = true
var volume: float = 0.7
var last_shot_sound: float = 0.0

func _ready() -> void:
    music = AudioStreamPlayer.new()
    music.stream = THEME
    music.volume_db = -17.0
    music.process_mode = Node.PROCESS_MODE_ALWAYS
    add_child(music)
    for i in range(CHANNELS):
        var player := AudioStreamPlayer.new()
        player.process_mode = Node.PROCESS_MODE_ALWAYS
        add_child(player)
        players.append(player)
    # Ogg streams are looped; a completed loop restarts cleanly if importer changes.
    music.finished.connect(func():
        if music_enabled:
            music.play()
    )
    _apply_mix()

func configure(data: Dictionary) -> void:
    music_enabled = bool(data.get("music_enabled", true))
    effects_enabled = bool(data.get("sfx_enabled", true))
    volume = clampf(float(data.get("audio_volume", 0.70)), 0.0, 1.0)
    _apply_mix()
    if music_enabled and not music.playing:
        music.play()
    elif not music_enabled and music.playing:
        music.stop()

func suspend_audio() -> void:
    # Do not keep music playing while Android is in the background.
    if is_instance_valid(music) and music.playing:
        music.stop()
    for channel in players:
        channel.stop()

func resume_audio() -> void:
    if is_instance_valid(music) and music_enabled and not music.playing:
        music.play()

func _apply_mix() -> void:
    if not is_instance_valid(music):
        return
    music.volume_db = linear_to_db(maxf(.001, volume * .36))
    for player in players:
        player.volume_db = linear_to_db(maxf(.001, volume * .62))

func play_sfx(key: String) -> void:
    if not effects_enabled or not SOUNDS.has(key) or volume < .01:
        return
    if key == "shot":
        var now: float = Time.get_ticks_msec() * .001
        if now - last_shot_sound < .12:
            return
        last_shot_sound = now
    var player: AudioStreamPlayer = players[next_player]
    next_player = (next_player + 1) % players.size()
    player.stop()
    player.stream = SOUNDS[key]
    player.play()
