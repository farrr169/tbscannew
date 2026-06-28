# ml_training/train_model.py
"""
Script training MobileNetV2 untuk deteksi TB dari Chest X-Ray.
Dataset: Montgomery + Shenzhen + TBX11K (download terlebih dahulu)

Struktur dataset yang diperlukan:
  dataset/
    train/
      normal/    <- foto X-Ray normal
      tb/        <- foto X-Ray TB positif
    val/
      normal/
      tb/
    test/
      normal/
      tb/
"""

import os
import numpy as np
import matplotlib.pyplot as plt
import tensorflow as tf
from tensorflow import keras
from tensorflow.keras import layers
from tensorflow.keras.applications import MobileNetV2
from tensorflow.keras.applications.mobilenet_v2 import preprocess_input
from tensorflow.keras.preprocessing.image import ImageDataGenerator
from sklearn.metrics import classification_report, confusion_matrix, roc_auc_score, f1_score
import json

# Konfig
IMG_SIZE    = 224
BATCH_SIZE  = 32
EPOCHS_HEAD = 10    # Fase 1: Train head saja
EPOCHS_FINE = 20    # Fase 2: Fine-tuning
LR_HEAD     = 1e-3
LR_FINE     = 1e-5
DATASET_DIR = 'dataset'
MODEL_SAVE  = 'models/tb_mobilenetv2.h5'
RANDOM_SEED = 42
os.makedirs('models', exist_ok=True)

np.random.seed(RANDOM_SEED)
tf.random.set_seed(RANDOM_SEED)

print("GPU tersedia:", tf.config.list_physical_devices('GPU'))

# -- Data Generators --------------------------------------------------------
train_datagen = ImageDataGenerator(
    preprocessing_function = preprocess_input,
    rotation_range     = 15,
    width_shift_range  = 0.1,
    height_shift_range = 0.1,
    horizontal_flip    = True,
    zoom_range         = 0.1,
    brightness_range   = [0.8, 1.2],
    shear_range        = 0.05,
)

val_test_datagen = ImageDataGenerator(preprocessing_function=preprocess_input)

train_gen = train_datagen.flow_from_directory(
    os.path.join(DATASET_DIR, 'train'),
    target_size   = (IMG_SIZE, IMG_SIZE),
    batch_size    = BATCH_SIZE,
    class_mode    = 'binary',
    shuffle       = True,
    classes       = ['normal', 'tb'],
)

val_gen = val_test_datagen.flow_from_directory(
    os.path.join(DATASET_DIR, 'val'),
    target_size   = (IMG_SIZE, IMG_SIZE),
    batch_size    = BATCH_SIZE,
    class_mode    = 'binary',
    shuffle       = False,
    classes       = ['normal', 'tb'],
)

test_gen = val_test_datagen.flow_from_directory(
    os.path.join(DATASET_DIR, 'test'),
    target_size   = (IMG_SIZE, IMG_SIZE),
    batch_size    = BATCH_SIZE,
    class_mode    = 'binary',
    shuffle       = False,
    classes       = ['normal', 'tb'],
)

print(f"\nDataset Info:")
print(f"  Train  : {train_gen.samples} gambar")
print(f"  Val    : {val_gen.samples} gambar")
print(f"  Test   : {test_gen.samples} gambar")
print(f"  Kelas  : {train_gen.class_indices}")

# -- Class Weight (handle imbalanced dataset) --------------------------------
total = train_gen.samples
n_normal = sum(1 for l in train_gen.classes if l == 0)
n_tb     = total - n_normal
class_weight = {
    0: total / (2 * n_normal),
    1: total / (2 * n_tb),
}
print(f"\nClass weights: normal={class_weight[0]:.2f}, TB={class_weight[1]:.2f}")

# -- Bangun Model ------------------------------------------------------------
def build_model():
    base_model = MobileNetV2(
        input_shape = (IMG_SIZE, IMG_SIZE, 3),
        include_top = False,
        weights     = 'imagenet',
    )
    base_model.trainable = False   # Freeze semua layer base

    inputs = keras.Input(shape=(IMG_SIZE, IMG_SIZE, 3))
    x = base_model(inputs, training=False)
    x = layers.GlobalAveragePooling2D()(x)
    x = layers.Dense(128, activation='relu', name='dense_128')(x)
    x = layers.Dropout(0.5)(x)
    x = layers.BatchNormalization()(x)
    outputs = layers.Dense(1, activation='sigmoid', name='output')(x)

    model = keras.Model(inputs, outputs, name='TBScan_MobileNetV2')
    return model, base_model

