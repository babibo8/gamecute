extends RefCounted

# Bounds follow the alpha silhouettes, with three pixels for the mip fringe.
const SUITES=preload("res://assets/loft/furnish.png")
const WALL=preload("res://assets/loft/shell.png")
const PROPS=preload("res://assets/loft/props.png")
const GABLE=preload("res://assets/loft/crown.png")
const CROWN=[Rect2(21,29,1494,449),Rect2(31,537,1476,439)]
const SETS=[
	[Rect2(13,12,410,397),Rect2(438,81,383,311),Rect2(870,2,342,407)],
	[Rect2(10,431,419,373),Rect2(445,432,369,353),Rect2(847,413,387,391)],
	[Rect2(7,834,427,405),Rect2(445,851,373,369),Rect2(856,809,361,431)]]
const EXTRAS={3:Rect2(890,40,324,348),5:Rect2(51,65,336,325),6:Rect2(434,9,388,386),
	7:Rect2(65,448,285,357),10:Rect2(430,450,389,353)}
const HILL=Rect2(12,895,394,264)
const BRIDGE=Rect2(416,900,413,291)
const REEDS=Rect2(838,881,404,282)

static func crop(slot,style,owner):
	# A table's contents determine its interaction. Changing wallpaper
	# must not replace a telescope with a cake.
	if slot<3: return SETS[owner if slot==1 else style][slot]
	return EXTRAS[slot]

static func resize(sprite,rect,dimensions):
	sprite.region_rect=rect
	sprite.scale=Vector3(dimensions.x/rect.size.x,dimensions.y/rect.size.y,1.)

static func cutout(parent,texture,rect,dimensions,at):
	var art=Sprite3D.new()
	art.pixel_size=1.
	art.texture=texture
	art.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	art.region_enabled=true
	art.alpha_cut=SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	art.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	resize(art,rect,dimensions)
	art.position=at
	parent.add_child(art)
	return art
