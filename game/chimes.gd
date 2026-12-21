extends Node

# Short bell tones generated once, shared by all of the feedback sounds.
const RATE=22050
var notes={}
var muted=false
var closing=false

func stop_for_exit():
	closing=true
	for player in get_children():
		if player is AudioStreamPlayer: player.stop()

func ding(pitches):
	if muted: return
	for pitch in pitches:
		if closing: return
		if not notes.has(pitch):
			var sample=AudioStreamWAV.new()
			sample.format=AudioStreamWAV.FORMAT_16_BITS
			sample.mix_rate=RATE
			var frames=PackedByteArray()
			frames.resize(RATE)
			for i in range(RATE>>1):
				var t=float(i)/RATE
				var phase=TAU*pitch*t
				var wave=sin(phase)+.22*sin(phase*2.01)+.07*sin(phase*3.04)
				var gain=minf(1.,t*95.)*exp(-10.*t)*(1.-2.*t)
				frames.encode_s16(i*2,int(wave*gain*3350.))
			sample.data=frames
			notes[pitch]=sample
		var player=AudioStreamPlayer.new()
		add_child(player)
		player.stream=notes[pitch]
		player.finished.connect(player.queue_free)
		player.play()
		await get_tree().create_timer(.115).timeout
