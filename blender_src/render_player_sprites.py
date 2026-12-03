"""Re-render the Color Chase player sprites from color_chase_assets.blend.

Open the .blend in Blender, switch to the Scripting tab, open this file and press Run.
Frames are written to ../assets/blender/player/<color>_<anim>_<index>.png
(idle 4, run 8, dash 2, death 3 for each of the 7 colors).
"""
import bpy, math, os

OUT = os.path.join(os.path.dirname(bpy.data.filepath), "..", "assets", "blender", "player")
PALETTE = {  # (suit/hair sRGB, glow sRGB)
    'red': ((0.91, 0.28, 0.33), (1.0, 0.55, 0.6)),
    'blue': ((0.18, 0.5, 0.93), (0.45, 0.85, 1.0)),
    'yellow': ((0.95, 0.79, 0.3), (1.0, 0.95, 0.55)),
    'green': ((0.15, 0.68, 0.38), (0.45, 1.0, 0.6)),
    'purple': ((0.61, 0.32, 0.88), (0.85, 0.6, 1.0)),
    'black': ((0.1, 0.1, 0.14), (0.95, 0.95, 1.0)),
    'white': ((0.93, 0.94, 1.0), (0.55, 0.95, 1.0)),
}
JOINTS = {'root': 'P_Root', 'hips': 'P_Hips', 'torso': 'P_Torso', 'neck': 'P_Neck', 'scarf1': 'P_Scarf1', 'scarf2': 'P_Scarf2',
          'shoulderL': 'P_ShoulderL', 'elbowL': 'P_ElbowL', 'shoulderR': 'P_ShoulderR', 'elbowR': 'P_ElbowR',
          'hipL': 'P_HipL', 'kneeL': 'P_KneeL', 'hipR': 'P_HipR', 'kneeR': 'P_KneeR'}


def s2l(c):
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def set_mat_color(name, srgb):
    m = bpy.data.materials[name]
    lin = (s2l(srgb[0]), s2l(srgb[1]), s2l(srgb[2]), 1)
    for n in m.node_tree.nodes:
        if n.bl_idname == 'ShaderNodeMix':
            n.inputs['B'].default_value = lin
        elif n.bl_idname == 'ShaderNodeEmission' and not n.inputs['Color'].is_linked:
            n.inputs['Color'].default_value = lin


def palette(key):
    base, glow = PALETTE[key]
    set_mat_color('P_Suit', base)
    set_mat_color('P_Hair', base)
    set_mat_color('P_Glow', glow)
    set_mat_color('P_Visor', glow if key != 'red' else (0.5, 1.0, 0.95))


def O(n):
    return bpy.data.objects[JOINTS[n]]


def rot(n, y=0.0, z=0.0, x=0.0):
    O(n).rotation_euler = (x, y, z)


def reset():
    for k in JOINTS:
        O(k).rotation_euler = (0, 0, 0)
    O('root').location = (0, 0, 0)
    O('hips').location = (0, 0, 1.0)


def lerp_keys(keys, t):
    t %= 1.0
    for i in range(len(keys)):
        t0, v0 = keys[i]
        t1, v1 = keys[(i + 1) % len(keys)]
        if t1 <= t0:
            t1 += 1.0
        tt = t if t >= t0 else t + 1.0
        if t0 <= tt <= t1:
            k = (tt - t0) / (t1 - t0)
            k = k * k * (3 - 2 * k)
            return tuple(a + (b - a) * k for a, b in zip(v0, v1))
    return keys[0][1]


# One leg's sprint cycle: (phase, (thigh, knee)); forward thigh swing is negative.
# contact, absorb, push, toe-off, flight kick, recovery, knee drive, reach.
LEG = [(0.0, (-0.7, 0.1)), (0.125, (-0.35, 0.55)), (0.25, (0.2, 0.32)), (0.375, (0.8, 0.3)),
       (0.5, (0.72, 1.7)), (0.625, (0.0, 2.2)), (0.75, (-1.15, 1.55)), (0.875, (-1.0, 0.45))]
HIPS = [(0.0, (0.94,)), (0.125, (0.88,)), (0.25, (0.96,)), (0.375, (1.07,))]


