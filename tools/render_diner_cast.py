"""Render the six original diner customer atlases (two dozen 32?40 cells each)."""
from pathlib import Path
import argparse
import struct
import zlib

W, H = 32, 40
INK = "#211a22"
CAST = {
    "student": ("#cc8e67", "#ecc09a", "#4d302d", "#9c583f", "#6075ad", "#849dde", "#f2bd58"),
    "florist": ("#a9644c", "#d08964", "#462639", "#765074", "#3b8170", "#79b394", "#e69f9f"),
    "cyclist": ("#bd7659", "#e3a383", "#4c2634", "#594656", "#c8583d", "#ff9465", "#ffe5a1"),
    "baker": ("#c28367", "#efb691", "#402721", "#7b4c38", "#738fa3", "#a8c2c5", "#fff2d0"),
    "grandparent": ("#9a614b", "#cc946b", "#ddd3bc", "#f8e9ce", "#76527e", "#ad7eae", "#f6cf76"),
    "office": ("#ac7456", "#d49f7b", "#302933", "#584456", "#557582", "#96b2b4", "#ed8759"),
}
OUTPUT = Path(__file__).resolve().parents[1] / "assets" / "characters" / "diner_cast"


def png(path, width, height, image):
    def chunk(kind, data):
        return struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data))

    scan = b"".join(b"\0" + image[y * width * 4:(y + 1) * width * 4] for y in range(height))
    path.write_bytes(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", width, height, 8, 6, 0, 0, 0))
                     + chunk(b"IDAT", zlib.compress(scan, 9)) + chunk(b"IEND", b""))


class Frame:
    def __init__(self):
        self.data = bytearray(W * H * 4)

    def pixel(self, x, y, color):
        if 0 <= x < W and 0 <= y < H:
            offset = (y * W + x) * 4
            self.data[offset:offset + 4] = bytes.fromhex(color[1:]) + b"\xff"

    def rect(self, x, y, w, h, color):
        for j in range(y, y + h):
            for i in range(x, x + w):
                self.pixel(i, j, color)

    def polygon(self, points, color):
        # Scan at pixel centers so every edge stays crisp at native scale.
        for y in range(min(y for _, y in points), max(y for _, y in points)):
            hits = []
            for (x1, y1), (x2, y2) in zip(points, points[1:] + points[:1]):
                scan = y + .5
                if min(y1, y2) <= scan < max(y1, y2):
                    hits.append(x1 + (scan - y1) * (x2 - x1) / (y2 - y1))
            hits.sort()
            for left, right in zip(hits[::2], hits[1::2]):
                for x in range(W):
                    if left <= x + .5 < right:
                        self.pixel(x, y, color)

    def mirrored(self):
        frame = Frame()
        for y in range(H):
            for x in range(W):
                target, source = (y * W + x) * 4, (y * W + W - x - 1) * 4
                frame.data[target:target + 4] = self.data[source:source + 4]
        return frame


