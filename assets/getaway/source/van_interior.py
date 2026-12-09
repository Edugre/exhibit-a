"""Walk-in Trojan Van: adds a plank-lined cargo bay interior with ceiling lamps to trojan_van.blend
and re-exports trojan_van.glb. The exterior mesh, rig and actions are left as they are; only the old
low-hanging bay bulb (which a player's head would pass through) is replaced by two ceiling lamps.
Run: blender -b trojan_van.blend --python build_interior.py -- <glb_out> [<blend_out>]
"""
import bpy, bmesh, json, struct, random, sys
from mathutils import Vector

args = sys.argv[sys.argv.index("--") + 1:]
GLB_OUT = args[0]
BLEND_OUT = args[1] if len(args) > 1 else None

random.seed(7)
rig = bpy.data.objects["TrojanRig"]
van = bpy.data.objects["TrojanVanMesh"]
scn = bpy.data.scenes[0]
for ob in (rig, van):
    if ob.name not in scn.collection.all_objects:
        scn.collection.objects.link(ob)

# --- Bay, in the van's own units (Godot scales the model x1.7) ------------------------------
X0, X1 = -1.96, 0.62      # rear wall (inside the lower body's back at -2.02), front (cab) wall
Y0, Y1 = -0.92, 0.92      # far wall, door wall (door faces +y here, -z in Godot); the lower body's skin is at 0.98
FRAME_Y = 1.13            # where the original door frame starts
Z0, Z1 = 0.715, 2.075     # floor, ceiling
DOOR_X = (-0.57, 0.57)
DOOR_TOP = 2.01
LAMPS_X = (-1.3, -0.15)

# Atlas strips (x0, y0, x1, y1) in 1024 px, y from the top: clean planks picked from tv_albedo.
LIGHT = [(10, 497, 225, 527), (8, 232, 295, 250), (10, 640, 115, 670), (715, 500, 925, 528), (455, 682, 650, 722)]
DARK = [(5, 262, 135, 280), (150, 262, 280, 282), (10, 425, 150, 447)]
TRIM = [(300, 297, 410, 310), (865, 383, 950, 405)]


def uv(strip, s, t):
    x0, y0, x1, y1 = strip
    return (x0 + (x1 - x0) * s) / 1024.0, 1.0 - (y0 + (y1 - y0) * t) / 1024.0


bm = bmesh.new()
uv_layer = bm.loops.layers.uv.new("UVMap")


def quad(corners, uvs, inward, mat=0):
    verts = [bm.verts.new(c) for c in corners]
    normal = (Vector(corners[1]) - Vector(corners[0])).cross(Vector(corners[3]) - Vector(corners[0]))
    order = [0, 1, 2, 3]
    if normal.dot(Vector(inward)) < 0:
        order = [0, 3, 2, 1]
    face = bm.faces.new([verts[i] for i in order])
    face.material_index = mat
    for loop, i in zip(face.loops, order):
        loop[uv_layer].uv = uvs[i]
    return face


def point(origin, u_axis, v_axis, u, v):
    return tuple(Vector(origin) + Vector(u_axis) * u + Vector(v_axis) * v)


def plank_wall(origin, u_axis, v_axis, length, height, inward, strips, plank=0.17, gap=0.01, hole=None):
    """Horizontal planks along u, stacked along v. hole = (u0, u1, v_top): a doorway from v=0 up."""
    v = 0.0
    while v < height - 0.005:
        v1 = min(v + plank - gap, height)
        u = 0.0
        while u < length - 0.005:
            u1 = min(u + random.uniform(0.85, 1.25), length)
            if length - u1 < 0.25:
                u1 = length
            pieces = [(u, u1)]
            if hole and v < hole[2]:
                pieces = [(a, min(b, hole[0])) for a, b in pieces if a < hole[0]] + \
                         [(max(a, hole[1]), b) for a, b in pieces if b > hole[1]]
            strip = random.choice(strips)
            s_off = random.uniform(0.0, 0.15)
            for a, b in pieces:
                if b - a < 0.01:
                    continue
                vb = v1
                if hole and v < hole[2] < v1 and hole[0] < b and a < hole[1]:
                    vb = hole[2]
                span = (b - a) / max(u1 - u, 0.01) * 0.85
                s0 = s_off + (a - u) / max(u1 - u, 0.01) * 0.85
                corners = [point(origin, u_axis, v_axis, a, v), point(origin, u_axis, v_axis, b, v),
                           point(origin, u_axis, v_axis, b, vb), point(origin, u_axis, v_axis, a, vb)]
                t1 = (vb - v) / (v1 - v) * 0.9 + 0.05
                uvs = [uv(strip, s0, 0.95), uv(strip, s0 + span, 0.95), uv(strip, s0 + span, 1.0 - t1), uv(strip, s0, 1.0 - t1)]
                quad(corners, uvs, inward)
            u = u1
        v += plank
    # the lintel over a doorway still gets planks above hole[2] from the loop above


