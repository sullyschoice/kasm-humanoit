---
name: blender
description: Take a Humanoit character into Blender to finish or edit its animation, pose, render, retouch or export it, and use the blender MCP tools. Use whenever Blender, keyframes, the NLA editor, rendering or a .blend file comes up.
---

# Humanoit to Blender

Blender 5.2 is installed but doesn't start by itself. The `blender` tools only answer while it's open:

    /opt/figure/scripts/figure_blender.sh >/dev/null 2>&1 &

Wait about 10 seconds, then try a tool. Give a .blend path as an argument to open that file. The user sees everything
you do there. The first start also downloads the 299 Tools add-on, so it takes a little longer.

## Bring the character over

1. In Humanoit, save the project. For animation, build the rig and choose its clips in
   **Pose → Rigging**.
2. Export with `humanoit_export` after the user asks for it. Presets: `animation` (full rig, neutral pose, face shapes
   and clips), `game` (lighter game rig), `rigged` (the visible pose is the bind pose). The file goes to
   `~/Humanoit/Projects`, and names can't be reused. The editor may show terms that the user has to accept.
3. In Blender, with a full path:

       import bpy
       bpy.ops.import_scene.gltf(filepath="/home/kasm-user/Humanoit/Projects/hero.glb")
       result = {"objects": [(o.name, o.type) for o in bpy.data.objects], "clips": list(bpy.data.actions.keys())}

4. Save a .blend next to it. Later edits in Humanoit don't reach this file: finish the shape there first, or export and
   import again. Moving an animation from an older import to a new one works when the bone names are the same.

The scene is in meters, as Humanoit's exports are. Hair, brows and lashes keep their color in a vertex color
attribute. If they look white or gray, multiply it into the material's base color.

## Work in Blender

- `result` must be a dict. Look at the scene with this, then read the PNG. The connector's own screenshot tools return
  a black picture here.

      import figure_tools as ft
      result = {"picture": ft.look("/tmp/look.png")}      # or objects=[...] for a close-up

  Set the frame first with `bpy.context.scene.frame_set(n)`, and check several frames of an animation.
- The full rig has over 1,000 joints. Move the main body bones and use the face shapes (shape keys) for expressions;
  leave the helper joints alone. Look at the bone names before keyframing.
- Live cloth, hair motion and skin response stay in Humanoit. Its clothes come along as meshes on the same skeleton.
- Without a GPU, render short, small previews. EEVEE and Cycles both run on the processor and are slow.
- Humanoit and Blender share the workspace's memory. Save both before heavy work. Avoid Subdivision on the character.
- Export finished work with `bpy.ops.export_scene.gltf(filepath=...)`, or FBX for a game engine. Humanoit doesn't
  open .blend files.

Rigify and add-ons for printing are on too. To print the character, use the `blender-figure` skill.
