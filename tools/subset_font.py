"""把 Noto Sans SC 变量字体裁成游戏用到的子集，供 Web 端内置使用。"""
import glob
import io
import os
import sys

from fontTools import subset
from fontTools.ttLib import TTFont
from fontTools.varLib.instancer import instantiateVariableFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = sys.argv[1]
OUT = sys.argv[2]

chars = set()
for pat in ("scripts/*.gd", "scenes/*.tscn", "*.md"):
    for path in glob.glob(os.path.join(ROOT, pat)):
        with open(path, encoding="utf-8", errors="ignore") as fh:
            chars.update(fh.read())

# GB2312 一级汉字 3755 个，兜底未直接出现在代码里的文案
for hi in range(0xB0, 0xD8):
    for lo in range(0xA1, 0xFF):
        try:
            chars.add(bytes([hi, lo]).decode("gb2312"))
        except UnicodeDecodeError:
            pass
for code in range(0x20, 0x7F):
    chars.add(chr(code))
chars.update("，。、；：？！（）【】《》“”‘’…—·°×÷←→↑↓▲●◆◈▰✚✎■□")

unicodes = sorted(ord(c) for c in chars if c.strip())
font = TTFont(SRC)
print("axes:", [a.axisTag for a in font["fvar"].axes] if "fvar" in font else None)
inst = instantiateVariableFont(font, {"wght": 450})
opt = subset.Options()
opt.layout_features = ["*"]
opt.name_IDs = ["*"]
opt.notdef_outline = True
opt.glyph_names = False
sub = subset.Subsetter(opt)
sub.populate(unicodes=unicodes)
sub.subset(inst)
inst.save(OUT)
print("glyphs:", len(inst.getGlyphOrder()), "size:", os.path.getsize(OUT))