extends Node
class_name SoundManager

const MIX_RATE: int = 22050
const POOL_SIZE: int = 10

var muted: bool = false
var bgm_enabled: bool = true
var audio_clock: float = 0.0
var xp_chain_count: int = 0
var xp_chain_timer: float = 0.0

var samples: Dictionary = {}
var raw_pcm_cache: Dictionary = {}
var last_play_time: Dictionary = {}
var sfx_pool: Array[AudioStreamPlayer] = []
var pool_cursor: int = 0
var bgm_player: AudioStreamPlayer

var record_timeline: bool = false
var timeline_events: Array[Dictionary] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_synthesize_all_samples()
	_build_players()


func _process(delta: float) -> void:
	audio_clock += delta
	if xp_chain_timer > 0.0:
		xp_chain_timer = maxf(xp_chain_timer - delta, 0.0)
		if xp_chain_timer <= 0.0:
			xp_chain_count = 0


func set_muted(val: bool) -> void:
	muted = val
	if bgm_player != null:
		bgm_player.stream_paused = muted or not bgm_enabled


func toggle_mute() -> bool:
	set_muted(not muted)
	return muted


func start_bgm() -> void:
	if bgm_player == null:
		return
	if not bgm_player.playing:
		bgm_player.play()
	bgm_player.stream_paused = muted or not bgm_enabled


func stop_bgm() -> void:
	if bgm_player != null:
		bgm_player.stop()


func begin_timeline_recording() -> void:
	audio_clock = 0.0
	timeline_events.clear()
	record_timeline = true


func play_xp_pickup() -> void:
	xp_chain_count = mini(xp_chain_count + 1, 16)
	xp_chain_timer = 0.55
	var pitch := 0.94 + float(xp_chain_count) * 0.046
	play_sfx("xp_pickup", pitch, -5.5, 0.032)


func play_sfx(sfx_id: String, pitch: float = 1.0, volume_db: float = -4.0, min_interval: float = 0.035) -> void:
	if not samples.has(sfx_id):
		return
	var prev_t := float(last_play_time.get(sfx_id, -99.0))
	if audio_clock - prev_t < min_interval:
		return
	last_play_time[sfx_id] = audio_clock

	var clamped_pitch := clampf(pitch, 0.55, 2.15)
	if record_timeline and timeline_events.size() < 4500:
		timeline_events.append({
			"time": audio_clock,
			"id": sfx_id,
			"pitch": clamped_pitch,
			"gain": db_to_linear(volume_db),
		})

	if muted or DisplayServer.get_name() == "headless" or sfx_pool.is_empty():
		return

	var p := sfx_pool[pool_cursor]
	pool_cursor = (pool_cursor + 1) % sfx_pool.size()
	p.stream = samples[sfx_id]
	p.pitch_scale = clamped_pitch
	p.volume_db = volume_db
	p.play()


func _build_players() -> void:
	for _i in range(POOL_SIZE):
		var sp := AudioStreamPlayer.new()
		sp.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(sp)
		sfx_pool.append(sp)

	bgm_player = AudioStreamPlayer.new()
	bgm_player.process_mode = Node.PROCESS_MODE_ALWAYS
	bgm_player.stream = samples.get("bgm_loop")
	bgm_player.volume_db = -14.5
	add_child(bgm_player)


func _register_pcm(id: String, pcm_floats: PackedFloat32Array, loop: bool = false) -> void:
	raw_pcm_cache[id] = pcm_floats
	var byte_buf := PackedByteArray()
	byte_buf.resize(pcm_floats.size() * 2)
	for i in range(pcm_floats.size()):
		var s := clampi(int(round(pcm_floats[i] * 32767.0)), -32768, 32767)
		if s < 0:
			s += 65536
		byte_buf[i * 2] = s & 0xFF
		byte_buf[i * 2 + 1] = (s >> 8) & 0xFF

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	wav.data = byte_buf
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = pcm_floats.size()
	samples[id] = wav


