from __future__ import annotations

import base64
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
DATA = ROOT / "scripts" / "axolotl-logo-data"
TARGET = ROOT / "public" / "axolotl-logo.webp"

parts = sorted(DATA.glob("part-*.b64"))
if len(parts) != 4:
    raise SystemExit(f"Expected 4 Axolotl logo parts, found {len(parts)}")

encoded = "".join(part.read_text(encoding="ascii").strip() for part in parts)
try:
    image_bytes = base64.b64decode(encoded, validate=True)
except Exception as exc:
    raise SystemExit(f"Axolotl logo data is incomplete or invalid: {exc}") from exc

if len(image_bytes) < 1000 or image_bytes[:4] != b"RIFF" or image_bytes[8:12] != b"WEBP":
    raise SystemExit("The reconstructed Axolotl logo is not a valid WebP image")

TARGET.parent.mkdir(parents=True, exist_ok=True)
TARGET.write_bytes(image_bytes)
print(f"Restored AxolotlLauncher logo ({len(image_bytes):,} bytes)")
