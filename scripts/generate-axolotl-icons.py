from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "public" / "axolotl-logo.webp"
OUT = ROOT / "src-tauri" / "icons"
OUT.mkdir(parents=True, exist_ok=True)

if not SOURCE.is_file():
    raise SystemExit(f"Missing AxolotlLauncher logo: {SOURCE}. Run scripts/materialize-axolotl-logo.py first.")

with Image.open(SOURCE) as source:
    logo = source.convert("RGBA")
    if logo.width != logo.height:
        side = min(logo.width, logo.height)
        left = (logo.width - side) // 2
        top = (logo.height - side) // 2
        logo = logo.crop((left, top, left + side, top + side))
    logo = logo.resize((512, 512), Image.Resampling.LANCZOS)

logo.save(OUT / "icon.png", format="PNG", optimize=True)
logo.save(
    OUT / "icon.ico",
    format="ICO",
    sizes=[(16, 16), (24, 24), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)],
)
print("Generated Windows icons from the cleaned AxolotlLauncher brand logo")