func _synthesize_all_samples() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20270102

	# 1. Crisp Anmie Sword Slash (filtered noise whoosh + metallic blade ring)
	var n_slash := int(MIX_RATE * 0.13)
	var b_slash := PackedFloat32Array()
	b_slash.resize(n_slash)
	var lp := 0.0
	for i in range(n_slash):
		var t := float(i) / float(MIX_RATE)
		var env := pow(1.0 - float(i) / float(n_slash), 1.8) * minf(t * 95.0, 1.0)
		var wn := rng.randf_range(-1.0, 1.0)
		lp = lerpf(lp, wn, 0.38)
		var freq := lerpf(1320.0, 440.0, float(i) / float(n_slash))
		var ring := sin(TAU * freq * t) * 0.36 + sin(TAU * (freq * 2.42) * t) * 0.18
		b_slash[i] = clampf(((wn - lp * 0.55) * 0.58 + ring) * env * 0.62, -0.95, 0.95)
	_register_pcm("slash", b_slash)

	# 2. Heavy Crescent / Eclipse Slash
	var n_heavy := int(MIX_RATE * 0.28)
	var b_heavy := PackedFloat32Array()
	b_heavy.resize(n_heavy)
	lp = 0.0
	for i in range(n_heavy):
		var t := float(i) / float(MIX_RATE)
		var p := float(i) / float(n_heavy)
		var env := pow(1.0 - p, 1.35) * minf(t * 60.0, 1.0)
		var wn := rng.randf_range(-1.0, 1.0)
		lp = lerpf(lp, wn, 0.22)
		var sub := sin(TAU * lerpf(210.0, 68.0, p) * t) * 0.55
		var metal := sin(TAU * lerpf(920.0, 380.0, p) * t) * 0.28
		b_heavy[i] = clampf((sub + metal + lp * 0.48) * env * 0.72, -0.95, 0.95)
	_register_pcm("heavy_slash", b_heavy)

	# 3. Tight Hit Impact
	var n_hit := int(MIX_RATE * 0.075)
	var b_hit := PackedFloat32Array()
	b_hit.resize(n_hit)
	for i in range(n_hit):
		var t := float(i) / float(MIX_RATE)
		var p := float(i) / float(n_hit)
		var env := pow(1.0 - p, 2.2)
		var thud := sin(TAU * lerpf(240.0, 74.0, p) * t) * 0.68
		var snap := rng.randf_range(-1.0, 1.0) * pow(1.0 - p, 3.6) * 0.45
		b_hit[i] = clampf((thud + snap) * env * 0.64, -0.95, 0.95)
	_register_pcm("hit", b_hit)

	# 4. Enemy Kill Shatter Crunch
	var n_kill := int(MIX_RATE * 0.14)
	var b_kill := PackedFloat32Array()
	b_kill.resize(n_kill)
	for i in range(n_kill):
		var t := float(i) / float(MIX_RATE)
		var p := float(i) / float(n_kill)
		var env := pow(1.0 - p, 1.75)
		var pop := sin(TAU * lerpf(320.0, 88.0, p) * t) * 0.56
		var chime := sin(TAU * 1240.0 * t) * pow(1.0 - p, 2.8) * 0.25
		var crunch := rng.randf_range(-1.0, 1.0) * pow(1.0 - p, 2.4) * 0.42
		b_kill[i] = clampf((pop + chime + crunch) * env * 0.68, -0.95, 0.95)
	_register_pcm("kill", b_kill)

	# 5. Rising-Pitch XP Gem Chime
	var n_xp := int(MIX_RATE * 0.095)
	var b_xp := PackedFloat32Array()
	b_xp.resize(n_xp)
	for i in range(n_xp):
		var t := float(i) / float(MIX_RATE)
		var p := float(i) / float(n_xp)
		var env := pow(1.0 - p, 2.1) * minf(t * 160.0, 1.0)
		var tone := sin(TAU * 880.0 * t) * 0.62 + sin(TAU * 1760.0 * t) * 0.28
		b_xp[i] = clampf(tone * env * 0.54, -0.95, 0.95)
	_register_pcm("xp_pickup", b_xp)

	# 6. Snow-Step Dash Whoosh
	var n_dash := int(MIX_RATE * 0.15)
	var b_dash := PackedFloat32Array()
	b_dash.resize(n_dash)
	lp = 0.0
	for i in range(n_dash):
		var t := float(i) / float(MIX_RATE)
		var p := float(i) / float(n_dash)
		var env := sin(p * PI) * pow(1.0 - p * 0.55, 1.3)
		var wn := rng.randf_range(-1.0, 1.0)
		lp = lerpf(lp, wn, 0.28)
		var sweep := sin(TAU * lerpf(320.0, 760.0, p) * t) * 0.28
		b_dash[i] = clampf((lp * 0.72 + sweep) * env * 0.65, -0.95, 0.95)
	_register_pcm("dash", b_dash)

	# 7. Perfect Dodge Counter ("刹那见切!" Dual Katana/Greatsword Shing-Clang)
	var n_pd := int(MIX_RATE * 0.34)
	var b_pd := PackedFloat32Array()
	b_pd.resize(n_pd)
	for i in range(n_pd):
		var t := float(i) / float(MIX_RATE)
		var p := float(i) / float(n_pd)
		var env := pow(1.0 - p, 1.45) * minf(t * 220.0, 1.0)
		var ring := (
			sin(TAU * 1480.0 * t) * 0.44
			+ sin(TAU * 2218.0 * t) * 0.32
			+ sin(TAU * 3120.0 * t) * 0.18
			+ sin(TAU * lerpf(420.0, 140.0, p) * t) * 0.34
		)
		var burst := rng.randf_range(-1.0, 1.0) * pow(maxf(1.0 - p * 4.0, 0.0), 2.0) * 0.35
		b_pd[i] = clampf((ring + burst) * env * 0.76, -0.95, 0.95)
	_register_pcm("perfect_dodge", b_pd)

	# 8. Level-Up 3-Note Ascending Arpeggio (D5 - F5 - A5)
	var n_lv := int(MIX_RATE * 0.38)
	var b_lv := PackedFloat32Array()
	b_lv.resize(n_lv)
	var lv_notes := [587.33, 698.46, 880.0]
	for i in range(n_lv):
		var t := float(i) / float(MIX_RATE)
		var idx := mini(int(t / 0.11), 2)
		var local_t := t - float(idx) * 0.11
		var env := pow(maxf(1.0 - local_t / 0.24, 0.0), 1.5) * minf(local_t * 140.0, 1.0)
		var f := float(lv_notes[idx])
		var sig := sin(TAU * f * t) * 0.58 + sin(TAU * f * 2.0 * t) * 0.24
		b_lv[i] = clampf(sig * env * 0.62, -0.95, 0.95)
	_register_pcm("level_up", b_lv)

	# 9. Dual-Track Synergy Evolution Fanfare (D4 - A4 - D5 - F#5 Triumph Chord)
	var n_evo := int(MIX_RATE * 0.68)
	var b_evo := PackedFloat32Array()
	b_evo.resize(n_evo)
	var evo_notes := [293.66, 440.0, 587.33, 739.99, 1174.66]
	for i in range(n_evo):
		var t := float(i) / float(MIX_RATE)
		var p := float(i) / float(n_evo)
		var env := pow(1.0 - p, 1.15) * minf(t * 45.0, 1.0)
		var sum_s := 0.0
		for n_idx in range(evo_notes.size()):
			var entry_t := float(n_idx) * 0.055
			if t >= entry_t:
				var f := float(evo_notes[n_idx])
				sum_s += (sin(TAU * f * t) * 0.26 + sin(TAU * f * 2.0 * t) * 0.10)
		b_evo[i] = clampf(sum_s * env * 0.78, -0.95, 0.95)
	_register_pcm("evolution", b_evo)

	# 10. Relic Chest / Trial Shrine Reward Cascade
	var n_ch := int(MIX_RATE * 0.46)
	var b_ch := PackedFloat32Array()
	b_ch.resize(n_ch)
	var ch_notes := [523.25, 659.25, 783.99, 1046.50]
	for i in range(n_ch):
		var t := float(i) / float(MIX_RATE)
		var idx := mini(int(t / 0.085), 3)
		var local_t := t - float(idx) * 0.085
		var env := pow(maxf(1.0 - local_t / 0.26, 0.0), 1.35) * minf(local_t * 140.0, 1.0)
		var f := float(ch_notes[idx])
		b_ch[i] = clampf((sin(TAU * f * t) * 0.56 + sin(TAU * f * 1.5 * t) * 0.20) * env * 0.68, -0.95, 0.95)
	_register_pcm("chest", b_ch)

	# 11. Terrain Pillar Resonance Crystal Shockwave
	var n_res := int(MIX_RATE * 0.36)
	var b_res := PackedFloat32Array()
	b_res.resize(n_res)
	for i in range(n_res):
		var t := float(i) / float(MIX_RATE)
		var p := float(i) / float(n_res)
		var env := pow(1.0 - p, 1.4)
		var boom := sin(TAU * lerpf(165.0, 52.0, p) * t) * 0.55
		var crystal := (sin(TAU * 1046.5 * t) + sin(TAU * 1567.98 * t) * 0.7) * 0.24
		b_res[i] = clampf((boom + crystal) * env * 0.74, -0.95, 0.95)
	_register_pcm("resonance", b_res)

	# 12. Wave Surge / Boss Arrival War-Horn
	var n_warn := int(MIX_RATE * 0.52)
	var b_warn := PackedFloat32Array()
	b_warn.resize(n_warn)
	for i in range(n_warn):
		var t := float(i) / float(MIX_RATE)
		var p := float(i) / float(n_warn)
		var env := sin(minf(p * 3.2, 1.0) * PI * 0.5) * pow(1.0 - p * 0.7, 1.1)
		var f := 146.83 if p < 0.48 else 138.59
		var brass := sin(TAU * f * t) * 0.50 + sin(TAU * f * 2.0 * t) * 0.32 + sin(TAU * f * 3.0 * t) * 0.18
		b_warn[i] = clampf(brass * env * 0.68, -0.95, 0.95)
	_register_pcm("warning", b_warn)

	# 13. Player Hurt Visceral Impact
	var n_hurt := int(MIX_RATE * 0.20)
	var b_hurt := PackedFloat32Array()
	b_hurt.resize(n_hurt)
	for i in range(n_hurt):
		var t := float(i) / float(MIX_RATE)
		var p := float(i) / float(n_hurt)
		var env := pow(1.0 - p, 1.65)
		var low := sin(TAU * lerpf(135.0, 44.0, p) * t) * 0.72
		var grit := rng.randf_range(-1.0, 1.0) * pow(1.0 - p, 2.5) * 0.38
		b_hurt[i] = clampf((low + grit) * env * 0.78, -0.95, 0.95)
	_register_pcm("hurt", b_hurt)

	# 14. Seamless 6.4s Dark-Fantasy Driving Battle Pulse BGM (150 BPM, 16 beats = 6.40s)
	var bgm_dur := 6.40
	var n_bgm := int(MIX_RATE * bgm_dur)
	var b_bgm := PackedFloat32Array()
	b_bgm.resize(n_bgm)
	# D minor dark-fantasy progression: Dm -> Bb -> Gm -> A
	var bass_roots := [73.42, 58.27, 49.00, 55.00]
	var arp_steps := [
		293.66, 349.23, 440.00, 587.33, 440.00, 349.23, 523.25, 440.00,
		233.08, 293.66, 349.23, 466.16, 349.23, 293.66, 440.00, 349.23,
		196.00, 233.08, 293.66, 392.00, 293.66, 233.08, 349.23, 293.66,
		220.00, 277.18, 329.63, 440.00, 554.37, 440.00, 329.63, 277.18,
	]
	var step_dur := bgm_dur / 32.0 # 0.20s eighth-note pulse
	for i in range(n_bgm):
		var t := float(i) / float(MIX_RATE)
		var bar_idx := clampi(int(t / 1.60), 0, 3)
		var step_idx := clampi(int(t / step_dur), 0, 31)
		var step_t := fmod(t, step_dur)
		var beat_t := fmod(t, 0.40)

		# Driving dark pulse kick every quarter note (0.40s)
		var kick_env := pow(maxf(1.0 - beat_t / 0.14, 0.0), 2.4)
		var kick := sin(TAU * lerpf(118.0, 46.0, minf(beat_t / 0.14, 1.0)) * beat_t) * kick_env * 0.42

		# Off-beat subtle hi-hat tick
		var hat := 0.0
		if step_idx % 2 == 1 and step_t < 0.045:
			hat = rng.randf_range(-1.0, 1.0) * (1.0 - step_t / 0.045) * 0.10

		# Warm dark bass drone + eighth-note pulse
		var bf := float(bass_roots[bar_idx])
		var bass_env := pow(maxf(1.0 - step_t / step_dur, 0.0), 0.75)
		var bass := (sin(TAU * bf * t) * 0.30 + sin(TAU * bf * 2.0 * t) * 0.16) * bass_env

		# Wind-Fantasy style crystalline harp/synth arpeggio
		var af := float(arp_steps[step_idx])
		var arp_env := pow(maxf(1.0 - step_t / step_dur, 0.0), 1.65) * minf(step_t * 140.0, 1.0)
		var arp := (sin(TAU * af * t) * 0.20 + sin(TAU * af * 2.0 * t) * 0.08) * arp_env

		b_bgm[i] = clampf((kick + hat + bass + arp) * 0.65, -0.92, 0.92)
	_register_pcm("bgm_loop", b_bgm, true)


