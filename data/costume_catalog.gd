class_name CostumeCatalog
extends RefCounted
## Static catalog of wearable costumes: hats, outfits, and shoes.
## Each purchasable item has 6 pose slices in assets/costumes/
## (<id>_<pose>.png, produced by tools/slice_costumes.gd) matching the
## character poses. Prices are paid in stars (GameSettings.total_stars).
##
## Layer placement math (shared by CharacterActor and the preview
## tool): a costume texture is scaled so its width equals
## width_frac * pose_width, then its anchor point (fraction of the
## texture) is placed on the slot point (fraction of the pose crop)
## plus the optional per-item offset (fraction of pose size).

const POSE_NAMES := ["idle", "point", "reach", "cast", "celebrate", "confused"]
const SLOT_ORDER := ["hat", "body", "shoes"]
const FREE_ITEMS := ["hat_none", "witch_hat", "body_none", "red_shoes"]

const ITEMS := {
	"hat_none": {"name": "Tanpa Topi", "slot": "hat", "price": 0},
	"witch_hat": {"name": "Topi Penyihir", "slot": "hat", "price": 0, "wfrac": 0.66},
	"pink_bow": {"name": "Pita Pink", "slot": "hat", "price": 10, "wfrac": 0.45},
	"bunny_ears": {"name": "Telinga Kelinci", "slot": "hat", "price": 12, "wfrac": 0.45, "off": Vector2(0, 0.03)},
	"bear_ears": {"name": "Bando Beruang", "slot": "hat", "price": 12, "wfrac": 0.50},
	"chef_hat": {"name": "Topi Koki", "slot": "hat", "price": 15, "wfrac": 0.60},
	"safari_hat": {"name": "Topi Safari", "slot": "hat", "price": 15, "wfrac": 0.68},
	"crown": {"name": "Mahkota Emas", "slot": "hat", "price": 20, "wfrac": 0.44},
	"astro_helmet": {"name": "Helm Astronot", "slot": "hat", "price": 25, "wfrac": 0.52, "anchor": Vector2(0.5, 0.6)},
	"body_none": {"name": "Baju Penyihir", "slot": "body", "price": 0},
	"pink_dress": {"name": "Gaun Pink", "slot": "body", "price": 12},
	"yellow_overall": {"name": "Overall Kuning", "slot": "body", "price": 12},
	"sailor_dress": {"name": "Gaun Pelaut", "slot": "body", "price": 15},
	"safari_outfit": {"name": "Baju Safari", "slot": "body", "price": 15},
	"karate_gi": {"name": "Baju Karate", "slot": "body", "price": 15},
	"sun_dress": {"name": "Gaun Matahari", "slot": "body", "price": 15},
	"denim_overall": {"name": "Overall Denim", "slot": "body", "price": 15},
	"hoodie": {"name": "Hoodie Ungu", "slot": "body", "price": 15},
	"sailor_uniform": {"name": "Seragam Pelaut", "slot": "body", "price": 15},
	"batik_shirt": {"name": "Kemeja Batik", "slot": "body", "price": 18},
	"maid_dress": {"name": "Gaun Maid", "slot": "body", "price": 18},
	"kebaya": {"name": "Kebaya Pink", "slot": "body", "price": 18},
	"mage_robe": {"name": "Jubah Biru", "slot": "body", "price": 22},
	"fairy_dress": {"name": "Gaun Peri", "slot": "body", "price": 25},
	"star_dress": {"name": "Gaun Bintang", "slot": "body", "price": 25},
	"frog_costume": {"name": "Kostum Katak", "slot": "body", "price": 25},
	"knight_armor": {"name": "Armor Ksatria", "slot": "body", "price": 25},
	"astro_suit": {"name": "Baju Astronot", "slot": "body", "price": 30},
	"red_shoes": {"name": "Sepatu Merah", "slot": "shoes", "price": 0},
	"frog_boots": {"name": "Sepatu Katak", "slot": "shoes", "price": 10},
	"purple_boots": {"name": "Sepatu Ungu", "slot": "shoes", "price": 12},
	"astro_boots": {"name": "Sepatu Astronot", "slot": "shoes", "price": 15},
}

