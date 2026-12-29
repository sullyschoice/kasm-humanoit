"""Steps for turning a sculpted or AI-generated figure into printable parts, for use from Blender's Python.

Lengths are millimeters. Start in a new file: load() changes its scene so one Blender unit is 1 mm.

    import figure_tools as ft
    fig = ft.load("references/hero.glb", height_mm=200)
    ft.report(fig)
    solid = ft.make_solid(fig, voxel_mm=0.5)
    ft.joint(solid, point=(30, 0, 150), axis=(1, 0, 0))
    ft.export("exports")
"""
import os

import bmesh
import bpy
import gpu
import numpy as np
from mathutils import Matrix, Vector

SHAPES = {"ball": "KOGEL", "pin": "PEN"}
FITS = {"groen": "good", "oranje": "tight", "rood": "too thin"}


def setup_scene(scene=None):
    """Millimeter units, as slicers and Click Joints expect. Needs an empty scene if it isn't in millimeters yet."""
    scene = scene or bpy.context.scene
    units = scene.unit_settings
    if abs(units.scale_length - 0.001) < 1e-9:
        return
    if scene.objects:
        raise ValueError("This scene is in meters and has objects, such as an animated character. Save it, then "
                         "start a new file for the printed figure: bpy.ops.wm.read_homefile()")
    for screen in bpy.data.screens:
        for area in screen.areas:
            if area.type == "VIEW_3D":
                view = area.spaces.active
                view.clip_start, view.clip_end = 0.1, 10000
                view.overlay.grid_scale = 10
                view.region_3d.view_distance = 450
                view.region_3d.view_location = (0, 0, 90)
    units.system, units.scale_length, units.length_unit = "METRIC", 0.001, "MILLIMETERS"


def _activate(ob):
    if bpy.context.object and bpy.context.object.mode != "OBJECT":
        bpy.ops.object.mode_set(mode="OBJECT")
    for other in bpy.context.view_layer.objects:
        other.select_set(False)
    ob.hide_set(False)
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob


def _corners(ob):
    co = np.empty(len(ob.data.vertices) * 3)
    ob.data.vertices.foreach_get("co", co)
    matrix = np.array(ob.matrix_world)
    co = co.reshape(-1, 3) @ matrix[:3, :3].T + matrix[:3, 3]
    return co.min(axis=0), co.max(axis=0)


def load(path, height_mm=None, name=None):
    """Import an STL, GLB, OBJ, PLY or 3MF as one mesh standing on z=0, scaled to height_mm."""
    setup_scene()
    path = os.path.abspath(bpy.path.abspath(path))
    kind = os.path.splitext(path)[1].lower()
    before = set(bpy.data.objects)
    if kind == ".stl":
        bpy.ops.wm.stl_import(filepath=path)
    elif kind in (".glb", ".gltf"):
        bpy.ops.import_scene.gltf(filepath=path)
    elif kind == ".obj":
        bpy.ops.wm.obj_import(filepath=path)
    elif kind == ".ply":
        bpy.ops.wm.ply_import(filepath=path)
    elif kind == ".3mf":
        bpy.ops.import_mesh.threemf(filepath=path)
    else:
        raise ValueError(f"Can't read {kind} files")
    new = [o for o in bpy.data.objects if o not in before]
    meshes = [o for o in new if o.type == "MESH" and o.data.polygons]
    if not meshes:
        raise ValueError(f"No mesh in {path}")
    bpy.context.view_layer.update()
    for ob in meshes:
        world = ob.matrix_world.copy()
        ob.parent = None
        ob.data = ob.data.copy()
        # A rigged character comes in as its bind pose; face shapes would undo the changes below
        ob.modifiers.clear()
        ob.shape_key_clear()
        ob.data.transform(world)
        ob.matrix_world.identity()
    for ob in new:
        if ob not in meshes:
            bpy.data.objects.remove(ob)
    _activate(meshes[0])
    for ob in meshes:
        ob.select_set(True)
    if len(meshes) > 1:
        bpy.ops.object.join()
    fig = bpy.context.view_layer.objects.active
    fig.name = name or os.path.splitext(os.path.basename(path))[0]
    low, high = _corners(fig)
    scale = height_mm / (high[2] - low[2]) if height_mm else 1.0
    middle = (low + high) / 2
    for v in fig.data.vertices:
        v.co = (v.co - Vector((middle[0], middle[1], low[2]))) * scale
    # Files split points along texture seams, which would look like holes
    bm = bmesh.new()
    bm.from_mesh(fig.data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5 * max(high - low) * scale)
    bm.to_mesh(fig.data)
    bm.free()
    fig.data.update()
    bpy.context.view_layer.update()
    return fig