func export_timeline_wav(abs_path: String, total_seconds: float, bgm_gain: float = 0.24) -> bool:
	var total_samples := maxi(int(MIX_RATE * total_seconds), 1)
	var mix := PackedFloat32Array()
	mix.resize(total_samples)

	if raw_pcm_cache.has("bgm_loop") and bgm_gain > 0.0:
		var bgm_buf: PackedFloat32Array = raw_pcm_cache["bgm_loop"]
		var bgm_len := bgm_buf.size()
		if bgm_len > 0:
			for i in range(total_samples):
				mix[i] = bgm_buf[i % bgm_len] * bgm_gain

	for ev in timeline_events:
		var sid := String(ev.get("id", ""))
		if not raw_pcm_cache.has(sid):
			continue
		var src: PackedFloat32Array = raw_pcm_cache[sid]
		var src_len := src.size()
		var start_idx := int(float(ev.get("time", 0.0)) * float(MIX_RATE))
		var pitch := clampf(float(ev.get("pitch", 1.0)), 0.5, 2.2)
		var gain := clampf(float(ev.get("gain", 0.6)), 0.05, 1.2)
		var out_len := int(float(src_len) / pitch)
		for j in range(out_len):
			var dst_i := start_idx + j
			if dst_i < 0 or dst_i >= total_samples:
				break
			var src_pos := float(j) * pitch
			var s_i := mini(int(src_pos), src_len - 1)
			mix[dst_i] = clampf(mix[dst_i] + src[s_i] * gain * 0.72, -0.98, 0.98)

	# Write standard RIFF WAVE 16-bit mono PCM file
	var file := FileAccess.open(abs_path, FileAccess.WRITE)
	if file == null:
		return false
	var data_bytes := total_samples * 2
	file.store_buffer("RIFF".to_ascii_buffer())
	file.store_32(36 + data_bytes)
	file.store_buffer("WAVE".to_ascii_buffer())
	file.store_buffer("fmt ".to_ascii_buffer())
	file.store_32(16) # PCM chunk size
	file.store_16(1)  # AudioFormat = 1 (PCM)
	file.store_16(1)  # NumChannels = 1 (Mono)
	file.store_32(MIX_RATE)
	file.store_32(MIX_RATE * 2) # ByteRate
	file.store_16(2)  # BlockAlign
	file.store_16(16) # BitsPerSample
	file.store_buffer("data".to_ascii_buffer())
	file.store_32(data_bytes)

	var pcm_bytes := PackedByteArray()
	pcm_bytes.resize(data_bytes)
	for i in range(total_samples):
		var v := clampi(int(round(mix[i] * 32767.0)), -32768, 32767)
		if v < 0:
			v += 65536
		pcm_bytes[i * 2] = v & 0xFF
		pcm_bytes[i * 2 + 1] = (v >> 8) & 0xFF
	file.store_buffer(pcm_bytes)
	file.close()
	return true
