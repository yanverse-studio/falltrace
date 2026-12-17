## Static asset loader. Every .ride is part of the signed game pack, never user data.
extends RefCounted
var meshes := {}
var data := {}
var arrays := {}
var scene_groups := {}

# All data files are shipped inside the project. FTZ3 wraps the original FTR2
# byte stream. decode_var ignores encoded objects; geometry is packed arrays only.
class Reader:
	var data: PackedByteArray
	var cursor := 0
	func _init(path: String):
		data = FileAccess.get_file_as_bytes(path)
		if data.slice(0,4).get_string_from_ascii() == 'FTZ3':
			var length := data.decode_u32(4)
			assert(length > 0 and length < 67108864)
			data = data.slice(8).decompress(length, FileAccess.COMPRESSION_ZSTD)
	func get_32() -> int:
		var n := data.decode_u32(cursor)
		cursor += 4
		return n
	func get_buffer(length: int) -> PackedByteArray:
		cursor += length
		return data.slice(cursor-length,cursor)
	func get_var() -> Variant:
		var length := get_32()
		cursor += length
		return data.decode_var(cursor-length,false)

func read_pack(file_name: String, materials: Dictionary, world: Node3D = null) -> void:
	var f := Reader.new('res://meshes/'+file_name+'.ride')
	var magic := f.get_buffer(4).get_string_from_ascii()
	assert(magic == "FTR2")
	var meta: Dictionary = JSON.parse_string(f.get_buffer(f.get_32()).get_string_from_utf8())
	data = meta.data
	for key in meta.meshes:
		var mesh := ArrayMesh.new()
		for surface in meta.meshes[key]:
			var a := []
			a.resize(Mesh.ARRAY_MAX)
			a[Mesh.ARRAY_VERTEX] = f.get_var()
			a[Mesh.ARRAY_NORMAL] = f.get_var()
			a[Mesh.ARRAY_TEX_UV] = f.get_var()
			a[Mesh.ARRAY_COLOR] = f.get_var()
			if surface[1]:
				a[Mesh.ARRAY_TEX_UV2] = f.get_var()
			a[Mesh.ARRAY_INDEX] = f.get_buffer(f.get_32()).to_int32_array()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
			mesh.surface_set_material(mesh.get_surface_count() - 1, materials[surface[0]])
		meshes[key] = mesh
	for obj in meta.direct:
		var geo := instance(obj[0])
		_place(world, geo, obj[1], obj[2], obj[3])
	for item in meta.mm:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = meshes[item[0]]
		mm.instance_count = int(item[4])
		mm.buffer = f.get_buffer(f.get_32()).to_float32_array()
		var cluster := MultiMeshInstance3D.new()
		cluster.multimesh = mm
		cluster.name = item[0]
		_place(world, cluster, item[1], item[2], item[3])
	for key in meta.arrays:
		arrays[key] = f.get_buffer(f.get_32()).to_float32_array()
	assert(f.cursor == f.data.size())

func instance(key: String) -> MeshInstance3D:
	var obj := MeshInstance3D.new()
	obj.name = key
	obj.mesh = meshes[key]
	return obj

func _place(world: Node3D, geo: GeometryInstance3D, segment: int, tier: int, shadows: bool) -> void:
	var code := Vector2i(segment,tier)
	if not scene_groups.has(code):
		var group := Node3D.new()
		group.name = "Section_%d_L%d" % [segment,tier]
		group.visible = false
		world.add_child(group)
		scene_groups[code] = group
	if not shadows:
		geo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scene_groups[code].add_child(geo)

func cull(sector: int, quality: int, open_air := false) -> void:
	# The high-detail verge stays local. Layer 4 is the bare trail; layer 5
	# covers eight sections at a time and only contains low-cost far scenery.
	var ahead: Array = [[3,1,4,1,9,23],[4,2,5,1,12,23],[5,2,6,2,15,23]][quality]
	for key in scene_groups:
		var dist: int = key.x - sector
		var behind := 2 if open_air else 1
		if key.y == 4:behind=4
		if key.y == 5:behind=23
		var range_end := int(ahead[key.y]) + (3 if open_air and key.y==0 else 0)
		scene_groups[key].visible = dist >= -behind and dist <= range_end