def box(center, size, strips, mat=0, skip=()):
    """A box with every face mapped onto a plank strip. skip: faces to leave out ('-x', '+z'...)."""
    c = Vector(center)
    h = Vector(size) / 2
    strip = random.choice(strips)
    faces = {
        "+x": ((1, 0, 0), (0, 1, 0), (0, 0, 1)), "-x": ((-1, 0, 0), (0, 1, 0), (0, 0, 1)),
        "+y": ((0, 1, 0), (1, 0, 0), (0, 0, 1)), "-y": ((0, -1, 0), (1, 0, 0), (0, 0, 1)),
        "+z": ((0, 0, 1), (1, 0, 0), (0, 1, 0)), "-z": ((0, 0, -1), (1, 0, 0), (0, 1, 0)),
    }
    for key, (n, a, b) in faces.items():
        if key in skip:
            continue
        n, a, b = Vector(n), Vector(a), Vector(b)
        fc = c + Vector((n.x * h.x, n.y * h.y, n.z * h.z))
        ha = Vector((a.x * h.x, a.y * h.y, a.z * h.z))
        hb = Vector((b.x * h.x, b.y * h.y, b.z * h.z))
        # the plank grain runs along the longer side
        if ha.length < hb.length:
            ha, hb = hb, ha
        corners = [tuple(fc - ha - hb), tuple(fc + ha - hb), tuple(fc + ha + hb), tuple(fc - ha + hb)]
        uvs = [uv(strip, 0.05, 0.9), uv(strip, 0.9, 0.9), uv(strip, 0.9, 0.1), uv(strip, 0.05, 0.1)]
        quad(corners, uvs, tuple(n), mat)


# --- Lining: planks just inside the old (untextured) lining --------------------------------
H = Z1 - Z0
plank_wall((X0, Y1, Z0), (1, 0, 0), (0, 0, 1), X1 - X0, H, (0, -1, 0), LIGHT,
           hole=(DOOR_X[0] - X0, DOOR_X[1] - X0, DOOR_TOP - Z0))
plank_wall((X0, Y0, Z0), (1, 0, 0), (0, 0, 1), X1 - X0, H, (0, 1, 0), LIGHT)
plank_wall((X0, Y0, Z0), (0, 1, 0), (0, 0, 1), Y1 - Y0, H, (1, 0, 0), LIGHT)
plank_wall((X1, Y0, Z0), (0, 1, 0), (0, 0, 1), Y1 - Y0, H, (-1, 0, 0), LIGHT)
plank_wall((X0, Y0, Z0), (1, 0, 0), (0, 1, 0), X1 - X0, Y1 - Y0, (0, 0, 1), DARK, plank=0.2, gap=0.006)
plank_wall((X0, Y0, Z1), (0, 1, 0), (1, 0, 0), Y1 - Y0, X1 - X0, (0, 0, -1), DARK, plank=0.22, gap=0.008)

# --- Battens: corner posts, wall studs, ceiling beams --------------------------------------
T = 0.05
for x in (X0 + T / 2, X1 - T / 2):
    for y in (Y0 + T / 2, Y1 - T / 2):
        box((x, y, (Z0 + Z1) / 2), (T, T, H), TRIM)
