"""Generate assets/fonts/DinerDigits-Bold.ttf (CC0 pixel-tabular HUD numerals)."""

from pathlib import Path
from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen


CELL = 50  # 14 rows * 50 = 700 capHeight (matches PixelifySans-Bold)
GRID_H = 14
ASCENT = 920
DESCENT = -280
UPEM = 1000

GLYPHS: dict[str, tuple[int, list[str]]] = {
    " ": (350, []),
    "0": (
        600,
        [
            "..######..",
            ".########.",
            "###....###",
            "##......##",
            "##......##",
            "##......##",
            "##......##",
            "##......##",
            "##......##",
            "##......##",
            "##......##",
            "###....###",
            ".########.",
            "..######..",
        ],
    ),
    "1": (
        600,
        [
            "....####..",
            "...#####..",
            "..######..",
            ".###..##..",
            ".##...##..",
            "......##..",
            "......##..",
            "......##..",
            "......##..",
            "......##..",
            "......##..",
            "......##..",
            ".########.",
            ".########.",
        ],
    ),
    "2": (
        600,
        [
            ".########.",
            "##########",
            "##......##",
            "........##",
            "........##",
            ".......###",
            ".....####.",
            "...#####..",
            "..#####...",
            ".###......",
            "##........",
            "##........",
            "##########",
            "##########",
        ],
    ),
    "3": (
        600,
        [
            ".########.",
            "##########",
            "##......##",
            "........##",
            "........##",
            "........##",
            "...######.",
            "...######.",
            "........##",
            "........##",
            "........##",
            "##......##",
            "##########",
            ".########.",
        ],
    ),
    "4": (
        600,
        [
            ".....###..",
            "....####..",
            "...#####..",
            "..###.##..",
            ".##...##..",
            "##....##..",
            "##....##..",
            "##########",
            "##########",
            "......##..",
            "......##..",
            "......##..",
            "......##..",
            "......##..",
        ],
    ),
    "5": (
        600,
        [
            "##########",
            "##########",
            "##........",
            "##........",
            "##........",
            "##........",
            "#########.",
            "##########",
            "........##",
            "........##",
            "........##",
            "##......##",
            "##########",
            ".########.",
        ],
    ),
    "6": (
        600,
        [
            "..#######.",
            ".########.",
            "###.......",
            "##........",
            "##........",
            "##........",
            "#########.",
            "##########",
            "##......##",
            "##......##",
            "##......##",
            "###....###",
            ".########.",
            "..######..",
        ],
    ),
    "7": (
        600,
        [
            "##########",
            "##########",
            "##......##",
            "##.....###",
            ".......##.",
            "......##..",
            ".....###..",
            "....###...",
            "...###....",
            "...##.....",
            "..###.....",
            "..##......",
            "..##......",
            "..##......",
        ],
    ),
    "8": (
        600,
        [
            ".########.",
            "##########",
            "##......##",
            "##......##",
            "##......##",
            "###....###",
            ".########.",
            ".########.",
            "###....###",
            "##......##",
            "##......##",
            "##......##",
            "##########",
            ".########.",
        ],
    ),
    "9": (
        600,
        [
            "..######..",
            ".########.",
            "###....###",
            "##......##",
            "##......##",
            "##......##",
            "##########",
            ".#########",
            "........##",
            "........##",
            "........##",
            ".......###",
            ".########.",
            ".#######..",
        ],
    ),
    "#": (
        600,
        [
            "..........",
            "..##..##..",
            "..##..##..",
            ".########.",
            ".########.",
            "..##..##..",
            "..##..##..",
            "..##..##..",
            ".########.",
            ".########.",
            "..##..##..",
            "..##..##..",
            "..........",
            "..........",
        ],
    ),
    ":": (
        300,
        [
            "....",
            "....",
            "....",
            ".##.",
            ".##.",
            "....",
            "....",
            "....",
            "....",
            ".##.",
            ".##.",
            "....",
            "....",
            "....",
        ],
    ),
    ".": (
        300,
        [
            "....",
            "....",
            "....",
            "....",
            "....",
            "....",
            "....",
            "....",
            "....",
            "....",
            "....",
            "....",
            ".##.",
            ".##.",
        ],
    ),
    ",": (
        300,
        [
            "....",
            "....",
            "....",
            "....",
            "....",
            "....",
            "....",
            "....",
            "....",
            "....",
            "....",
            ".##.",
            ".##.",
            "##..",
        ],
    ),
    "/": (
        500,
        [
            "......##",
            "......##",
            ".....##.",
            ".....##.",
            "....##..",
            "....##..",
            "...##...",
            "...##...",
            "..##....",
            "..##....",
            ".##.....",
            ".##.....",
            "##......",
            "##......",
        ],
    ),
    "%": (
        650,
        [
            ".###......#",
            "##.##....##",
            "##.##...##.",
            ".###...##..",
            "......##...",
            ".....##....",
            "....##.....",
            "...##......",
            "..##...###.",
            ".##...##.##",
            "##....##.##",
            "#......###.",
            "...........",
            "...........",
        ],
    ),
    "-": (
        500,
        [
            "........",
            "........",
            "........",
            "........",
            "........",
            "........",
            "########",
            "########",
            "........",
            "........",
            "........",
            "........",
            "........",
            "........",
        ],
    ),
    "+": (
        550,
        [
            ".........",
            ".........",
            ".........",
            "...###...",
            "...###...",
            "...###...",
            "#########",
            "#########",
            "...###...",
            "...###...",
            "...###...",
            ".........",
            ".........",
            ".........",
        ],
    ),
    "!": (
        320,
        [
            ".##.",
            ".##.",
            ".##.",
            ".##.",
            ".##.",
            ".##.",
            ".##.",
            ".##.",
            ".##.",
            "....",
            "....",
            "....",
            ".##.",
            ".##.",
        ],
    ),
    "×": (
        550,
        [
            ".........",
            ".........",
            ".........",
            "##.....##",
            "###...###",
            ".###.###.",
            "..#####..",
            "..#####..",
            ".###.###.",
            "###...###",
            "##.....##",
            ".........",
            ".........",
            ".........",
        ],
    ),
}