def run_pose(t):
    reset()
    tl, kl = lerp_keys(LEG, t)
    tr, kr = lerp_keys(LEG, t + 0.5)
    rot('hipL', tl); rot('kneeL', kl); rot('hipR', tr); rot('kneeR', kr)
    h = lerp_keys(HIPS, t % 0.5)[0]
    O('hips').location.z = h
    aL, aR = -tl * 1.25, -tr * 1.25
    rot('shoulderL', aL); rot('shoulderR', aR)
    rot('elbowL', -1.35 - 0.4 * max(0.0, -aL)); rot('elbowR', -1.35 - 0.4 * max(0.0, -aR))
    rot('torso', 0.4 - 0.05 * ((h - 0.88) / 0.19), z=0.1 * (tl - tr) * 0.5)
    rot('neck', -0.32)
    w = t * math.tau * 2
    rot('scarf1', -0.18 + 0.12 * math.sin(w))
    rot('scarf2', -0.05 + 0.4 * math.sin(w + 1.6))


def idle_pose(t):
    reset()
    b = math.sin(t * math.tau)
    O('hips').location.z = 0.94 - 0.015 * (1 - b)
    rot('hipL', -0.28); rot('kneeL', 0.35); rot('hipR', 0.22); rot('kneeR', 0.3)
    rot('torso', 0.12 + 0.015 * b); rot('neck', -0.1)
    rot('shoulderL', -0.35 + 0.03 * b); rot('elbowL', -1.45)
    rot('shoulderR', 0.15 + 0.03 * b); rot('elbowR', -1.3)
    rot('scarf1', -1.1 + 0.06 * b); rot('scarf2', -0.25 + 0.08 * math.sin(t * math.tau + 1))


def dash_pose(t):
    reset()
    O('hips').location.z = 0.82
    rot('hipL', -1.25); rot('kneeL', 0.55 + 0.1 * t)
    rot('hipR', 0.95); rot('kneeR', 0.35)
    rot('torso', 0.85); rot('neck', -0.62)
    rot('shoulderL', 1.35 - 0.1 * t); rot('elbowL', -0.25)
    rot('shoulderR', 1.15); rot('elbowR', -0.35)
    rot('scarf1', 0.05); rot('scarf2', 0.02 - 0.12 * t)


def death_pose(i):
    reset()
    k = [0.4, 0.75, 1.0][i]
    O('hips').location.z = 1.0 - 0.5 * k
    rot('hipL', -1.3 * k); rot('kneeL', 2.0 * k)
    rot('hipR', -0.2 * k); rot('kneeR', 1.9 * k)
    rot('torso', 0.9 * k); rot('neck', 0.5 * k)
    rot('shoulderL', 0.3 * k); rot('shoulderR', -0.2 * k); rot('elbowL', -0.3); rot('elbowR', -0.2)
    rot('scarf1', -1.2 * k); rot('scarf2', -0.4 * k)


def setup():
    sc = bpy.context.scene
    for c in sc.collection.children:
        c.hide_render = c.name != 'Player'
    sc.render.engine = 'BLENDER_EEVEE'
    sc.render.film_transparent = True
    sc.render.resolution_x = sc.render.resolution_y = 192
    sc.render.resolution_percentage = 100
    sc.render.filter_size = 0.6
    sc.view_settings.view_transform = 'Standard'
    cam = bpy.data.objects['Cam']
    cam.data.type = 'ORTHO'
    cam.data.ortho_scale = 3.4
    cam.location = (0, -9.78, 3.18)
    cam.rotation_euler = (math.radians(78), 0, 0)
    sc.camera = cam


def render(path):
    bpy.context.view_layer.update()
    bpy.context.scene.render.filepath = path
    bpy.ops.render.render(write_still=True)


setup()
os.makedirs(OUT, exist_ok=True)
for key in PALETTE:
    palette(key)
    for i in range(4):
        idle_pose(i / 4); render(os.path.join(OUT, "%s_idle_%d.png" % (key, i)))
    for i in range(8):
        run_pose(i / 8); render(os.path.join(OUT, "%s_run_%d.png" % (key, i)))
    for i in range(2):
        dash_pose(float(i)); render(os.path.join(OUT, "%s_dash_%d.png" % (key, i)))
    for i in range(3):
        death_pose(i); render(os.path.join(OUT, "%s_death_%d.png" % (key, i)))
reset()