for x in (-1.45, -0.95):
    box((x, Y0 + T / 2, (Z0 + Z1) / 2), (0.07, T, H), TRIM, skip=("-y",))
    box((x, Y1 - T / 2, (Z0 + Z1) / 2), (0.07, T, H), TRIM, skip=("+y",))
for x in (-1.65, -0.75, 0.3):
    box((x, 0.0, Z1 - 0.035), (0.08, Y1 - Y0 - 2 * T, 0.07), TRIM, skip=("+z",))
# the doorway's reveal, from the new wall out to the original frame: jambs, lintel and a threshold
REVEAL = FRAME_Y - Y1
for side in (-1, 1):
    box((side * (DOOR_X[1] + 0.015), (Y1 + FRAME_Y) / 2, (Z0 + DOOR_TOP) / 2), (0.03, REVEAL, DOOR_TOP - Z0), TRIM)
box((0.0, (Y1 + FRAME_Y) / 2, DOOR_TOP + 0.015), (DOOR_X[1] - DOOR_X[0] + 0.06, REVEAL, 0.03), TRIM)
box((0.0, (Y1 + FRAME_Y - 0.03) / 2, Z0), (DOOR_X[1] - DOOR_X[0], REVEAL - 0.03, 0.024), TRIM)  # stops inside the frame, under the shut door

# --- Gadget bench against the rear wall -----------------------------------------------------
BENCH_DEPTH, BENCH_HALF, BENCH_H = 0.47, 0.6, 0.35
box((X0 + BENCH_DEPTH / 2, 0.0, Z0 + BENCH_H - 0.02), (BENCH_DEPTH, 2 * BENCH_HALF, 0.04), LIGHT, skip=("-x",))
box((X0 + BENCH_DEPTH - 0.02, 0.0, Z0 + (BENCH_H - 0.04) / 2), (0.04, 2 * BENCH_HALF, BENCH_H - 0.04), LIGHT, skip=("-x",))
for y in (-BENCH_HALF + 0.02, BENCH_HALF - 0.02):
    box((X0 + BENCH_DEPTH / 2, y, Z0 + (BENCH_H - 0.04) / 2), (BENCH_DEPTH - 0.04, 0.04, BENCH_H - 0.04), LIGHT, skip=("-x",))
# a pegboard plank over the bench, so the gadget corner reads as one
box((X0 + 0.012, 0.0, Z0 + BENCH_H + 0.35), (0.024, 2 * BENCH_HALF, 0.42), TRIM)

# --- Ceiling lamps: a block, a glowing bulb, a little wire cage -----------------------------
for lx in LAMPS_X:
    box((lx, 0.0, Z1 - 0.02), (0.13, 0.13, 0.04), DARK, skip=("+z",))
    bulb_c = Vector((lx, 0.0, Z1 - 0.085))
    ret = bmesh.ops.create_uvsphere(bm, u_segments=10, v_segments=6, radius=0.045)
    for v in ret["verts"]:
        v.co += bulb_c
    for f in {f for v in ret["verts"] for f in v.link_faces}:
        f.material_index = 1
        for loop in f.loops:
            loop[uv_layer].uv = (0.5, 0.5)
    for dx, dy in ((1, 1), (1, -1), (-1, 1), (-1, -1)):
        box((lx + dx * 0.05, dy * 0.05, Z1 - 0.085), (0.008, 0.008, 0.09), TRIM)
    box((lx, 0.0, Z1 - 0.132), (0.108, 0.008, 0.008), TRIM)
    box((lx, 0.0, Z1 - 0.132), (0.008, 0.108, 0.008), TRIM)

bmesh.ops.recalc_face_normals  # (windings are set per face above; not recomputed)
mesh = bpy.data.meshes.new("TrojanVanInterior")
bm.to_mesh(mesh)
bm.free()
mesh.materials.append(bpy.data.materials["TrojanVan"])
mesh.materials.append(bpy.data.materials["TrojanVanGlow"])
for p in mesh.polygons:
    p.use_smooth = False

old = bpy.data.objects.get("TrojanVanInterior")
if old:
    bpy.data.objects.remove(old)
