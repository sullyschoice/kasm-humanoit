"""Self-test: a rigged, animated GLB in meters, like Humanoit's, keeps everything in Blender and can also be printed."""
import os
import sys

import bpy
import figure_tools as ft

path = os.path.join(sys.argv[-1], "character.glb")
scene = bpy.context.scene
assert scene.unit_settings.scale_length == 1 and not bpy.data.objects

# A 1.8 m body with two bones, a face shape, vertex colors and a clip
bpy.ops.object.armature_add()
rig = bpy.context.object
bpy.ops.object.mode_set(mode="EDIT")
lower = rig.data.edit_bones[0]
lower.name, lower.tail = "lower", (0, 0, 0.9)
upper = rig.data.edit_bones.new("upper")
upper.head, upper.tail, upper.parent = (0, 0, 0.9), (0, 0, 1.8), lower
bpy.ops.object.mode_set(mode="OBJECT")
bpy.ops.mesh.primitive_cylinder_add(radius=0.2, depth=1.8, location=(0, 0, 0.9))
body = bpy.context.object
bpy.ops.object.transform_apply()
for bone, low in (("lower", True), ("upper", False)):
    body.vertex_groups.new(name=bone).add([v.index for v in body.data.vertices if (v.co.z < 0.9) == low], 1, "REPLACE")
body.modifiers.new("rig", "ARMATURE").object = rig
body.parent = rig
body.shape_key_add(name="Basis")
smile = body.shape_key_add(name="smile", from_mix=False)
smile.data[0].co.y -= 0.3
colors = body.data.color_attributes.new("Color", "FLOAT_COLOR", "CORNER")
for c in colors.data:
    c.color = (0.8, 0.1, 0.1, 1)
body.data.materials.append(bpy.data.materials.new("Hair"))
bone = rig.pose.bones["upper"]
bone.rotation_mode = "XYZ"
for frame, angle in ((1, 0), (25, 1.2)):
    bone.rotation_euler.x = angle
    bone.keyframe_insert("rotation_euler", frame=frame)
rig.animation_data.action.name = "Wave"
bpy.ops.export_scene.gltf(filepath=path, export_vertex_color="ACTIVE")


def check(where):
    rig = next(o for o in bpy.data.objects if o.type == "ARMATURE")
    body = next(o for o in bpy.data.objects if o.type == "MESH" and o.find_armature() == rig)
    low, high = ft._corners(body)
    print(where, [round(float(x), 3) for x in high - low], list(rig.data.bones.keys()), list(bpy.data.actions.keys()),
          [a.name for a in body.data.color_attributes], [n.bl_idname for n in body.data.materials[0].node_tree.nodes])
    assert abs(high[2] - low[2] - 1.8) < 0.01
    assert set(rig.data.bones.keys()) == {"lower", "upper"} and "smile" in body.data.shape_keys.key_blocks
    assert any("Wave" in name for name in bpy.data.actions.keys())
    shapes = []
    for frame in (1, 25):
        bpy.context.scene.frame_set(frame)
        shapes.append(ft._corners(body.evaluated_get(bpy.context.evaluated_depsgraph_get()))[1][2])
    assert shapes[0] - shapes[1] > 0.2, shapes  # it moves


def new_file():
    bpy.ops.wm.read_homefile()
    assert not bpy.data.objects


new_file()
bpy.ops.import_scene.gltf(filepath=path)
check("imported")
try:
    ft.load(path, height_mm=200)
    raise SystemExit("figure_tools changed the units of an animation scene")
except ValueError as error:
    print(error)
again = path.replace("character", "again")
bpy.ops.export_scene.gltf(filepath=again)
new_file()
bpy.ops.import_scene.gltf(filepath=again)
check("exported again")

new_file()
info = ft.report(ft.load(path, height_mm=200))
print(info)
assert abs(info["size_mm"][2] - 200) < 0.1 and info["watertight"], info
print("CHARACTER TEST PASSED")
