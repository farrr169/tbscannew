import cv2, numpy as np
from typing import Tuple

def validate_image(image_bytes: bytes) -> Tuple[bool, str]:
    try:
        nparr = np.frombuffer(image_bytes, np.uint8)
        img   = cv2.imdecode(nparr, cv2.IMREAD_COLOR)
        if img is None: return False, "File bukan gambar valid"
        h, w = img.shape[:2]
        if h < 64 or w < 64: return False, "Resolusi terlalu kecil (min 64x64)"
        if h > 4096 or w > 4096: return False, "Resolusi terlalu besar (max 4096)"
        return True, "OK"
    except Exception as e:
        return False, f"Gambar tidak dapat diproses: {e}"
