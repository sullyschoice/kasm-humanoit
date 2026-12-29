"""Self-test: a figure goes from a file to jointed, watertight parts at the right size."""
import os
import re
import sys
import zipfile

import bpy
import figure_tools as ft

out = sys.argv[-1]
assert bpy.context.scene.unit_settings.scale_length == 1 and not bpy.data.objects
ft.setup_scene()
bpy.ops.click_joints.voorbeeld()
sample = bpy.context.view_layer.objects.active
files = ft.export(out, [sample], "stl") + ft.export(out, [sample], "3mf")
bpy.ops.export_scene.gltf(filepath=os.path.join(out, "sample.glb"), use_selection=True)
files.append(os.path.join(out, "sample.glb"))
bpy.data.objects.remove(sample)

for path in files:
    fig = ft.load(path, height_mm=200)
    info = ft.report(fig)
    print(path, info)
    assert info["watertight"] and info["pieces"] == 1 and abs(info["size_mm"][2] - 200) < 0.1, info
    if path != files[-1]:
        bpy.data.objects.remove(fig)

# A hole, as in many generated models
import bmesh
bm = bmesh.new()
bm.from_mesh(fig.data)
bm.faces.ensure_lookup_table()
bmesh.ops.delete(bm, geom=bm.faces[100:103], context="FACES")
bm.to_mesh(fig.data)
bm.free()
assert not ft.report(fig)["watertight"]
solid = ft.make_solid(fig, 0.8)
assert ft.report(solid)["watertight"], ft.report(solid)

z = 80 / 117 * 200
right = ft.joint(solid, (41, 0, z), (1, 0, 0))
print(right)
left = ft.joint(bpy.data.objects[right["body"]], (-41, 0, z), (-1, 0, 0))
print(left)
neck = ft.joint(bpy.data.objects[left["body"]], (0, 0, 154), (0, 0, 1), "pin", clearance_mm=0.1)
print(neck)
assert right["fit"] == left["fit"] == "good" and neck["fit"] in ("good", "tight")
assert ft.joint(bpy.data.objects[right["limb"]], (500, 0, 0), (1, 0, 0))["fit"] == "not cut"
parts = ft.visible_parts()
assert len(parts) == 4, parts
for part in parts:
    info = ft.report(part)
    print(info)
    assert info["watertight"], info
ft.color(bpy.data.objects[left["limb"]], "#c02020")
names = {o.name for o in bpy.data.objects}
exported = ft.export(os.path.join(out, "parts"))
assert len(exported) == 4 and names == {o.name for o in bpy.data.objects}
colors = {os.path.basename(p): zipfile.ZipFile(p).read("Metadata/project_settings.config").decode().upper()
          for p in exported}
assert sum("#C02020" in c for c in colors.values()) == 1, colors
for p in exported:  # one filament per part: the ring Click Joints paints must not come along
    with zipfile.ZipFile(p) as z:
        paint = {c for n in z.namelist() if n.endswith(".model") for c in re.findall(rb'paint_color="[^"]*"', z.read(n))}
    assert len(paint) <= 1, (p, paint)
back = ft.load(os.path.join(out, "parts", bpy.path.clean_name(right["limb"]) + ".3mf"))
assert abs(ft.report(back)["size_mm"][0] - ft.report(bpy.data.objects[right["limb"]])["size_mm"][0]) < 0.1

strip = ft.test_strip()
print(strip)
assert all(s["fit"] == "good" for s in strip)
print("FIGURE TEST PASSED")
