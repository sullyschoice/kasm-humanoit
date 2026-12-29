#!/usr/bin/env bash
# Starts Blender, on the GPU when Kasm gives the session one. Extra arguments go to Blender.
BLENDER=/opt/figure/blender/blender
# Kasm's LD_LIBRARY_PATH puts system libraries first, and nomacs installs an older TBB that Blender can't use
export LD_LIBRARY_PATH=/opt/figure/blender/lib:$LD_LIBRARY_PATH
if [ -f /opt/VirtualGL/bin/vglrun ] && [ -n "${KASM_EGL_CARD}" ] && [ -n "${KASM_RENDERD}" ] && [ -O "${KASM_RENDERD}" ] && [ -O "${KASM_EGL_CARD}" ]; then
    exec vglrun -d "${KASM_EGL_CARD}" "$BLENDER" "$@"
fi
exec "$BLENDER" "$@"