model, base_model = build_model()
model.summary()

# -- Fase 1: Train Head ------------------------------------------------------
print("\n" + "="*60)
print("FASE 1: Training Custom Head (base frozen)")
print("="*60)

model.compile(
    optimizer = keras.optimizers.Adam(learning_rate=LR_HEAD),
    loss      = keras.losses.BinaryCrossentropy(label_smoothing=0.02),
    metrics   = [
        'accuracy',
        keras.metrics.AUC(name='auc'),
        keras.metrics.Recall(name='recall'),
        keras.metrics.Precision(name='precision'),
    ],
)

callbacks_phase1 = [
    keras.callbacks.EarlyStopping(monitor='val_auc', patience=5, restore_best_weights=True, mode='max'),
    keras.callbacks.ReduceLROnPlateau(monitor='val_loss', factor=0.5, patience=3, verbose=1),
    keras.callbacks.ModelCheckpoint('models/best_phase1.h5', monitor='val_auc', save_best_only=True, mode='max'),
]

history1 = model.fit(
    train_gen,
    epochs          = EPOCHS_HEAD,
    validation_data = val_gen,
    class_weight    = class_weight,
    callbacks       = callbacks_phase1,
)

# -- Fase 2: Fine-tuning -----------------------------------------------------
print("\n" + "="*60)
print("FASE 2: Fine-tuning (unfreeze 30 layer terakhir)")
print("="*60)

# Unfreeze 30 layer terakhir dari base model
base_model.trainable = True
for layer in base_model.layers[:-30]:
    layer.trainable = False
# Stabilkan fine-tuning: BatchNorm tetap di-freeze agar statistik tidak drift.
for layer in base_model.layers:
    if isinstance(layer, keras.layers.BatchNormalization):
        layer.trainable = False

model.compile(
    optimizer = keras.optimizers.Adam(learning_rate=LR_FINE),
    loss      = keras.losses.BinaryCrossentropy(label_smoothing=0.01),
    metrics   = [
        'accuracy',
        keras.metrics.AUC(name='auc'),
        keras.metrics.Recall(name='recall'),
        keras.metrics.Precision(name='precision'),
    ],
)

callbacks_phase2 = [
    keras.callbacks.EarlyStopping(monitor='val_auc', patience=8, restore_best_weights=True, mode='max'),
    keras.callbacks.ReduceLROnPlateau(monitor='val_loss', factor=0.3, patience=4, verbose=1),
    keras.callbacks.ModelCheckpoint(MODEL_SAVE, monitor='val_auc', save_best_only=True, mode='max', verbose=1),
    keras.callbacks.TensorBoard(log_dir='logs/'),
]

history2 = model.fit(
    train_gen,
    epochs          = EPOCHS_FINE,
    validation_data = val_gen,
    class_weight    = class_weight,
    callbacks       = callbacks_phase2,
)

# Simpan history agar bisa plot ulang tanpa re-training
with open('models/training_history.json', 'w') as f:
    json.dump({'phase1': history1.history, 'phase2': history2.history}, f)

# -- Evaluasi ----------------------------------------------------------------
print("\n" + "="*60)
print("EVALUASI PADA TEST SET")
print("="*60)

model.load_weights(MODEL_SAVE)
results = model.evaluate(test_gen, verbose=1)
print(f"\nTest Loss     : {results[0]:.4f}")
print(f"Test Accuracy : {results[1]:.4f} ({results[1]*100:.2f}%)")
print(f"Test AUC      : {results[2]:.4f}")
print(f"Test Recall   : {results[3]:.4f}")
print(f"Test Precision: {results[4]:.4f}")

# Cari threshold optimal dari validation set (untuk menekan false positive/false negative secara seimbang)
val_pred_proba = model.predict(val_gen).flatten()
val_true       = val_gen.classes
candidate_thresholds = np.arange(0.30, 0.91, 0.01)
best_threshold = 0.50
best_f1 = -1.0
for t in candidate_thresholds:
    val_pred = (val_pred_proba >= t).astype(int)
    score = f1_score(val_true, val_pred, zero_division=0)
    if score > best_f1:
        best_f1 = score
        best_threshold = float(t)

