"""Materials of the game: python -B tools/sky/materials.py -> art/materials/*.material"""
import os

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "art", "materials")
VEC = {
    "time": (0, 1, 0, 0), "sun_dir": (-0.45, 0.72, 0.53, 0), "sun_color": (1, 0.93, 0.80, 1), "sky_top": (0.10, 0.30, 0.85, 1), "sky_mid": (0.45, 0.72, 1, 1),
    "back": (0.2, 0.3, 0.5, 1), "amb_sky": (0.62, 0.74, 1, 0.22), "amb_ground": (0.56, 0.48, 0.46, 1),
    "sky_a": (0.16, 0.46, 0.92, 1), "sky_b": (0.62, 0.88, 1, 1), "sky_c": (0.86, 0.95, 1, 1), "sun_disc": (1, 0.94, 0.72, 0.07), "sun_at": (0.72, 0.80, 0, 0),
    "cloud_lit": (1, 0.98, 0.94, 1), "cloud_dim": (0.62, 0.72, 0.92, 1), "aspect": (1.78, 0, 0, 0),
}


def const(kind, name):
    if name in ("mtx_view", "mtx_proj"):
        return '%s_constants {\n  name: "%s"\n  type: CONSTANT_TYPE_%s\n}\n' % (kind, name, name[4:].upper().replace("PROJ", "PROJECTION"))
    return '%s_constants {\n  name: "%s"\n  type: CONSTANT_TYPE_USER\n  value {\n    x: %g\n    y: %g\n    z: %g\n    w: %g\n  }\n}\n' % ((kind, name) + tuple(VEC[name]))


def attr(name, v):
    return ('attributes {\n  name: "%s"\n  semantic_type: SEMANTIC_TYPE_NONE\n  double_values {\n%s  }\n  data_type: TYPE_FLOAT\n  vector_type: VECTOR_TYPE_VEC4\n'
            '  step_function: VERTEX_STEP_FUNCTION_INSTANCE\n}\n') % (name, "".join("    v: %g\n" % q for q in v))


def material(name, tag, vp, fp, vs, fs, attrs, sampler=None):
    s = 'name: "%s"\ntags: "%s"\nvertex_program: "/art/materials/%s.vp"\nfragment_program: "/art/materials/%s.fp"\nvertex_space: VERTEX_SPACE_LOCAL\n' % (name, tag, vp, fp)
    s += "".join(const("vertex", n) for n in vs) + "".join(const("fragment", n) for n in fs)
    if sampler:
        s += 'samplers {\n  name: "%s"\n  wrap_u: WRAP_MODE_CLAMP_TO_EDGE\n  wrap_v: WRAP_MODE_CLAMP_TO_EDGE\n  filter_min: FILTER_MODE_MIN_LINEAR\n  filter_mag: FILTER_MODE_MAG_LINEAR\n}\n' % sampler
    s += "".join(attr(n, v) for n, v in attrs)
    open(os.path.join(ROOT, name + ".material"), "w", newline="\n").write(s)


CAM = ["mtx_view", "mtx_proj"]
LIT = ["sun_dir", "sun_color", "sky_top", "sky_mid", "back", "amb_sky", "amb_ground", "sky_b"]
P = [("paint1", (1, 1, 1, 1)), ("paint2", (1, 1, 1, 1)), ("tint", (1, 1, 1, 0)), ("anim", (0, 0, 0, 0))]
FLAT = [("tint", (1, 1, 1, 1)), ("anim", (12, 0, 1, 0))]
material("hero", "model", "hero", "hero", CAM + ["time"], LIT, P)
material("thing", "model", "thing", "hero", CAM + ["time"], LIT, P)
material("cloud", "cloud", "cloud", "cloud", CAM + ["time"], ["cloud_lit", "cloud_dim", "sky_b", "sky_c", "sun_disc", "sun_at", "aspect"], [("tint", (0, 0.2, 1, 0))], "sheet")
material("sky", "sky", "sky", "sky", [], ["time", "sky_a", "sky_b", "sky_c", "sun_disc", "sun_at"], [("tint", (1.78, 0.34, 0, 0))])
material("light", "glow", "disc", "disc", CAM, ["time"], FLAT)
material("back", "back", "back", "back", CAM, ["time"], [("tint", (0.3, 0.4, 0.9, 1))])
material("shadow", "shadow", "shadow", "shadow", CAM, [], [("tint", (0.04, 0.04, 0.12, 0.6))])
