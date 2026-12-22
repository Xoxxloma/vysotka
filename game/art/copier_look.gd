## The copier (tier 3's support, §8ям.7: copies the nearest enemy) on her own model. Her attack is
## Copier_Scan: the arms rise and the stylus passes before her over `copier/scan`; windup() raises
## them to the scan's end and holds, strike() brings them back.
class_name CopierLook
extends Tier3Look

const SCAN_CLIP := "Copier_Scan"
const SCAN_SEC := 1.2


func _run_path() -> String:
	return RUN_WARDEN


func _own_attack() -> String:
	return SCAN_CLIP


func _hit_at(clip: Animation) -> float:
	return minf(SCAN_SEC, clip.length) if clip != null else 0.0
