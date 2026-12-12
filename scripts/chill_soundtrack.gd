extends RefCounted
# Original procedural instrumental arrangements. Render one track on demand,
# on a worker thread; no external music, network, or audio assets required.
const RATE := 22050
const TAU_F := 6.28318530718
const TITLES := ["After Hours","Quiet Server","Blue Lobby","Warmup Coffee","Low Ping","City Lights","Late Rotate","Cloud Nine AM","Empty Arena","Soft Reset","Night Practice","Pixel Rain","Slow Motion","Dust at Dawn","Velvet Keys","Focus Mode","Deep Lobby","Side Street","Last Train","Calm Before Clutch","Ocean Drive","Midnight Review","Silver Skyline","Next Morning"]
const BPMS := [84,92,98,78,108,102,88,96,80,112,94,82,90,100,76,106,116,86,92,104,110,78,96,88]
const PROGRESSIONS := [[0,5,3,7],[0,8,3,10],[0,3,8,5],[0,7,5,8],[0,10,5,3],[0,5,10,8]]
static func catalog() -> Array:
	var result := []
	for i in range(TITLES.size()):
		result.append({"title":TITLES[i],"genre":["Lo-fi / Chill","Esports lounge","Chill house","Ambient beats"][i%4],"bpm":BPMS[i],"path":"","original":i})
	return result

static func hz(note: float) -> float:
	return 440.0*pow(2.0,(note-69.0)/12.0)

static func render(index: int, stop_requested: Callable=Callable()) -> PackedByteArray:
	if stop_requested.is_valid() and bool(stop_requested.call()): return PackedByteArray()
	var bpm := float(BPMS[index])
	var beat := 60.0/bpm
	var total := 32.0*beat
	var style := index%4
	var frames := int(total*RATE)
	var bytes := PackedByteArray()
	bytes.resize(frames*4)
	var key := 45+(index*7)%12
	var prog: Array = PROGRESSIONS[index%PROGRESSIONS.size()]
	var rng := RandomNumberGenerator.new()
	rng.seed=82017+index*399
	var melody := []
	for i in range(32):
		melody.append([0,2,3,7,10,12,14][rng.randi_range(0,6)])
	# Cache each chord's frequencies before the sample loop.
	var frequencies := {}
	for offset in prog:
		var notes := PackedFloat64Array()
		for semitone in range(40): notes.append(TAU_F*hz(key+int(offset)+semitone))
		frequencies[int(offset)]=notes
	for n in range(frames):
		if n%512==0 and stop_requested.is_valid() and bool(stop_requested.call()): return PackedByteArray()
		var t := float(n)/RATE
		var b := t/beat
		var bar := int(b/4.0)
		var chord := int(prog[(bar/2)%4])
		var pos := fmod(b,4.0)
		var local := fmod(t,beat)
		var half := fmod(t,beat*0.5)
		var notes: PackedFloat64Array=frequencies[chord]
		var root := notes[0]
		var env := minf(1.0,pos*3.0)*minf(1.0,(4.0-pos)*2.0)
		var pad := 0.0
		for interval in [12,15,19,22]:
			var f := notes[interval]
			pad += sin(f*t+0.12*sin(t*0.7+interval))*(0.033 if style==3 else 0.026)
		pad *= env
		var bass := (sin(root*t)+0.16*sin(root*2.0*t))*0.115*exp(-local*3.8)*minf(1.0,local*100.0)
		var step := int(b*2.0)
		var tone := notes[24+int(melody[(step+index)%32])]
		var pluck := (sin(tone*half)+0.25*sin(tone*2.0*half))*exp(-half*11.0)*minf(1.0,half*150.0)*0.065
		if step%8 in [3,7] or bar%8==0: pluck*=0.15
		var kick := sin(TAU_F*(48.0*local+2.6*(1.0-exp(-local*40.0))))*exp(-local*19.0)*0.15
		if style==0 and int(b)%2==1: kick*=0.15
		if style==3: kick*=0.25
		if style==2: kick*=1.25
		var noise := rng.randf_range(-1.0,1.0)
		var hat := noise*exp(-half*65.0)*0.017
		var snare := noise*exp(-local*26.0)*0.044 if int(b)%4 in [1,3] else 0.0
		var fade := minf(1.0,t/0.04)*minf(1.0,(total-t)/0.04)
		var common := bass+kick+hat+snare
		var left := tanh((common+pad+pluck*(0.85+0.15*sin(t*0.8)))*fade)
		var right := tanh((common+pad*0.95+pluck*(0.85-0.15*sin(t*0.8)))*fade)
		bytes.encode_s16(n*4,int(left*32767.0))
		bytes.encode_s16(n*4+2,int(right*32767.0))
	# Assemble four phrases without recomputing the same musical theme.
	# Short fades and alternate stereo balance keep phrase joins click-free.
	var arrangement := PackedByteArray()
	for section in range(4): arrangement.append_array(bytes)
	var length := frames*4
	for i in range(RATE*2):
		if i%512==0 and stop_requested.is_valid() and bool(stop_requested.call()): return PackedByteArray()
		var gain := float(i)/(RATE*2)
		for channel in range(2):
			var first := i*4+channel*2
			var last := (length-1-i)*4+channel*2
			arrangement.encode_s16(first,int(arrangement.decode_s16(first)*gain))
			arrangement.encode_s16(last,int(arrangement.decode_s16(last)*gain))
	return arrangement

static func stream(data: PackedByteArray) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format=AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate=RATE
	wav.stereo=true
	wav.data=data
	return wav
