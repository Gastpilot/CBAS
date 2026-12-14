# Erzeugt CBAS/Media/Ring.tga: weisser, weicher Ring mit leichtem Innenschein (256x256, Alpha).
# CBAS faerbt ihn per SetVertexColor ein (Jaeger-Reichweitenring).
import sys
from PIL import Image, ImageDraw, ImageFilter, ImageChops
S = 1024
ring = Image.new("L", (S, S), 0)
d = ImageDraw.Draw(ring)
d.ellipse((40, 40, S - 40, S - 40), fill=255)
d.ellipse((96, 96, S - 96, S - 96), fill=0)
ring = ring.filter(ImageFilter.GaussianBlur(6))
glow = Image.new("L", (S, S), 0)
ImageDraw.Draw(glow).ellipse((96, 96, S - 96, S - 96), fill=46)
glow = glow.filter(ImageFilter.GaussianBlur(40))
inner = Image.new("L", (S, S), 0)
ImageDraw.Draw(inner).ellipse((96, 96, S - 96, S - 96), fill=255)
glow = ImageChops.multiply(glow, inner.filter(ImageFilter.GaussianBlur(4)))
alpha = ImageChops.lighter(ring, glow)
img = Image.new("RGBA", (S, S), (255, 255, 255, 0))
img.putalpha(alpha)
out = sys.argv[1] if len(sys.argv) > 1 else "CBAS/Media/Ring.tga"
img.resize((256, 256), Image.LANCZOS).save(out)
