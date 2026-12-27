"""Download the pinned Hand Landmarker model into models/ and verify its SHA-256.

Usage:
    .venv\\Scripts\\python fetch_model.py [--mirror]
"""

from __future__ import annotations

import argparse
import sys

from tenmark_tracker.model_file import (
    DEFAULT_MODEL_PATH,
    MODEL_MIRROR_URL,
    MODEL_SHA256,
    MODEL_URL,
    ModelFileError,
    download_model,
    verify_model,
)


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument(
        "--mirror", action="store_true", help="download from Google's bucket instead"
    )
    args = parser.parse_args(argv)

    try:
        verify_model(DEFAULT_MODEL_PATH)
        print(f"Already present and verified: {DEFAULT_MODEL_PATH}")
        print(f"SHA-256 {MODEL_SHA256}")
        return 0
    except ModelFileError:
        pass

    url = MODEL_MIRROR_URL if args.mirror else MODEL_URL
    print(f"Downloading {url}")
    try:
        download_model(url, DEFAULT_MODEL_PATH)
    except (ModelFileError, OSError) as error:
        print(f"Download failed: {error}", file=sys.stderr)
        return 1
    print(f"Saved and verified: {DEFAULT_MODEL_PATH}")
    print(f"SHA-256 {MODEL_SHA256}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