GLYPH_NAMES = {
    " ": "space",
    "0": "zero",
    "1": "one",
    "2": "two",
    "3": "three",
    "4": "four",
    "5": "five",
    "6": "six",
    "7": "seven",
    "8": "eight",
    "9": "nine",
    "#": "numbersign",
    ":": "colon",
    ".": "period",
    ",": "comma",
    "/": "slash",
    "%": "percent",
    "-": "hyphen",
    "+": "plus",
    "!": "exclam",
    "×": "multiply",
}


def trace_contours(rows: list[str]) -> list[list[tuple[int, int]]]:
    if not rows:
        return []
    h = len(rows)
    w = len(rows[0])

    def filled(gx: int, gy: int) -> bool:
        if gx < 0 or gx >= w or gy < 0 or gy >= h:
            return False
        # rows[0] is top (gy = h - 1), rows[h - 1] is bottom (gy = 0)
        return rows[h - 1 - gy][gx] == "#"

    # Directed boundary edges keeping filled cell to the right (CW outer, CCW hole)
    edges: dict[tuple[int, int], list[tuple[int, int]]] = {}

    def add_edge(a: tuple[int, int], b: tuple[int, int]) -> None:
        edges.setdefault(a, []).append(b)

    for gy in range(h):
        for gx in range(w):
            if not filled(gx, gy):
                continue
            if not filled(gx, gy + 1):
                add_edge((gx, gy + 1), (gx + 1, gy + 1))
            if not filled(gx + 1, gy):
                add_edge((gx + 1, gy + 1), (gx + 1, gy))
            if not filled(gx, gy - 1):
                add_edge((gx + 1, gy), (gx, gy))
            if not filled(gx - 1, gy):
                add_edge((gx, gy), (gx, gy + 1))

    contours: list[list[tuple[int, int]]] = []
    while edges:
        start = min(edges.keys())
        pts: list[tuple[int, int]] = []
        curr = start
        prev_dir = (0, 1)
        while True:
            pts.append(curr)
            candidates = edges[curr]
            if len(candidates) == 1:
                nxt = candidates.pop()
            else:
                # Prefer turning right (keeping filled interior on right)
                right_dir = (prev_dir[1], -prev_dir[0])
                best_idx = 0
                for idx, cand in enumerate(candidates):
                    d = (cand[0] - curr[0], cand[1] - curr[1])
                    if d == right_dir:
                        best_idx = idx
                        break
                nxt = candidates.pop(best_idx)
            if not candidates:
                del edges[curr]
            prev_dir = (nxt[0] - curr[0], nxt[1] - curr[1])
            curr = nxt
            if curr == start:
                break

        # Simplify collinear vertices
        simplified: list[tuple[int, int]] = []
        n = len(pts)
        for i in range(n):
            p0 = pts[(i - 1) % n]
            p1 = pts[i]
            p2 = pts[(i + 1) % n]
            d1 = (p1[0] - p0[0], p1[1] - p0[1])
            d2 = (p2[0] - p1[0], p2[1] - p1[1])
            if d1 != d2:
                simplified.append(p1)
        if len(simplified) >= 3:
            contours.append(simplified)
    return contours


