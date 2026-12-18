extends RefCounted
# Session-only Adaptive graphics cap. Manual is the default; Ultra Low is
# exclusively a manual preset and is deliberately outside this limiter.
const FPS:=[30,45,60]
var enabled:=false
var min_quality:=0
var limit:=2
var elapsed:=0.0
var frames:=0
var slow_frames:=0
var slow_windows:=0
var changes:=0

func configure(auto_enabled: bool,floor_quality: int) -> void:
	enabled=auto_enabled
	min_quality=clampi(floor_quality,0,1)
	reset()

func reset_window() -> void:
	elapsed=0.0
	frames=0
	slow_frames=0
	slow_windows=0

func reset() -> void:
	limit=2
	reset_window()

func observe(frame_seconds: float) -> bool:
	if not enabled or limit<=min_quality or frame_seconds<=0.0:
		return false
	# A single hitch or app interruption cannot lower a profile by itself.
	elapsed+=minf(frame_seconds,0.25)
	frames+=1
	if frame_seconds>1.5/float(FPS[limit]):
		slow_frames+=1
	if elapsed<2.0:
		return false
	var overloaded:=float(frames)/elapsed<float(FPS[limit])*0.76 or float(slow_frames)/float(frames)>0.35
	slow_windows=slow_windows+1 if overloaded else 0
	elapsed=0.0
	frames=0
	slow_frames=0
	if slow_windows<2:
		return false
	limit=maxi(min_quality,limit-1)
	changes+=1
	reset_window()
	return true