def report(ob):
    """Size in mm, volume, open or shared edges and separate pieces. Watertight means bad_edges is 0."""
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    bm.transform(ob.matrix_world)
    bad = sum(1 for e in bm.edges if len(e.link_faces) != 2)
    pieces, seen = 0, set()
    for start in bm.verts:
        if start.index in seen:
            continue
        pieces += 1
        stack = [start]
        seen.add(start.index)
        while stack:
            for e in stack.pop().link_edges:
                for v in e.verts:
                    if v.index not in seen:
                        seen.add(v.index)
                        stack.append(v)
    volume, faces = bm.calc_volume(), len(bm.faces)
    bm.free()
    low, high = _corners(ob)
    return {"name": ob.name, "size_mm": [round(float(x), 1) for x in high - low], "faces": faces,
            "volume_cm3": round(volume / 1000, 2), "bad_edges": bad, "pieces": pieces, "watertight": bad == 0}


def make_solid(ob, voxel_mm=0.5, max_faces=400000):
    """A watertight copy, needed before cutting joints. Detail smaller than voxel_mm is lost. Hides the original.

    A mesh that is one watertight piece already is returned as it is.
    """
    state = report(ob)
    if state["watertight"] and state["pieces"] == 1:
        return ob
    _activate(ob)
    bpy.context.scene.click_joints.voxel_mm = voxel_mm
    bpy.ops.click_joints.maak_gesloten()
    solid = bpy.context.view_layer.objects.active
    solid.name = ob.name + "_solid"
    # Joints take minutes on very dense meshes. Keep the lighter version only if it's still watertight.
    if len(solid.data.polygons) > max_faces:
        full = solid.data
        reduce = solid.modifiers.new("Reduce", "DECIMATE")
        reduce.ratio = max_faces / (2 * len(full.polygons))  # the modifier counts triangles; these are quads
        solid.data = full.copy()
        bpy.ops.object.modifier_apply(modifier=reduce.name)
        if not report(solid)["watertight"]:
            solid.data = full
    return solid


def joint(ob, point, axis, kind="ball", diameter_mm=None, clearance_mm=0.2):
    """Cut ob at point into two parts with a joint. axis runs along the limb and points to its far end.

    kind "ball" bends every way. "pin" only twists around the limb; with 0.1 mm clearance it's a peg to glue.
    Returns the fit and the two parts; the original stays, hidden. "body" has the ball, "limb" the socket.
    """
    scene = bpy.context.scene
    opts = scene.click_joints
    opts.soort, opts.as_bron, opts.speling_mm, opts.uit_elkaar = SHAPES[kind], "CURSOR", clearance_mm, False
    if diameter_mm:
        opts.kogel_mm = diameter_mm
    opts.kogel_auto = not diameter_mm
    _activate(ob)
    cursor = scene.cursor
    cursor.location = point
    cursor.rotation_mode = "QUATERNION"
    cursor.rotation_quaternion = Vector(axis).to_track_quat("Z", "Y")
    before = set(bpy.data.objects)
    bpy.ops.click_joints.plaats()
    new = [o for o in bpy.data.objects if o not in before]
    parts = {o["cj_deel"]: o for o in new if "cj_deel" in o}
    if not parts:
        for marker in new:
            bpy.data.objects.remove(marker)
        return {"fit": "not cut", "why": "the limb is too thin here, too close to another joint, or not separate "
                "from its surroundings: move the point, use a smaller diameter or make the figure larger"}
    a = parts["A"]
    return {"fit": FITS.get(a["cj_passing"], a["cj_passing"]), "wall_mm": round(a["cj_wand_mm"], 2),
            "diameter_mm": round(a["cj_kogel_r"] * 2, 1), "body": a.name, "limb": parts["B"].name}


def test_strip(clearances=(0.10, 0.15, 0.20, 0.25, 0.30), diameter_mm=8.0, limb_mm=16.0):
    """Small ball joints to print first, one per clearance. Keep the one that moves best on this printer."""
    setup_scene()
    results = []
    for i, gap in enumerate(clearances):
        bpy.ops.mesh.primitive_cylinder_add(vertices=64, radius=limb_mm / 2, depth=44,
                                            location=(i * (limb_mm + 6), -60, 22))
        rod = bpy.context.view_layer.objects.active
        rod.name = f"joint_test_{round(gap * 100):02d}"
        bpy.ops.object.transform_apply(location=True, rotation=False, scale=False)
        results.append({"clearance_mm": gap,
                        **joint(rod, (i * (limb_mm + 6), -60, 18), (0, 0, 1), "ball", diameter_mm, gap)})
    return results


