extends RefCounted

# Interleaved takes in one PCM asset; no per-frame DSP and no effects on
# the music or interface. Each 300 ms slice contains exactly one contact.
const BANK: AudioStreamWAV = preload("res://assets/foley/steps/sole.wav")
const FRAMES := 4800
const FLOORS := ["grit","deck","plate","slush","snow","stone","sand"]
const ORDER := [0,2,1,3,1,0,3,2,0,1,2,3]
var cache := {}

func take(floor_name:String, room:int, n:int) -> AudioStreamWAV:
	var profile := FLOORS.find(floor_name)
	if room>0 and floor_name in ["deck","plate"]:
		profile = FLOORS.size()+2*(room-1)+int(floor_name=="plate")
	var slot := profile*4+int(ORDER[n%ORDER.size()])
	if not cache.has(slot):
		var stream := AudioStreamWAV.new()
		stream.format = AudioStreamWAV.FORMAT_16_BITS
		stream.mix_rate = BANK.mix_rate
		stream.data = BANK.data.slice(slot*FRAMES*2,(slot+1)*FRAMES*2)
		cache[slot] = stream
	return cache[slot]
