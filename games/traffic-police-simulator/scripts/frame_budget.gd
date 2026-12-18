extends RefCounted
# A session-only Android graphics budget. Never changes physics, traffic,
# collision or saved settings. A manual quality choice resets the budget.
const FPS:=[30,45,60]
var limit:=2
var elapsed:=0.0
var frames:=0
var slow_frames:=0
var slow_windows:=0
var changes:=0

# Start Android at the conservative graphics profile. User selection can still
# reset the session cap, and the saved preference is never overwritten.
func start_mobile() -> void:
	limit=0
	reset_window()

func reset_window() -> void:
	elapsed=0.0
	frames=0
	slow_frames=0
	slow_windows=0

func reset() -> void:
	limit=2
	reset_window()

func observe(frame_seconds: float,preferred: int) -> bool:
	var effective:=mini(clampi(preferred,0,2),limit)
	if effective==0 or frame_seconds<=0.0:
		return false
	# A single hitch or app interruption cannot lower a profile by itself.
	elapsed+=minf(frame_seconds,0.25)
	frames+=1
	if frame_seconds>1.5/float(FPS[effective]):
		slow_frames+=1
	if elapsed<2.0:
		return false
	var overloaded:=float(frames)/elapsed<float(FPS[effective])*0.76 or float(slow_frames)/float(frames)>0.35
	slow_windows=slow_windows+1 if overloaded else 0
	elapsed=0.0
	frames=0
	slow_frames=0
	if slow_windows<2:
		return false
	limit=effective-1
	changes+=1
	reset_window()
	return true