def build_font(out_path: Path) -> None:
    glyph_order = [".notdef"] + [GLYPH_NAMES[ch] for ch in GLYPHS]
    fb = FontBuilder(UPEM, isTTF=True)
    fb.setupGlyphOrder(glyph_order)

    cmap = {ord(ch): GLYPH_NAMES[ch] for ch in GLYPHS}
    fb.setupCharacterMap(cmap)

    pen_map = {}
    metrics = {}

    # .notdef empty box
    notdef_pen = TTGlyphPen(None)
    notdef_pen.moveTo((100, 0))
    notdef_pen.lineTo((100, 700))
    notdef_pen.lineTo((500, 700))
    notdef_pen.lineTo((500, 0))
    notdef_pen.closePath()
    notdef_pen.moveTo((150, 50))
    notdef_pen.lineTo((450, 50))
    notdef_pen.lineTo((450, 650))
    notdef_pen.lineTo((150, 650))
    notdef_pen.closePath()
    pen_map[".notdef"] = notdef_pen.glyph()
    metrics[".notdef"] = (600, 100)

    for ch, (advance, rows) in GLYPHS.items():
        name = GLYPH_NAMES[ch]
        pen = TTGlyphPen(None)
        if not rows:
            pen_map[name] = pen.glyph()
            metrics[name] = (advance, 0)
            continue
        w = len(rows[0])
        x_off = (advance - w * CELL) // 2
        contours = trace_contours(rows)
        min_x = advance
        for contour in contours:
            px0, py0 = contour[0]
            min_x = min(min_x, x_off + px0 * CELL)
            pen.moveTo((x_off + px0 * CELL, py0 * CELL))
            for px, py in contour[1:]:
                vx = x_off + px * CELL
                min_x = min(min_x, vx)
                pen.lineTo((vx, py * CELL))
            pen.closePath()
        pen_map[name] = pen.glyph()
        metrics[name] = (advance, min_x if contours else 0)

    fb.setupGlyf(pen_map)
    fb.setupHorizontalMetrics(metrics)
    fb.setupHorizontalHeader(ascent=ASCENT, descent=DESCENT)
    fb.setupNameTable(
        {
            "familyName": "DinerDigits",
            "styleName": "Bold",
            "uniqueFontIdentifier": "DinerDigits-Bold-1.0",
            "fullName": "DinerDigits Bold",
            "version": "Version 1.0",
            "psName": "DinerDigits-Bold",
            "licenseDescription": "CC0 1.0 Universal (Public Domain)",
        }
    )
    fb.setupOS2(
        sTypoAscender=ASCENT,
        sTypoDescender=DESCENT,
        sTypoLineGap=0,
        usWinAscent=ASCENT,
        usWinDescent=abs(DESCENT),
        sxHeight=500,
        sCapHeight=700,
        fsType=0,
    )
    fb.setupPost()
    out_path.parent.mkdir(parents=True, exist_ok=True)
    fb.save(out_path)


if __name__ == "__main__":
    build_font(Path("assets/fonts/DinerDigits-Bold.ttf"))
    print("Generated assets/fonts/DinerDigits-Bold.ttf")
