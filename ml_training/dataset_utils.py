"""
Utility split dataset X-ray TB ke struktur:
  dataset/train/{normal,tb}
  dataset/val/{normal,tb}
  dataset/test/{normal,tb}

Sumber yang didukung:
- raw_data/ChinaSet_AllFiles
- raw_data/MontgomerySet
- raw_data/TBX11K
- atau mode manual: raw_data/tb + raw_data/normal
"""
from __future__ import annotations

import random
import shutil
from pathlib import Path
from typing import Iterable

IMAGE_EXTS = {".jpg", ".jpeg", ".png", ".bmp", ".webp"}


def _collect_images_recursive(root: Path) -> list[Path]:
    if not root.exists():
        return []
    return [p for p in root.rglob("*") if p.is_file() and p.suffix.lower() in IMAGE_EXTS]


def _split_files(files: list[tuple[str, Path]], train_r: float, val_r: float):
    n = len(files)
    train_end = int(n * train_r)
    val_end = int(n * (train_r + val_r))
    return files[:train_end], files[train_end:val_end], files[val_end:]


def _safe_copy(items: Iterable[tuple[str, Path]], dst_dir: Path):
    dst_dir.mkdir(parents=True, exist_ok=True)
    for source_tag, src in items:
        # Hindari overwrite jika nama file sama antar dataset.
        dst_name = f"{source_tag}__{src.name}"
        dst = dst_dir / dst_name
        if dst.exists():
            stem = src.stem
            suffix = src.suffix
            i = 1
            while dst.exists():
                dst = dst_dir / f"{source_tag}__{stem}_{i}{suffix}"
                i += 1
        shutil.copy2(src, dst)


def _write_splits(
    tb_files: list[tuple[str, Path]],
    normal_files: list[tuple[str, Path]],
    output_dir: str,
    train_ratio: float = 0.70,
    val_ratio: float = 0.15,
    seed: int = 42,
):
    random.seed(seed)
    random.shuffle(tb_files)
    random.shuffle(normal_files)

    tb_train, tb_val, tb_test = _split_files(tb_files, train_ratio, val_ratio)
    norm_train, norm_val, norm_test = _split_files(normal_files, train_ratio, val_ratio)

    splits = {
        "train": {"tb": tb_train, "normal": norm_train},
        "val": {"tb": tb_val, "normal": norm_val},
        "test": {"tb": tb_test, "normal": norm_test},
    }

    for split, classes in splits.items():
        for cls, items in classes.items():
            _safe_copy(items, Path(output_dir) / split / cls)

    print(f"\nDataset split selesai -> {output_dir}")
    for split, classes in splits.items():
        for cls, items in classes.items():
            print(f"  {split}/{cls}: {len(items)} gambar")


# ---------------------------
# Mode 1: folder manual tb/normal
# ---------------------------
def split_dataset(
    source_tb: str,
    source_normal: str,
    output_dir: str,
    train_ratio: float = 0.70,
    val_ratio: float = 0.15,
    seed: int = 42,
):
    tb_files = [("manual_tb", p) for p in _collect_images_recursive(Path(source_tb))]
    normal_files = [("manual_normal", p) for p in _collect_images_recursive(Path(source_normal))]
    _write_splits(tb_files, normal_files, output_dir, train_ratio, val_ratio, seed)


# ---------------------------
# Mode 2: auto dari 3 dataset mentah
# ---------------------------
def _collect_montgomery(raw_root: Path):
    """
    MontgomerySet:
    - *_0.png = normal (negatif TB)
    - *_1.png = TB positif
    """
    tb_files: list[tuple[str, Path]] = []
    normal_files: list[tuple[str, Path]] = []

    img_root = raw_root / "MontgomerySet" / "CXR_png"
    for img in _collect_images_recursive(img_root):
        label = img.stem.split("_")[-1]
        if label == "1":
            tb_files.append(("mont", img))
        elif label == "0":
            normal_files.append(("mont", img))

    return tb_files, normal_files


def _collect_china(raw_root: Path):
    """
    ChinaSet_AllFiles (Shenzhen):
    - CHNCXR_xxxx_0.png = normal (negatif TB)
    - CHNCXR_xxxx_1.png = TB positif
    """
    tb_files: list[tuple[str, Path]] = []
    normal_files: list[tuple[str, Path]] = []

    img_root = raw_root / "ChinaSet_AllFiles" / "ChinaSet_AllFiles" / "CXR_png"
    for img in _collect_images_recursive(img_root):
        label = img.stem.split("_")[-1]
        if label == "1":
            tb_files.append(("china", img))
        elif label == "0":
            normal_files.append(("china", img))

    return tb_files, normal_files


def _collect_tbx11k(raw_root: Path):
    """
    TBX11K:
    - imgs/tb      -> TB positif
    - imgs/health  -> negatif TB (healthy)
    - imgs/sick    -> negatif TB (sick non-TB)

    Catatan: untuk skenario binary TB/non-TB, health+sick digabung ke normal.
    """
    tb_files: list[tuple[str, Path]] = []
    normal_files: list[tuple[str, Path]] = []

    img_root = raw_root / "TBX11K" / "imgs"
    tb_files.extend(("tbx", p) for p in _collect_images_recursive(img_root / "tb"))
    normal_files.extend(("tbx", p) for p in _collect_images_recursive(img_root / "health"))
    normal_files.extend(("tbx", p) for p in _collect_images_recursive(img_root / "sick"))

    return tb_files, normal_files


def build_from_raw_collections(
    raw_root: str = "raw_data",
    output_dir: str = "dataset",
    train_ratio: float = 0.70,
    val_ratio: float = 0.15,
    seed: int = 42,
):
    raw_root_p = Path(raw_root)

    tb_files: list[tuple[str, Path]] = []
    normal_files: list[tuple[str, Path]] = []

    c_tb, c_norm = _collect_china(raw_root_p)
    m_tb, m_norm = _collect_montgomery(raw_root_p)
    t_tb, t_norm = _collect_tbx11k(raw_root_p)

    tb_files.extend(c_tb)
    tb_files.extend(m_tb)
    tb_files.extend(t_tb)

    normal_files.extend(c_norm)
    normal_files.extend(m_norm)
    normal_files.extend(t_norm)

    print("Sumber data terdeteksi:")
    print(f"  ChinaSet TB={len(c_tb)}, normal={len(c_norm)}")
    print(f"  Montgomery TB={len(m_tb)}, normal={len(m_norm)}")
    print(f"  TBX11K TB={len(t_tb)}, normal={len(t_norm)}")
    print(f"  Total TB={len(tb_files)}, normal={len(normal_files)}")

    if len(tb_files) == 0 or len(normal_files) == 0:
        raise ValueError("Jumlah data TB/normal kosong. Cek struktur folder raw_data.")

    _write_splits(tb_files, normal_files, output_dir, train_ratio, val_ratio, seed)


if __name__ == "__main__":
    source_tb = Path("raw_data/tb")
    source_normal = Path("raw_data/normal")

    if source_tb.exists() and source_normal.exists():
        split_dataset(
            source_tb="raw_data/tb",
            source_normal="raw_data/normal",
            output_dir="dataset",
        )
    else:
        print("Folder raw_data/tb atau raw_data/normal tidak ditemukan.")
        print("Mencoba mode otomatis: ChinaSet_AllFiles + MontgomerySet + TBX11K ...")
        build_from_raw_collections(
            raw_root="raw_data",
            output_dir="dataset",
        )