print(f"\nThreshold optimal (validation F1): {best_threshold:.2f}")

# Detailed classification report (pakai threshold optimal)
y_pred_proba = model.predict(test_gen).flatten()
y_pred       = (y_pred_proba >= best_threshold).astype(int)
y_true       = test_gen.classes

print("\n" + classification_report(y_true, y_pred, target_names=['Normal', 'TB Positif']))

cm = confusion_matrix(y_true, y_pred)
tn, fp, fn, tp = cm.ravel()
sensitivity = tp / (tp + fn)
specificity = tn / (tn + fp)
fnr         = fn / (fn + tp)

print(f"\nConfusion Matrix:")
print(f"   TN={tn}, FP={fp}, FN={fn}, TP={tp}")
print(f"   Sensitivity (Recall TB): {sensitivity:.4f} ({sensitivity*100:.2f}%)")
print(f"   Specificity            : {specificity:.4f} ({specificity*100:.2f}%)")
print(f"   False Negative Rate    : {fnr:.4f} ({fnr*100:.2f}%) - semakin rendah semakin baik!")

# Simpan metrics
metrics = {
    'best_threshold': float(best_threshold),
    'val_f1_at_best_threshold': float(best_f1),
    'accuracy':    float(results[1]),
    'auc':         float(results[2]),
    'recall':      float(results[3]),
    'precision':   float(results[4]),
    'sensitivity': float(sensitivity),
    'specificity': float(specificity),
    'fnr':         float(fnr),
    'confusion_matrix': cm.tolist(),
}
with open('models/metrics.json', 'w') as f:
    json.dump(metrics, f, indent=2)
print(f"\n[OK] Metrics tersimpan di models/metrics.json")
print(f"[OK] Model tersimpan di {MODEL_SAVE}")

# -- Plot Training History ---------------------------------------------------
def plot_history(h1, h2):
    fig, axes = plt.subplots(2, 2, figsize=(14, 10))
    fig.suptitle('TBScan MobileNetV2 - Training History', fontsize=16)

    all_acc     = h1.history['accuracy']     + h2.history['accuracy']
    all_val_acc = h1.history['val_accuracy'] + h2.history['val_accuracy']
    all_loss    = h1.history['loss']         + h2.history['loss']
    all_val_loss= h1.history['val_loss']     + h2.history['val_loss']
    all_auc     = h1.history['auc']          + h2.history['auc']
    all_val_auc = h1.history['val_auc']      + h2.history['val_auc']

    epochs_total = range(1, len(all_acc) + 1)
    phase1_end   = len(h1.history['accuracy'])

    for ax in axes.flat:
        ax.axvline(x=phase1_end, color='gray', linestyle='--', alpha=0.5, label='Phase 1->2')

    axes[0,0].plot(epochs_total, all_acc,     label='Train Acc')
    axes[0,0].plot(epochs_total, all_val_acc, label='Val Acc')
    axes[0,0].set_title('Accuracy'); axes[0,0].legend(); axes[0,0].set_ylim([0,1])

    axes[0,1].plot(epochs_total, all_loss,     label='Train Loss')
    axes[0,1].plot(epochs_total, all_val_loss, label='Val Loss')
    axes[0,1].set_title('Loss'); axes[0,1].legend()

    axes[1,0].plot(epochs_total, all_auc,     label='Train AUC')
    axes[1,0].plot(epochs_total, all_val_auc, label='Val AUC')
    axes[1,0].set_title('AUC'); axes[1,0].legend(); axes[1,0].set_ylim([0,1])

    cm_display = confusion_matrix(y_true, y_pred)
    im = axes[1,1].imshow(cm_display, interpolation='nearest', cmap=plt.cm.Blues)
    axes[1,1].set_title('Confusion Matrix')
    plt.colorbar(im, ax=axes[1,1])
    axes[1,1].set_xticks([0,1]); axes[1,1].set_yticks([0,1])
    axes[1,1].set_xticklabels(['Normal','TB']); axes[1,1].set_yticklabels(['Normal','TB'])
    for i in range(2):
        for j in range(2):
            axes[1,1].text(j, i, str(cm_display[i,j]), ha='center', va='center',
                color='white' if cm_display[i,j] > cm_display.max()/2 else 'black')

    plt.tight_layout()
    plt.savefig('models/training_history.png', dpi=150)
    print("[OK] Training plot tersimpan di models/training_history.png")

plot_history(history1, history2)
