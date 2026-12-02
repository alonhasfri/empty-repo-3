# batch 2 #7: ONE icon style for every button and phone app (user: disliked the mixed icons).
# Same 3D shapes as make_icons_blender.py, but every shape is rendered in white / light grey (darker parts
# of the old icon stay a little greyer, so the details still read). The game puts each white icon on a
# coloured rounded tile (phone apps and HUD buttons alike), so the whole set looks like one family.
#
# Run inside Blender (Text Editor or the MCP): it writes transparent 256 px PNGs to tools/png_white/.
#   exec(open(r"<repo>/roblox/tools/make_icons_white.py").read())
#   render_white()            # all icons
#   render_white(["shop"])    # just some
import bpy, os, math

HERE = os.path.dirname(os.path.abspath(__file__)) if "__file__" in globals() else ICON_TOOLS_DIR
exec(open(os.path.join(HERE, "make_icons_blender.py"), encoding="utf-8").read())

OUT_WHITE = os.path.join(HERE, "png_white")
os.makedirs(OUT_WHITE, exist_ok=True)

_old_mat = mat


def _whiten(rgb):
    # keep a little of the original lightness so parts stay apart: dark parts -> soft grey, light -> white
    lum = 0.2126 * rgb[0] + 0.7152 * rgb[1] + 0.0722 * rgb[2]
    v = 0.55 + 0.42 * min(1.0, lum * 1.6)
    return (v, v, min(1.0, v * 1.03))


def mat(name, rgb, rough=0.28, metal=0.0, emit=0.0):  # noqa: F811 (replaces the coloured version)
    # no glow (it turned white parts into flat blobs), no metal (keeps the shading soft and even)
    return _old_mat(name + "_w", _whiten(rgb), rough=max(rough, 0.32), metal=0.0, emit=0.0)


def render_white(only=None):
    done = []
    for key, fn in ICONS.items():
        if only and key not in only:
            continue
        clear()
        setup_scene()
        lights_and_camera()
        fn()
        bpy.context.scene.render.filepath = os.path.join(OUT_WHITE, key + ".png")
        bpy.ops.render.render(write_still=True)
        done.append(key)
    return done


_old_lights = lights_and_camera


def lights_and_camera():  # noqa: F811
    # white shapes need softer light, or they burn out to flat white
    _old_lights()
    for o in bpy.context.scene.objects:
        if o.type == "LIGHT":
            o.data.energy *= WHITE_LIGHT
    w = bpy.context.scene.world
    bg = next(n for n in w.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs["Strength"].default_value = WHITE_WORLD


WHITE_LIGHT = 0.45
WHITE_WORLD = 0.25


# user (Dec 2): "the icons look tiny, scale every icon a bit": the camera zooms in so each shape fills
# more of the picture (old set: ortho 2.6)
WHITE_ORTHO = 2.05
_lights_soft = lights_and_camera


def lights_and_camera():  # noqa: F811
    _lights_soft()
    cam = bpy.context.scene.camera
    if cam and cam.data.type == "ORTHO":
        cam.data.ortho_scale = WHITE_ORTHO
