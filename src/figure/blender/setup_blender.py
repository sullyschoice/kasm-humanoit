"""Build time: turn on the add-ons and save preferences and an empty scene in meters as the session's defaults."""
import addon_utils
import bpy

ADDONS = ("bl_ext.system.mcp", "bl_ext.system.click_joints", "bl_ext.system.print3d_toolbox",
          "bl_ext.system.ThreeMF_io", "rigify")
for name in ADDONS:
    bpy.ops.preferences.addon_enable(module=name)
    assert addon_utils.check(name) == (True, True), name

prefs = bpy.context.preferences
prefs.view.show_splash = False
# Blender calls anything on the network "online", even the connector's port on this computer
prefs.system.use_online_access = True
for repo in prefs.extensions.repos:
    repo.use_sync_on_startup = False
bpy.ops.wm.save_userpref()

for ob in list(bpy.data.objects):
    bpy.data.objects.remove(ob)
# Humanoit exports in meters. figure_tools changes an empty scene to millimeters for printing.
for screen in bpy.data.screens:
    for area in screen.areas:
        if area.type == "VIEW_3D":
            view = area.spaces.active
            view.clip_start, view.clip_end = 0.01, 1000
            view.region_3d.view_distance = 4
            view.region_3d.view_location = (0, 0, 0.9)
            view.show_region_ui = True
bpy.ops.wm.save_homefile()
