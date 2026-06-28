"""
Utilitas untuk persiapan dataset dari sumber publik.
Menggabungkan Montgomery + Shenzhen + subset TBX11K ke dalam
struktur folder train/val/test.
"""
import os
import shutil
import random
from pathlib import Path

def split_dataset(source_tb, source_normal, output_dir,
                  train_ratio=0.70, val_ratio=0.15, seed=42):
    """
    source_tb     : Path folder gambar TB positif
    source_normal : Path folder gambar normal
    output_dir    : Path output dataset terstruktur
    """
    random.seed(seed)

    tb_files     = list(Path(source_tb).glob('*.jpg')) + list(Path(source_tb).glob('*.png'))
    normal_files = list(Path(source_normal).glob('*.jpg')) + list(Path(source_normal).glob('*.png'))

    random.shuffle(tb_files)
    random.shuffle(normal_files)

    def split_files(files, train_r, val_r):
        n = len(files)
        train_end = int(n * train_r)
        val_end   = int(n * (train_r + val_r))
        return files[:train_end], files[train_end:val_end], files[val_end:]

    tb_train, tb_val, tb_test         = split_files(tb_files, train_ratio, val_ratio)
    norm_train, norm_val, norm_test   = split_files(normal_files, train_ratio, val_ratio)

    splits = {
        'train': {'tb': tb_train, 'normal': norm_train},
        'val':   {'tb': tb_val,   'normal': norm_val},
        'test':  {'tb': tb_test,  'normal': norm_test},
    }

    for split, classes in splits.items():
        for cls, files in classes.items():
            dst = Path(output_dir) / split / cls
            dst.mkdir(parents=True, exist_ok=True)
            for f in files:
                shutil.copy2(f, dst / f.name)

    print(f"\nâœ… Dataset split selesai â†’ {output_dir}")
    for split, classes in splits.items():
        for cls, files in classes.items():
            print(f"  {split}/{cls}: {len(files)} gambar")

if __name__ == '__main__':
    # Contoh penggunaan â€” ganti path sesuai lokasi download dataset
    split_dataset(
        source_tb     = 'raw_data/tb',
        source_normal = 'raw_data/normal',
        output_dir    = 'dataset',
    )

