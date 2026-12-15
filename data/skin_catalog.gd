class_name SkinCatalog
extends RefCounted
## Static catalog of full-character skins. Each skin is a set of the
## 6 pose slices in assets/skins/<skin_id>/<pose>.png (produced by
## tools/slice_skins.gd from assets/source/skins/<skin_id>.png); the
## "default" skin is the original witch in assets/char/. Prices are
## paid in stars (GameSettings.total_stars). A skin may override
## per-pose placement data (wand tip / feet height / body center,
## fractions of the pose crop) when its sheet is framed differently
## from the original character sheet; missing entries fall back to
## the defaults in CharacterActor.POSE_META.

const POSE_NAMES := ["idle", "point", "reach", "cast", "celebrate", "confused"]
# Default pose placement (fractions of the trimmed pose crop): wand
# tip, feet height, body-center x. Tuned on the original sheet;
# skins whose sheets are framed differently override per pose.
const DEFAULT_POSE_META := {
	"idle": {"tip": Vector2(0.82, 0.40), "feet": 0.94, "center": 0.50},
	"point": {"tip": Vector2(0.18, 0.45), "feet": 0.94, "center": 0.62},
	"reach": {"tip": Vector2(0.87, 0.40), "feet": 0.94, "center": 0.42},
	"cast": {"tip": Vector2(0.60, 0.48), "feet": 0.92, "center": 0.28},
	"celebrate": {"tip": Vector2(0.22, 0.18), "feet": 0.80, "center": 0.52},
	"confused": {"tip": Vector2(0.83, 0.88), "feet": 0.94, "center": 0.50},
}
const SKIN_ORDER := [
	"default", "skin_pink", "skin_bunny", "skin_panda", "skin_white",
	"skin_red", "skin_kebaya", "skin_black", "skin_punk", "skin_mage",
	"skin_fairy", "skin_pelangi", "skin_princess",
]

const SKINS := {
	"default": {"name": "Baju Penyihir", "price": 0},
	"skin_pink": {"name": "Gaun Pink", "price": 15},
	"skin_bunny": {"name": "Onesie Kelinci", "price": 20},
	"skin_panda": {"name": "Onesie Panda", "price": 20},
	"skin_white": {"name": "Gaun Putih", "price": 20},
	"skin_red": {"name": "Gaun Merah", "price": 20},
	"skin_kebaya": {"name": "Kebaya Pink", "price": 20},
	"skin_black": {"name": "Gaun Hitam", "price": 25},
	"skin_punk": {"name": "Gaya Punk", "price": 25},
	"skin_mage": {"name": "Jubah Biru", "price": 25},
	"skin_fairy": {"name": "Gaun Peri", "price": 30},
	"skin_pelangi": {"name": "Gaun Pelangi", "price": 35},
	"skin_princess": {"name": "Gaun Putri Pink", "price": 35},
}


static func has_skin(id: String) -> bool:
	return SKINS.has(id)


static func name_of(id: String) -> String:
	var it: Dictionary = SKINS.get(id, {})
	return str(it.get("name", id))


static func price_of(id: String) -> int:
	var it: Dictionary = SKINS.get(id, {})
	return int(it.get("price", 0))


static func pose_path(skin_id: String, pose: String) -> String:
	if skin_id == "default":
		return "res://assets/char/%s.png" % pose
	return "res://assets/skins/%s/%s.png" % [skin_id, pose]


static func pose_override(skin_id: String, pose: String) -> Dictionary:
	var it: Dictionary = SKINS.get(skin_id, {})
	var poses: Dictionary = it.get("poses", {})
	return poses.get(pose, {})
