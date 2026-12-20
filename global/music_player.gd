extends Node
## Lecteur de musique global (autoload MusicPlayer).
##
## Chaque contexte (exploration, combat...) demande une playlist via play_playlist().
## Si la piste en cours fait déjà partie de la playlist demandée, elle continue sans
## redémarrer : changer de salle ne relance donc pas la musique. Quand une piste se
## termine, une autre piste de la playlist est tirée au hasard.

const FADE_IN_DURATION := 1.0
const FADE_OUT_DURATION := 0.5
const SILENT_DB := -40.0

@onready var _player: AudioStreamPlayer = $AudioStreamPlayer

var _playlist: Array[AudioStream] = []
var _tween: Tween
var _stopping := false


func _ready() -> void:
	_player.finished.connect(_play_next)


## Joue une playlist. Ne fait rien si une de ses pistes est déjà en cours de lecture.
func play_playlist(tracks: Array[AudioStream]) -> void:
	var valid_tracks: Array[AudioStream] = tracks.filter(func(track): return track != null)
	if valid_tracks.is_empty():
		return

	_playlist = valid_tracks
	if _player.playing and _player.stream in _playlist and not _stopping:
		return

	_play_next()


## Joue une seule piste en boucle (raccourci de play_playlist).
func play(audio: AudioStream, _single := true) -> void:
	if audio:
		play_playlist([audio])


func stop(fade := true) -> void:
	_playlist.clear()
	_kill_tween()
	_stopping = false
	if not _player.playing:
		return
	if not fade:
		_player.stop()
		return

	_stopping = true
	_tween = create_tween()
	_tween.tween_property(_player, "volume_db", SILENT_DB, FADE_OUT_DURATION)
	_tween.tween_callback(func():
		_player.stop()
		_stopping = false
	)


func _play_next() -> void:
	if _playlist.is_empty():
		return

	var candidates := _playlist.duplicate()
	# Éviter de rejouer deux fois de suite la même piste quand on a le choix
	if candidates.size() > 1 and _player.stream in candidates:
		candidates.erase(_player.stream)

	var next_track: AudioStream = candidates.pick_random()
	# Les pistes en boucle n'émettent jamais "finished" : on coupe la boucle
	# pour pouvoir passer à la suivante (une piste seule est relancée ici même)
	if "loop" in next_track:
		next_track.loop = false

	_kill_tween()
	_stopping = false
	_player.stream = next_track
	_player.volume_db = SILENT_DB
	_player.play()
	_tween = create_tween()
	_tween.tween_property(_player, "volume_db", 0.0, FADE_IN_DURATION)


func _kill_tween() -> void:
	if _tween and _tween.is_running():
		_tween.kill()
