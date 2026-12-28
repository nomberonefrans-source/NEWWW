extends Node
## --fixed-fps bypasses the regular frame limiter. On very fast, headless loops
## Jolt's worker queue can fill before the scheduler reclaims jobs. Yield between
## rendered frames without changing the number or dt of the physics steps.

func _process(_delta: float) -> void:
	if DisplayServer.get_name() == "headless":
		OS.delay_usec(1200)
