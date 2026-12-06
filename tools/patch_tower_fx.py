"""Patch the remnawave tower's looping beam effect (FX_R_Common_Tower_Loop_01) in place.

  python -I patch_tower_fx.py <vanilla Zen package> <variant> <output .uasset>
  python -I patch_tower_fx.py --check <vanilla Zen package>

The input is the game's own IoStore package for
/Game/Effect/Resident/Particle/Common/FX_R_Common_Tower_Loop_01, as `retoc get` writes it (a single-file Zen package,
84,566 bytes on 1.005). Every change keeps the size: the package is the game's, byte for byte, apart from the values below.
Each change is found by its content, must match exactly once, and is checked after writing.

The effect is a Niagara system with three emitters:
  Line_Main  ribbon renderer, BeamStart/BeamEnd: the tall beam
  Line005    sprite renderer (sprites along a line)
  Point_VF   sprite renderer, spawned from Line_Main's particles: the sparkles along the beam (seen in game,
             turn 1: with only the first two off, a column of sparkles stayed where the beam was)
and two system colours, System._Beam_Color_001 and _002, each sampled from a colour curve whose look-up table (RGBA
samples) is stored in the system spawn script.

Variants:
  nobeam     all three emitters draw nothing (their renderer references are set to null): no beam, no sparkles
  faint      both beam colour tables scaled to 25 % (RGB; alpha kept)
"""
import hashlib
import struct
import sys

KNOWN_VANILLA = {
    # Epic 1.005 (1.005_2026_0528_2133), pakchunk3-WindowsNoEditor, chunk 0cc47bbdf3cd3b0800000002
    # Steam 1.005: the same package, byte for byte (checked 2026-12-06).
    "a8a87d65db751efb0f77b74a465153c962ba8a7ac96c0e5b2332e26c35656f64": "epic-1.005",
}

# Emitter name -> its renderer's export index (Zen export map, 1-based FPackageIndex).
RENDERERS = {"Line_Main": 8, "Line005": 17, "Point_VF": 18}

# The two beam colour look-up tables: (float count, min time, 1/time range, samples - 1) as stored before the floats.
BEAM_COLOUR_LUTS = [(72, 0.5, 2.0, 17.0), (164, 1.0, 1.0, 40.0)]

VARIANTS = {
    "nobeam": {"null_renderers": ["Line_Main", "Line005", "Point_VF"], "colour_scale": None},
    "faint": {"null_renderers": [], "colour_scale": 0.25},
}


def fstring(s):
    data = s.encode("ascii") + b"\0"
    return struct.pack("<i", len(data)) + data


def find_once(buf, pattern, what):
    at = buf.find(pattern)
    if at < 0 or buf.find(pattern, at + 1) >= 0:
        raise SystemExit("%s: expected exactly one match, found %d" % (what, buf.count(pattern)))
    return at


def null_renderer(buf, emitter):
    # UniqueEmitterName (FString) is followed by RendererProperties: int32 count 1, int32 export index.
    pattern = fstring(emitter) + struct.pack("<ii", 1, RENDERERS[emitter])
    at = find_once(buf, pattern, "renderer of " + emitter) + len(pattern) - 4
    struct.pack_into("<i", buf, at, 0)
    return at


def lut_header(count, min_time, inv_range, samples_m1):
    return struct.pack("<iii3f", count, count, 0, min_time, inv_range, samples_m1) + b"\xff\xff\xff\xff" + struct.pack("<i", 1)


def scale_lut(buf, spec, factor):
    count = spec[0]
    if count % 4:
        raise SystemExit("colour table of %d floats is not RGBA" % count)
    start = find_once(buf, lut_header(*spec), "beam colour table %r" % (spec,)) + 32
    values = list(struct.unpack_from("<%df" % count, buf, start))
    for i in range(count):
        if i % 4 != 3:  # keep alpha
            values[i] *= factor
    struct.pack_into("<%df" % count, buf, start, *values)
    return start


def main():
    if len(sys.argv) == 3 and sys.argv[1] == "--check":
        digest = hashlib.sha256(open(sys.argv[2], "rb").read()).hexdigest()
        if digest not in KNOWN_VANILLA:
            raise SystemExit("unknown input %s" % digest)
        print("input %s (%s), unchanged" % (digest, KNOWN_VANILLA[digest]))
        return
    if len(sys.argv) != 4 or sys.argv[2] not in VARIANTS:
        raise SystemExit(__doc__)
    src, variant, out = sys.argv[1:]
    data = open(src, "rb").read()
    digest = hashlib.sha256(data).hexdigest()
    if digest not in KNOWN_VANILLA:
        raise SystemExit("unknown input %s: not a vanilla FX_R_Common_Tower_Loop_01 we have patched before" % digest)
    buf = bytearray(data)
    spec = VARIANTS[variant]
    changes = []
    for emitter in spec["null_renderers"]:
        changes.append(("renderer %s -> null" % emitter, null_renderer(buf, emitter), 4))
    if spec["colour_scale"] is not None:
        for lut in BEAM_COLOUR_LUTS:
            changes.append(("beam colour table %d x%g" % (lut[0], spec["colour_scale"]),
                            scale_lut(buf, lut, spec["colour_scale"]), lut[0] * 4))
    if len(buf) != len(data):
        raise SystemExit("size changed")
    # Every byte outside the listed changes must be the game's.
    allowed = set()
    for _, at, size in changes:
        allowed.update(range(at, at + size))
    diff = [i for i in range(len(buf)) if buf[i] != data[i]]
    if not diff or any(i not in allowed for i in diff):
        raise SystemExit("unexpected bytes changed")
    with open(out, "wb") as f:
        f.write(buf)
    print("input %s (%s)" % (digest, KNOWN_VANILLA[digest]))
    for what, at, size in changes:
        print("  %-36s at %6d (%d bytes)" % (what, at, size))
    print("output %s %s, %d bytes differ" % (out, hashlib.sha256(buf).hexdigest(), len(diff)))


if __name__ == "__main__":
    main()
