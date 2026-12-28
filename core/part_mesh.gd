class_name PartMesh
extends RefCounted
## Fusionne des primitives colorées en un seul mesh : un appel de rendu au lieu de dizaines.

var _tool := SurfaceTool.new()


func add(mesh: PrimitiveMesh, at: Vector3, color: Color, turn: Vector3 = Vector3.ZERO) -> PartMesh:
	var arrays := mesh.get_mesh_arrays()
	var colors := PackedColorArray()
	colors.resize((arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
	colors.fill(color)
	arrays[Mesh.ARRAY_COLOR] = colors
	var colored := ArrayMesh.new()
	colored.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_tool.append_from(colored, 0, Transform3D(Basis.from_euler(turn), at))
	return self


func box(size: Vector3, at: Vector3, color: Color, turn: Vector3 = Vector3.ZERO) -> PartMesh:
	var mesh := BoxMesh.new()
	mesh.size = size
	return add(mesh, at, color, turn)


func cylinder(bottom: float, top: float, height: float, at: Vector3, color: Color, turn: Vector3 = Vector3.ZERO, sides: int = 7) -> PartMesh:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = bottom
	mesh.top_radius = top
	mesh.height = height
	mesh.radial_segments = sides
	mesh.rings = 0
	return add(mesh, at, color, turn)


func sphere(radius: float, height: float, at: Vector3, color: Color, sides: int = 8) -> PartMesh:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = height
	mesh.radial_segments = sides
	mesh.rings = sides / 2
	return add(mesh, at, color)


func commit() -> ArrayMesh:
	return _tool.commit()


static func material() -> StandardMaterial3D:
	var result := StandardMaterial3D.new()
	result.vertex_color_use_as_albedo = true
	result.vertex_color_is_srgb = true
	result.roughness = 0.8
	return result
