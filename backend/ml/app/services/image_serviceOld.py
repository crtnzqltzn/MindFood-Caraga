from __future__ import annotations

import io
import warnings
from dataclasses import dataclass

from PIL import Image, ImageOps, UnidentifiedImageError

from app.core.settings import MAX_IMAGE_PIXELS

ALLOWED_FORMATS = {"JPEG", "PNG", "WEBP"}
Image.MAX_IMAGE_PIXELS = MAX_IMAGE_PIXELS


@dataclass(frozen=True)
class ValidatedImage:
    format: str
    width: int
    height: int
    rgb_image: Image.Image


class ImageValidationError(Exception):
    def __init__(self, code: str, message: str, status_code: int = 400) -> None:
        super().__init__(message)
        self.code = code
        self.message = message
        self.status_code = status_code


def validate_image(data: bytes) -> ValidatedImage:
    if not data:
        raise ImageValidationError("EMPTY_FILE", "Choose an image before uploading.")

    try:
        with warnings.catch_warnings():
            warnings.simplefilter("error", Image.DecompressionBombWarning)
            with Image.open(io.BytesIO(data)) as image:
                image_format = (image.format or "").upper()
                if image_format not in ALLOWED_FORMATS:
                    raise ImageValidationError(
                        "UNSUPPORTED_IMAGE_TYPE",
                        "Use a JPG, PNG, or WebP image.",
                        415,
                    )
                width, height = image.size
                if width < 1 or height < 1 or width * height > MAX_IMAGE_PIXELS:
                    raise ImageValidationError(
                        "IMAGE_DIMENSIONS_UNSAFE",
                        "This image is too large to process safely.",
                        413,
                    )
                image.verify()

            with Image.open(io.BytesIO(data)) as image:
                normalized = ImageOps.exif_transpose(image).convert("RGB")
                normalized.load()
                return ValidatedImage(
                    format=image_format,
                    width=normalized.width,
                    height=normalized.height,
                    rgb_image=normalized.copy(),
                )
    except ImageValidationError:
        raise
    except (Image.DecompressionBombError, Image.DecompressionBombWarning):
        raise ImageValidationError(
            "IMAGE_DIMENSIONS_UNSAFE",
            "This image is too large to process safely.",
            413,
        ) from None
    except (UnidentifiedImageError, OSError, ValueError):
        raise ImageValidationError(
            "INVALID_IMAGE",
            "The selected file could not be read as a valid image.",
        ) from None
