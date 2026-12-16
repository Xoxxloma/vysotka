## Task 71: the copier (tier 3's support; design.md §8ям, п. 7: every few seconds
## she copies the nearest enemy) on her own model (assets/characters/copier: the
## copier pack on her back, six cables, the stylus). Her attack is the model's
## Copier_Scan: the arms rise and the stylus passes before her for 1.2 s (the
## copy's `copier/scan`), back to the start by 2.4 s; windup() raises them up to
## the scan's end and holds, strike() brings them back.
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
