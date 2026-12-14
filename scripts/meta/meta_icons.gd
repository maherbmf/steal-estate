# Pictures for the record and wardrobe screens: which mark belongs to which item. Preload by path.
extends RefCounted

const Art := preload("res://scripts/art/card_icons.gd")
const Profile := preload("res://scripts/meta/profile.gd")


static func shape(name: String, color: Color = Tokens.INK) -> Texture2D:
	return Art.icon(name, color)


## The picture of an item: its own mark, or its slot's.
static func cosmetic(id: String) -> Texture2D:
	return Art.icon(id if Art.has(id) else str(Profile.cosmetics()[id]["slot"]))


static func achievement(id: String, got: bool = true) -> Texture2D:
	var mark: String = "star"
	for entry: Dictionary in Profile.achievements():
		if entry["id"] == id:
			mark = str(entry["icon"])
	return Art.medal(mark) if got else Art.medal(mark, Color(Tokens.INK.lerp(Tokens.PAPER, 0.72)))
