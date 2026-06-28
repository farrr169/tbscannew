# ml_training/convert_to_tflite.py
"""
Konversi model .h5 â†’ .tflite untuk deployment on-device di Flutter.
Mendukung: full precision, float16 quantization, dan int8 quantization.
"""
import os
import numpy as np
import tensorflow as tf
from tensorflow.keras.preprocessing.image import ImageDataGenerator

MODEL_H5     = 'models/tb_mobilenetv2.h5'
IMG_SIZE     = 224
DATASET_DIR  = 'dataset'

print("ðŸ“¦ Loading model H5...")
model = tf.keras.models.load_model(MODEL_H5)

os.makedirs('models', exist_ok=True)

# â”€â”€ 1. Full Precision (float32) â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
print("\n[1/3] Converting â†’ float32 TFLite...")
converter = tf.lite.TFLiteConverter.from_keras_model(model)
tflite_model = converter.convert()
path_f32 = 'models/tb_mobilenetv2_f32.tflite'
with open(path_f32, 'wb') as f:
    f.write(tflite_model)
print(f"  âœ… Tersimpan: {path_f32}  ({os.path.getsize(path_f32)/1e6:.1f} MB)")

# â”€â”€ 2. Float16 Quantization â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
print("\n[2/3] Converting â†’ float16 quantized TFLite...")
converter = tf.lite.TFLiteConverter.from_keras_model(model)
converter.optimizations        = [tf.lite.Optimize.DEFAULT]
converter.target_spec.supported_types = [tf.float16]
tflite_fp16 = converter.convert()
path_fp16 = 'models/tb_mobilenetv2_fp16.tflite'
with open(path_fp16, 'wb') as f:
    f.write(tflite_fp16)
print(f"  âœ… Tersimpan: {path_fp16}  ({os.path.getsize(path_fp16)/1e6:.1f} MB)")

# â”€â”€ 3. INT8 Quantization (paling ringan untuk mobile) â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
print("\n[3/3] Converting â†’ INT8 quantized TFLite (Full Integer)...")

# Perlu representative dataset untuk kalibrasi INT8
def representative_dataset():
    datagen = ImageDataGenerator(rescale=1./255)
    gen = datagen.flow_from_directory(
        os.path.join(DATASET_DIR, 'val'),
        target_size  = (IMG_SIZE, IMG_SIZE),
        batch_size   = 1,
        class_mode   = 'binary',
        shuffle      = True,
    )
    for i, (img, _) in enumerate(gen):
        if i >= 100: break   # 100 sample representatif cukup
        yield [img.astype(np.float32)]

converter = tf.lite.TFLiteConverter.from_keras_model(model)
converter.optimizations              = [tf.lite.Optimize.DEFAULT]
converter.representative_dataset    = representative_dataset
converter.target_spec.supported_ops = [tf.lite.OpsSet.TFLITE_BUILTINS_INT8]
converter.inference_input_type      = tf.float32   # Input tetap float32 (lebih mudah)
converter.inference_output_type     = tf.float32   # Output tetap float32

tflite_int8 = converter.convert()
path_int8 = 'models/tb_mobilenetv2_int8.tflite'
with open(path_int8, 'wb') as f:
    f.write(tflite_int8)
print(f"  âœ… Tersimpan: {path_int8}  ({os.path.getsize(path_int8)/1e6:.1f} MB)")

# â”€â”€ Ringkasan â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
print("\n" + "="*50)
print("ðŸ“Š PERBANDINGAN UKURAN MODEL:")
print("="*50)
orig_size = os.path.getsize(MODEL_H5) / 1e6
f32_size  = os.path.getsize(path_f32) / 1e6
fp16_size = os.path.getsize(path_fp16) / 1e6
int8_size = os.path.getsize(path_int8) / 1e6

print(f"  Original H5         : {orig_size:.1f} MB")
print(f"  TFLite Float32      : {f32_size:.1f} MB  ({f32_size/orig_size*100:.0f}%)")
print(f"  TFLite Float16      : {fp16_size:.1f} MB  ({fp16_size/orig_size*100:.0f}%)")
print(f"  TFLite INT8         : {int8_size:.1f} MB  ({int8_size/orig_size*100:.0f}%)")
print(f"\n  â†’ Gunakan INT8 untuk production Flutter app")
print(f"  â†’ Copy ke: flutter_app/assets/models/tb_mobilenetv2.tflite")

