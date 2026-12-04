"""Losslessly optimize project PNGs. Run: python tool/optimize_images.py.

Requires Pillow for this optional development task, not for app builds.
Only replaces files when smaller and decoded pixels and dimensions match.
"""

from io import BytesIO
from pathlib import Path
import json

from PIL import Image


def main():
    root = Path(__file__).resolve().parents[1]
    paths = sorted(
        path
        for directory in ("assets", "web", "android/app/src/main/res")
        for path in (root / directory).rglob("*.png")
    )
    before = after = changed = 0
    for path in paths:
        original_bytes = path.read_bytes()
        before += len(original_bytes)
        with Image.open(BytesIO(original_bytes)) as original:
            original.load()
            if getattr(original, "n_frames", 1) != 1:
                after += len(original_bytes)
                continue
            output = BytesIO()
            options = {"optimize": True, "compress_level": 9}
            if original.info.get("icc_profile"):
                options["icc_profile"] = original.info["icc_profile"]
            original.save(output, format="PNG", **options)
            candidate = output.getvalue()
            with Image.open(BytesIO(candidate)) as verified:
                if (verified.size != original.size or
                        verified.convert("RGBA").tobytes() !=
                        original.convert("RGBA").tobytes()):
                    raise RuntimeError(f"Image changed: {path.relative_to(root)}")
            if len(candidate) < len(original_bytes):
                path.write_bytes(candidate)
                changed += 1
                after += len(candidate)
            else:
                after += len(original_bytes)
    print(json.dumps({"checked": len(paths), "optimized": changed,
                      "before_bytes": before, "after_bytes": after,
                      "saved_bytes": before - after,
                      "verification": "dimensions and RGBA pixels unchanged"}))


if __name__ == "__main__":
    main()
