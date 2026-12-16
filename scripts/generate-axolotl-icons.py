from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "src-tauri" / "icons"
OUT.mkdir(parents=True, exist_ok=True)

def draw(size: int) -> Image.Image:
    scale = size / 256
    im = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    def coords(xy):
        return tuple(round(v * scale) for v in xy)
    def box(xy, fill, radius=0):
        d.rounded_rectangle(coords(xy), radius=max(1, round(radius*scale)), fill=fill)
    def ellipse(xy, fill):
        d.ellipse(coords(xy), fill=fill)
    def line(points, fill, width):
        d.line([(round(x*scale),round(y*scale)) for x,y in points], fill=fill, width=max(1,round(width*scale)), joint="curve")
    box((4,4,252,252),(35,23,53,255),58)
    ellipse((27,27,229,229),(74,47,103,255))
    for side in (-1,1):
        x=128+side*75
        for k in range(3):
            y=102+k*22
            line([(x,y),(x+side*25,y-16),(x+side*31,y-1)],(244,164,225,255),10)
        line([(x,120),(x+side*27,139),(x+side*31,157)],(244,164,225,255),9)
    for pts in [[(100,77),(81,45),(72,55)],[(128,72),(128,35)],[(156,77),(175,45),(184,55)]]:
        line(pts,(244,164,225,255),11)
    ellipse((57,66,199,211),(246,220,249,255))
    ellipse((74,82,182,195),(221,193,249,255))
    ellipse((79,132,102,153),(240,158,209,255)); ellipse((154,132,177,153),(240,158,209,255))
    ellipse((99,119,116,136),(48,32,64,255)); ellipse((140,119,157,136),(48,32,64,255))
    line([(117,151),(128,158),(139,151)],(150,91,157,255),5)
    line([(76,184),(53,203),(39,195)],(196,164,251,255),12)
    line([(180,184),(203,203),(217,195)],(196,164,251,255),12)
    line([(196,72),(196,55)],(255,218,245,255),5); line([(187,63),(205,63)],(255,218,245,255),5)
    return im

base = draw(256)
base.save(OUT / "icon.png")
base.save(OUT / "icon.ico", format="ICO", sizes=[(16,16),(24,24),(32,32),(48,48),(64,64),(128,128),(256,256)])