def look(path, objects=None, views=("front", "right", "back", "corner"), size=600):
    """Save one PNG with the visible meshes seen from several sides, left to right, and return its path.

    Views: front, back, left, right (the figure's own, facing -Y), top, bottom, corner. Pass objects to frame only those, for a close-up.
    Drawn off-screen, because the connector's window screenshots are black in this workspace.
    """
    window = bpy.context.window_manager.windows[0]
    area = max((a for a in window.screen.areas if a.type == "VIEW_3D"), key=lambda a: a.width * a.height)
    space, region = area.spaces.active, next(r for r in area.regions if r.type == "WINDOW")
    bpy.context.view_layer.update()
    now = bpy.context.evaluated_depsgraph_get()  # where an animated character is in this frame
    boxes = [_corners(ob.evaluated_get(now)) for ob in objects or visible_parts()]
    low, high = np.min([b[0] for b in boxes], axis=0), np.max([b[1] for b in boxes], axis=0)
    middle, radius = Vector((low + high) / 2), max(float(np.linalg.norm(high - low)) / 2, 0.01)
    ways = {"front": (0, -1, 0), "back": (0, 1, 0), "left": (1, 0, 0), "right": (-1, 0, 0),
            "top": (0, 0, 1), "bottom": (0, 0, -1), "corner": (-0.6, -1, 0.45)}
    # A square view without perspective that just fits around the objects, deep enough not to cut others off
    depth = radius * 20
    projection = Matrix.Diagonal((1 / radius, 1 / radius, -1 / depth, 1))
    projection[2][3] = -1
    pictures, overlays, kind = [], space.overlay.show_overlays, space.shading.color_type
    space.overlay.show_overlays, space.shading.color_type = False, "MATERIAL"
    offscreen = gpu.types.GPUOffScreen(size, size)
    try:
        for view in views:
            away = Vector(ways[view]).normalized()
            camera = away.to_track_quat("Z", "Y").to_matrix().to_4x4()
            camera.translation = middle + away * depth
            offscreen.draw_view3d(bpy.context.scene, bpy.context.view_layer, space, region,
                                  camera.inverted(), projection, do_color_management=True)
            pixels = np.array(offscreen.texture_color.read().to_list(), dtype=np.float32)
            pictures.append(pixels.reshape(size, size, 4))
    finally:
        offscreen.free()
        space.overlay.show_overlays, space.shading.color_type = overlays, kind
    strip = np.concatenate(pictures, axis=1)
    strip = strip / 255 if strip.max() > 1.5 else strip
    strip[..., 3] = 1
    path = os.path.abspath(bpy.path.abspath(path))
    os.makedirs(os.path.dirname(path), exist_ok=True)
    image = bpy.data.images.new("look", strip.shape[1], size)
    try:
        image.pixels.foreach_set(strip.ravel())
        image.filepath_raw, image.file_format = path, "PNG"
        image.save()
    finally:
        bpy.data.images.remove(image)
    return path


def color(ob, hex_color):
    """Give a part one filament color, such as "#c02020". It's kept in the exported 3MF."""
    value = hex_color.lstrip("#")
    srgb = [int(value[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    rgba = [c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4 for c in srgb] + [1.0]
    name = "Filament " + hex_color
    mat = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    mat.diffuse_color = rgba
    if mat.node_tree and "Principled BSDF" in mat.node_tree.nodes:
        mat.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = rgba
    ob.data.materials.clear()
    ob.data.materials.append(mat)
    ob.data.polygons.foreach_set("material_index", np.zeros(len(ob.data.polygons), dtype=np.int32))
    ob.data.update()


def _without_fit_colors(ob):
    """A temporary copy without the green or orange ring Click Joints paints around a joint."""
    copy = ob.copy()
    copy.data = ob.data.copy()
    bpy.context.scene.collection.objects.link(copy)
    mesh = copy.data
    rings = [i for i, m in enumerate(mesh.materials) if m and m.name.startswith("Click Joints ")]
    index = np.empty(len(mesh.polygons), dtype=np.int32)
    mesh.polygons.foreach_get("material_index", index)
    own = index[~np.isin(index, rings)]
    index[np.isin(index, rings)] = np.bincount(own).argmax() if len(own) else 0
    mesh.polygons.foreach_set("material_index", index)
    for i in sorted(rings, reverse=True):
        mesh.materials.pop(index=i)
    return copy


def visible_parts():
    return [o for o in bpy.context.view_layer.objects if o.type == "MESH" and o.visible_get()]


def export(folder, objects=None, kind="3mf"):
    """One file per part, in millimeters. Without objects, every visible mesh."""
    folder = os.path.abspath(bpy.path.abspath(folder))
    os.makedirs(folder, exist_ok=True)
    written = []
    for ob in objects or visible_parts():
        name = ob.name
        path = os.path.join(folder, bpy.path.clean_name(name) + "." + kind)
        copy = _without_fit_colors(ob)
        ob.name, copy.name = name + " ", name  # the name is written in the 3MF
        _activate(copy)
        if kind == "stl":
            bpy.ops.wm.stl_export(filepath=path, export_selected_objects=True, global_scale=1.0)
        else:
            bpy.ops.export_mesh.threemf(filepath=path, use_selection=True)
        mesh = copy.data
        bpy.data.objects.remove(copy)
        bpy.data.meshes.remove(mesh)
        ob.name = name
        _activate(ob)
        written.append(path)
    return written