# Default layer width as a fraction of the pose crop width.
const SLOT_WIDTH_FRAC := {"hat": 0.92, "body": 0.82, "shoes": 0.62}
# Point inside the layer texture (fraction) pinned to the slot point.
const SLOT_ANCHOR := {
	"hat": Vector2(0.5, 0.95),
	"body": Vector2(0.5, 0.5),
	"shoes": Vector2(0.5, 0.55),
}
# Where each slot sits on the pose crop (fraction of crop w/h).
const POSE_POINTS := {
	"idle": {"hat": Vector2(0.47, 0.16), "body": Vector2(0.50, 0.55), "shoes": Vector2(0.50, 0.90)},
	"point": {"hat": Vector2(0.60, 0.16), "body": Vector2(0.62, 0.55), "shoes": Vector2(0.60, 0.90)},
	"reach": {"hat": Vector2(0.40, 0.16), "body": Vector2(0.42, 0.55), "shoes": Vector2(0.43, 0.90)},
	"cast": {"hat": Vector2(0.30, 0.18), "body": Vector2(0.30, 0.52), "shoes": Vector2(0.33, 0.88)},
	"celebrate": {"hat": Vector2(0.52, 0.12), "body": Vector2(0.52, 0.48), "shoes": Vector2(0.52, 0.82)},
	"confused": {"hat": Vector2(0.50, 0.17), "body": Vector2(0.50, 0.55), "shoes": Vector2(0.50, 0.92)},
}
# Pose crops have different widths (cast includes the magic beam,
# point/reach stretch sideways), while the character's torso is the
# same size in every pose. Layer widths are computed from the pose
# width times this factor so outfits keep the correct size per pose.
const POSE_WSCALE := {
	"idle": 1.0,
	"point": 0.82,
	"reach": 0.80,
	"cast": 0.62,
	"celebrate": 1.05,
	"confused": 0.95,
}


static func has_item(id: String) -> bool:
	return ITEMS.has(id)


static func name_of(id: String) -> String:
	var it: Dictionary = ITEMS.get(id, {})
	return str(it.get("name", id))


static func slot_of(id: String) -> String:
	var it: Dictionary = ITEMS.get(id, {})
	return str(it.get("slot", ""))


static func price_of(id: String) -> int:
	var it: Dictionary = ITEMS.get(id, {})
	return int(it.get("price", 0))


static func is_free(id: String) -> bool:
	return FREE_ITEMS.has(id)


static func item_ids_for_slot(slot: String) -> Array:
	var out: Array = []
	for id in ITEMS:
		if slot_of(id) == slot:
			out.append(id)
	return out


static func width_frac_of(id: String) -> float:
	var it: Dictionary = ITEMS.get(id, {})
	var slot := slot_of(id)
	return float(it.get("wfrac", SLOT_WIDTH_FRAC.get(slot, 0.8)))


static func scale_mult_of(id: String) -> float:
	var it: Dictionary = ITEMS.get(id, {})
	return float(it.get("smult", 1.0))


static func offset_of(id: String) -> Vector2:
	var it: Dictionary = ITEMS.get(id, {})
	return it.get("off", Vector2.ZERO)


static func texture_path(id: String, pose: String) -> String:
	if id == "hat_none" or id == "body_none":
		return ""
	return "res://assets/costumes/%s_%s.png" % [id, pose]


static func slot_point(pose: String, slot: String) -> Vector2:
	var per_pose: Dictionary = POSE_POINTS.get(pose, POSE_POINTS["idle"])
	return per_pose.get(slot, Vector2(0.5, 0.5))


static func slot_anchor(slot: String) -> Vector2:
	return SLOT_ANCHOR.get(slot, Vector2(0.5, 0.5))


static func anchor_of(id: String) -> Vector2:
	var it: Dictionary = ITEMS.get(id, {})
	var a: Vector2 = it.get("anchor", SLOT_ANCHOR.get(slot_of(id), Vector2(0.5, 0.5)))
	return a


static func pose_wscale(pose: String) -> float:
	return float(POSE_WSCALE.get(pose, 1.0))
