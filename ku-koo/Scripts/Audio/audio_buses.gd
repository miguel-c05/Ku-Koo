class_name AudioBuses
## Shared effect buses, made the first time something asks for them.
##   Muffled: through a wall (low-pass).
##   Far: far away across the town, with an echo (low-pass + reverb).


static func muffled() -> StringName:
	if AudioServer.get_bus_index(&"Muffled") == -1:
		var idx := _add(&"Muffled", -5.0)
		var lowpass := AudioEffectLowPassFilter.new()
		lowpass.cutoff_hz = 800.0
		AudioServer.add_bus_effect(idx, lowpass)
	return &"Muffled"


static func far() -> StringName:
	if AudioServer.get_bus_index(&"Far") == -1:
		var idx := _add(&"Far", -8.0)
		var lowpass := AudioEffectLowPassFilter.new()
		lowpass.cutoff_hz = 420.0
		AudioServer.add_bus_effect(idx, lowpass)
		var reverb := AudioEffectReverb.new()
		reverb.room_size = 0.55
		reverb.damping = 0.7
		reverb.predelay_msec = 90.0
		reverb.wet = 0.2
		reverb.dry = 0.85
		AudioServer.add_bus_effect(idx, reverb)
	return &"Far"


static func _add(bus_name: StringName, volume_db: float) -> int:
	AudioServer.add_bus()
	var idx := AudioServer.bus_count - 1
	AudioServer.set_bus_name(idx, bus_name)
	AudioServer.set_bus_send(idx, &"Master")
	AudioServer.set_bus_volume_db(idx, volume_db)
	return idx