def draw(person, direction, step=0, seated=False, mood="idle", dip=0):
    skin, glow, hair, sheen, shirt, light, accent = CAST[person]
    f = Frame()
    side = direction in ("left", "right")
    back = direction == "up"
    bob = (1 if step in (1, 3) else 0) if not seated else dip
    stature = {"grandparent": 2, "office": -2, "baker": -1}.get(person, 0)
    head = 5 + bob + stature
    torso = 21 + bob + (3 if seated else 0)
    r, p = f.rect, f.polygon

    if seated:
        p([(10, 28), (19, 28), (24, 29), (25, 31), (24, 36), (27, 37),
           (27, 39), (20, 39), (19, 37), (19, 34), (12, 35), (9, 33)], INK)
        p([(11, 29), (19, 29), (23, 30), (23, 33), (22, 35), (20, 34), (13, 34), (11, 32)], "#484255")
        r(21, 34, 3, 3, "#322e42")
        r(22, 37, 4, 1, accent)
    else:
        stride = [-2, 0, 2, 0][step]
        foot_y = 35
        if side:
            # One planted foot keeps the same baseline on both alternating contacts.
            for idx, x in enumerate([12 - stride, 17 + stride]):
                lift = int((step == 1 and idx == 0) or (step == 3 and idx == 1))
                r(x, 30, 5, 8 - lift, INK)
                r(x + 1, 31, 3, 4 - lift, "#4b4558")
                r(x + 2, foot_y - lift, 4, 2, accent if idx == 1 else "#514b54")
        else:
            for idx, x in enumerate([10, 17]):
                lift = 2 if (idx == 0 and step == 0) or (idx == 1 and step == 2) else 0
                r(x, 30, 6, 8 - lift, INK)
                r(x + 1, 31, 4, 4 - lift, "#4b4558")
                r(x + 1, 36 - lift, 4, 1, accent)

    if person == "student":
        p([(7, torso), (13, torso), (14, torso + 10), (7, torso + 11), (5, torso + 8), (5, torso + 3)], INK)
        r(6, torso + 3, 4, 6, "#be823f")
        r(7, torso + 4, 3, 1, accent)
    if not seated:
        # Lay the far arm under the shirt. Its phase opposes the nearby foot.
        swing = [2, 0, -2, 0][step]
        side_swing = swing if side else 0
        far_y = torso + 2 + (0 if side else swing)
        p([(10, torso), (13, torso + 2), (10 + side_swing, far_y + 6),
           (8 + side_swing, far_y + 9), (4 + side_swing, far_y + 8),
           (4 + side_swing, far_y + 4), (6, torso + 2)], INK)
        r(6 + side_swing, far_y + 3, 3, 3, shirt)
        r(5 + side_swing, far_y + 6, 3, 2, skin)
        r(6 + side_swing, far_y + 6, 2, 1, glow)
    p([(11, torso - 1), (20, torso - 1), (23, torso + 2), (23, torso + 8),
       (20, torso + 10), (10, torso + 9), (8, torso + 7), (8, torso + 2)], INK)
    p([(11, torso), (19, torso), (21, torso + 2), (21, torso + 7),
       (19, torso + 8), (11, torso + 8), (10, torso + 6), (10, torso + 2)], shirt)
    r(11, torso + 2, 3, 4, light)
    if person == "office" and not back:
        p([(17, torso + 1), (20, torso + 1), (18, torso + 3), (19, torso + 7), (17, torso + 8), (16, torso + 6)], accent)
    if person == "baker":
        r(13, torso + 2, 7, 6, accent)
        r(14, torso + 4, 4, 1, "#cfa395")
    if person == "cyclist":
        r(14, torso + 3, 7, 2, accent)
    if person == "grandparent":
        r(16, torso + 4, 1, 4, accent)
    if person == "florist":
        r(16, torso + 2, 5, 5, "#eadbb5")
        r(17, torso + 3, 3, 1, accent)
    if seated:
        p([(11, torso + 1), (14, torso + 1), (16, torso + 4), (21, torso + 3),
           (25, torso + 3), (26, torso + 5), (24, torso + 7), (16, torso + 8),
           (12, torso + 7), (10, torso + 5)], INK)
        p([(11, torso + 2), (14, torso + 2), (16, torso + 5), (15, torso + 7),
           (12, torso + 6)], light)
        r(16, torso + 5, 2, 2, shirt)
        r(18, torso + 5, 4, 2, skin)
        r(22, torso + 4, 3, 2, glow)
    else:
        arm = torso + (0 if side else -swing)
        elbow = 24 - side_swing
        hand = elbow + (2 if side else 0)
        p([(19, torso), (22, torso), (elbow + 2, arm + 4), (hand + 2, arm + 7),
           (hand + 1, arm + 10), (hand - 3, arm + 10), (elbow - 2, arm + 7),
           (19, torso + 5)], INK)
        p([(20, torso + 1), (22, torso + 1), (elbow + 1, arm + 4),
           (elbow, arm + 6), (elbow - 2, arm + 5), (20, torso + 4)], light)
        r(elbow - 1, arm + 6, 2, 1, shirt)
        r(hand - 2, arm + 7, 3, 2, skin)
        r(hand - 1, arm + 7, 2, 1, glow)

    # Keep eyes (and profile accessories) intact above the tabletop.
    p([(11, head), (21, head), (25, head + 3), (26, head + 10),
       (25, head + 15), (22, head + 18), (12, head + 17), (8, head + 14), (7, head + 6)], INK)
    if back:
        p([(11, head + 1), (21, head + 1), (24, head + 4), (24, head + 14),
           (21, head + 16), (12, head + 16), (9, head + 13), (9, head + 5)], hair)
        r(12, head + 3, 9, 2, sheen)
    else:
        p([(11, head + 3), (21, head + 3), (24, head + 6), (24, head + 14),
           (22, head + 16), (13, head + 16), (10, head + 13), (9, head + 7)], skin)
        p([(15, head + 5), (22, head + 6), (24, head + 9), (24, head + 13),
           (22, head + 15), (15, head + 15), (13, head + 12), (13, head + 7)], glow)
        p([(11, head + 1), (21, head + 1), (24, head + 4), (24, head + 7),
           (19, head + 6), (15, head + 8), (12, head + 8), (11, head + 12), (9, head + 10), (9, head + 5)], hair)
        r(12, head + 2, 8, 2, sheen)
        eyes = [16, 22] if side else [12, 19]
        for eye in eyes:
            r(eye, head + 10, 2, 1 if mood == "blink" else 3, INK)
        if side:
            r(24, head + 11, 2, 2, glow)
        mouth = 20 if side else 15
        r(mouth, head + 14, 2, 1, "#8d4543" if mood != "angry" else INK)
        if mood == "happy":
            r(mouth - 2, head + 13, 6, 1, "#8d4543")
            r(mouth, head + 14, 3, 1, "#fff4db")
        if mood == "angry":
            r(eyes[0] - 1, head + 9, 3, 1, INK)
            r(eyes[1], head + 9, 3, 1, INK)
        if not side:
            r(14, torso + 1, 4, 1, light)
        if person == "grandparent":
            for eye in eyes:
                r(eye - 1, head + 9, 4, 1, "#624b58")
                r(eye - 1, head + 13, 4, 1, "#624b58")
                r(eye - 1, head + 10, 1, 3, "#624b58")
                r(eye + 2, head + 10, 1, 3, "#624b58")
            r(eyes[0] + 3, head + 10, 2, 1, "#624b58")
    if person == "florist":
        p([(9, head + 3), (13, head), (21, head), (25, head + 4), (25, head + 7),
           (20, head + 6), (14, head + 8), (13, head + 15), (8, head + 18), (7, head + 13)], hair)
        r(12, head + 3, 8, 2, accent)
        r(9, head + 13, 3, 3, sheen)
    if person == "cyclist":
        p([(7, head + 4), (9, head), (18, head - 2), (24, head - 1), (27, head + 3),
           (27, head + 7), (18, head + 8), (8, head + 7)], INK)
        p([(9, head + 4), (11, head + 1), (19, head), (24, head + 1), (26, head + 4),
           (25, head + 6), (10, head + 6)], light)
        r(15, head + 2, 7, 1, accent)
        r(19, head + 8, 1, 6, shirt)
    if person == "baker":
        p([(9, head + 4), (8, head + 1), (11, head - 1), (14, head - 1), (15, head - 2),
           (21, head - 2), (24, head), (25, head + 4)], INK)
        r(10, head + 1, 13, 3, accent)
        r(13, head, 7, 2, "#fffbeb")
    if person == "grandparent":
        r(8, head + 3, 5, 4, hair)
        r(9, head + 3, 2, 2, sheen)
    if person == "office":
        p([(10, head + 2), (12, head - 1), (22, head), (24, head + 4),
           (21, head + 4), (17, head + 3), (13, head + 5)], hair)
        r(14, head + 1, 6, 1, sheen)

    return f.mirrored() if direction == "left" else f


def render(person):
    frames = [draw(person, direction, step) for direction in ("down", "right", "left", "up") for step in range(4)]
    frames += [draw(person, side, seated=True, mood=mood) for mood in ("idle", "blink", "happy", "angry")
               for side in ("right", "left")]
    frames += [draw(person, side, seated=True, dip=-2) for side in ("right", "left")]
    frames += [draw(person, "down", mood=mood) for mood in ("happy", "angry")]
    width = W * 7
    blob = bytearray(width * H * 4 * 4)
    for index, frame in enumerate(frames):
        for y in range(H):
            at = ((index // 7 * H + y) * width + index % 7 * W) * 4
            blob[at:at + W * 4] = frame.data[y * W * 4:(y + 1) * W * 4]
    png(OUTPUT / f"{person}.png", width, H * 4, blob)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--pilot", action="store_true", help="Render just the first customer.")
    args = parser.parse_args()
    OUTPUT.mkdir(parents=True, exist_ok=True)
    for name in (["student"] if args.pilot else CAST):
        render(name)
