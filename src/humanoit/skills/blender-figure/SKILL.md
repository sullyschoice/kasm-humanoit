---
name: blender-figure
description: Turn a Humanoit character or another 3D model into a printable figure in Blender, with working joints, one color per part and 3MF or STL files. Use for 3D printing, action figures, joints, splitting into parts and slicer files.
---

# Printable figure

Read the `blender` skill first for starting Blender and exporting from Humanoit.

- Print from a new file, never in the animation's: save, then `bpy.ops.wm.read_homefile()`. `ft.load` stops if the
  scene still has a character in meters.
- Pose the character in Humanoit (arms away from the body, legs apart) and export the `rigged` preset with
  `"textures":"none"`, or `game` with `"hair":"shell","cards":"solid"` for closed hair. `ft.load` keeps the bind pose and drops the rig.
- Clothes are thin sheets and hair can be strands, so always use `make_solid` and compare the result.
- Keep figures in `~/Humanoit/Figures/<name>`: the model, `figure.blend` and `exports/`. Never change the model file.
- No slicer is installed. The person opens the parts in Bambu Studio or OrcaSlicer.

## Tools in Blender

`ft.load` sets the empty scene to millimeters (1 unit = 1 mm). `figure_tools` has the usual steps, tested here; read its help first:

    import figure_tools as ft
    fig = ft.load("/full/path/hero.glb", height_mm=200)   # one mesh, standing on z=0
    result = ft.report(fig)                                         # size, holes, separate pieces
    picture = ft.look("/tmp/look.png")                              # front, right, back, corner; then read the PNG
    solid = ft.make_solid(fig, voxel_mm=0.5)                        # watertight copy for joints; skipped if it already is
    result = ft.joint(solid, point=(x, y, z), axis=(1, 0, 0))       # "body" and "limb" parts
    ft.color(part, "#c02020")
    ft.export("/full/path/exports")                                 # every visible part, as 3MF

- To see the model use `ft.look()`, with `objects=[...]` for a close-up. The connector's own screenshot tools
  return a black picture here.
- `result` must be a dict: `result = {"parts": ft.test_strip()}`. Use full paths; Blender's folder isn't yours.

Also on: Click Joints, 3D Print Toolbox (`bpy.ops.mesh.print3d_*`), 3MF import and export with paint colors
(`mmu.*`), Rigify, and 299 Tools (sidebar tab; mostly needs the person's mouse, such as Freehand Cut).

A step on a dense sculpt can take up to a minute, and Blender doesn't respond meanwhile. Avoid the Subdivision
modifier on sculpts: it can run the session out of memory.

## Making a jointed figure

1. Load the sculpt and look at it with `ft.look()`. Agree on the height. Joints want about 200 mm or
   more; under 150 mm most limbs are too thin. Work at the size it will be printed.
2. Check it. Loose shells, holes and props that touch the body are normal. Make it solid. Compare the result with
   the original: a big voxel loses fingers and faces.
3. Suggest where joints go and ask before cutting: neck, shoulders and hips first, then elbows and knees.
   Find each point from the mesh: slice the limb and use the middle of the slice, not a guess from a picture.
   `axis` runs along the limb, away from the body.
4. Cut one joint at a time, from the body outwards. Pass the "body" part to the next cut on the body and the "limb"
   part to the next cut on that limb. Look at it and tell the person each fit. "tight" means a thin wall around the ball. If it
   isn't cut, move the point or enlarge the figure. To undo, delete the two parts and unhide the original.
5. The free Click Joints has balls and pins. Its pin only twists around the limb, so it isn't an elbow hinge; use a
   ball for elbows and knees. Real hinges with stops come with the paid Pro version, which the person can install.
6. Before the whole figure, offer `ft.test_strip()`: five small joints with 0.10 to 0.30 mm clearance. Use the
   one that moves best on their printer and filament as `clearance_mm`.

## Printing

- Colors: splitting into parts by color and giving each part one color is the cleanest. A pin joint with 0.1 mm
  clearance makes a peg to glue. Painting a textured sculpt also works, but changes filament on most layers.
- Check `ft.report` on every part before exporting: `bad_edges` must be 0 and `pieces` 1.
- Say how to lay out each part: a flat side down, ball necks not lying across the layers if possible, and supports
  kept out of sockets. PETG holds up better in joints than PLA.
- Walls at least 0.8 mm for a 0.4 mm nozzle, and 2 mm for parts people handle, such as weapons and fingers.
- Say plainly what you couldn't check. You can't see how a joint feels.