interior = bpy.data.objects.new("TrojanVanInterior", mesh)
scn.collection.objects.link(interior)
for coll in van.users_collection:
    if interior.name not in coll.objects:
        coll.objects.link(interior)
interior.parent = rig
interior.matrix_parent_inverse = rig.matrix_world.inverted()
group = interior.vertex_groups.new(name="body")
group.add(range(len(mesh.vertices)), 1.0, "REPLACE")
mod = interior.modifiers.new("Armature", "ARMATURE")
mod.object = rig

# --- Remove the old bay bulb (it hung at head height) ----------------------------------------
bm = bmesh.new()
bm.from_mesh(van.data)
glow_index = [m.name for m in van.data.materials].index("TrojanVanGlow")
seed = [f for f in bm.faces if f.material_index == glow_index]
in_box = lambda co: abs(co.x) < 0.2 and abs(co.y - 0.25) < 0.2 and 1.55 < co.z < 2.088
island, stack = set(), [v for f in seed for v in f.verts]
while stack:
    v = stack.pop()
    if v in island or not in_box(v.co):
        continue
    island.add(v)
    stack.extend(e.other_vert(v) for e in v.link_edges)
removed = len(island)
bmesh.ops.delete(bm, geom=list(island), context="VERTS")
# The old bay was a small closet behind the door (quilted back wall at y = -0.25); the rest of the body was a
# closed shell with the chassis box inside it. Whatever stands inside the new bay goes: faces whose centre is
# well inside it. The outer skin (|y| > 1.03), the door frame and the closet's floor, ceiling and front wall,
# which sit just behind the new planks, stay.
inner = lambda c: X0 + 0.01 < c.x < X1 - 0.01 and Y0 + 0.01 < c.y < Y1 - 0.01 and Z0 + 0.005 < c.z < Z1 - 0.01
old_faces = [f for f in bm.faces if inner(f.calc_center_median())]
bmesh.ops.delete(bm, geom=old_faces, context="FACES")
removed_faces = len(old_faces)
# The lower body's side skin (y = 0.98, up to z = 1.05) runs across the bottom of the doorway: a knee-high
# step. Cut it at the jambs and the floor and take out the piece in the doorway; the rest stays.
skin = lambda f: abs(f.calc_center_median().y - 0.98) < 0.02 and abs(f.normal.y) > 0.9 and max(v.co.z for v in f.verts) < 1.1
for co, no in (((DOOR_X[0], 0, 0), (1, 0, 0)), ((DOOR_X[1], 0, 0), (1, 0, 0)), ((0, 0, Z0 - 0.015), (0, 0, 1))):
    faces = [f for f in bm.faces if skin(f)]
    geom = faces + list({e for f in faces for e in f.edges}) + list({v for f in faces for v in f.verts})
    bmesh.ops.bisect_plane(bm, geom=geom, plane_co=co, plane_no=no)
sill = [f for f in bm.faces if skin(f) and DOOR_X[0] < f.calc_center_median().x < DOOR_X[1] and f.calc_center_median().z > Z0 - 0.015]
bmesh.ops.delete(bm, geom=sill, context="FACES")
removed_faces += len(sill)
bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
bm.to_mesh(van.data)
bm.free()
print("removed old bulb verts:", removed, " old bay faces:", removed_faces, " interior faces:", len(mesh.polygons))

# --- Export ---------------------------------------------------------------------------------
if BLEND_OUT:
    bpy.ops.wm.save_as_mainfile(filepath=BLEND_OUT, compress=True)
scn.name = "TrojanVan"  # the glTF scene name, which Godot uses for the imported root
for ob in bpy.data.objects:
    ob.select_set(False)
for ob in (rig, van, interior):
    ob.select_set(True)
bpy.context.view_layer.objects.active = rig
bpy.ops.export_scene.gltf(filepath=GLB_OUT, export_format="GLB", use_selection=True, export_yup=True,
                          export_apply=False, export_animations=True, export_animation_mode="ACTIONS",
                          export_skins=True, export_morph=False, export_image_format="AUTO",
                          export_tangents=False, export_force_sampling=True)
print("exported", GLB_OUT)
