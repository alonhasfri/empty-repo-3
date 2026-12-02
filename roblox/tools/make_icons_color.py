# batch 2 (user, Dec 2: "why does none of the icons have color?"): the original COLOURFUL 3D icons
# (make_icons_blender.py), rendered with the closer camera so they're as big as the white set.
# Run inside Blender: exec(open(r"<repo>/roblox/tools/make_icons_color.py").read()); render_color()
import bpy, os

HERE = os.path.dirname(os.path.abspath(__file__)) if "__file__" in globals() else ICON_TOOLS_DIR
exec(open(os.path.join(HERE, "make_icons_blender.py"), encoding="utf-8").read())

OUT_COLOR = os.path.join(HERE, "png_color")
os.makedirs(OUT_COLOR, exist_ok=True)
COLOR_ORTHO = 2.05  # old set: 2.6 (user: "the icons look tiny")
_lights = lights_and_camera


def lights_and_camera():  # noqa: F811
    _lights()
    cam = bpy.context.scene.camera
    if cam and cam.data.type == "ORTHO":
        cam.data.ortho_scale = COLOR_ORTHO


def render_color(only=None):
    done = []
    for key, fn in ICONS.items():
        if only and key not in only:
            continue
        clear()
        setup_scene()
        lights_and_camera()
        fn()
        bpy.context.scene.render.filepath = os.path.join(OUT_COLOR, key + ".png")
        bpy.ops.render.render(write_still=True)
        done.append(key)
    return done
