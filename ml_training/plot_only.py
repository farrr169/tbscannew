"""
Generate ulang training_history.png dari data yang sudah tersimpan.
Jalankan dari folder ml_training/:
    python plot_only.py
"""

import json
import matplotlib.pyplot as plt
from sklearn.metrics import confusion_matrix
import numpy as np

HISTORY_FILE = 'models/training_history.json'
METRICS_FILE = 'models/metrics.json'
OUTPUT_FILE  = 'models/training_history.png'

with open(HISTORY_FILE) as f:
    saved = json.load(f)

with open(METRICS_FILE) as f:
    metrics = json.load(f)

h1 = saved['phase1']
h2 = saved['phase2']

all_acc      = h1['accuracy']     + h2['accuracy']
all_val_acc  = h1['val_accuracy'] + h2['val_accuracy']
all_loss     = h1['loss']         + h2['loss']
all_val_loss = h1['val_loss']     + h2['val_loss']
all_auc      = h1['auc']         + h2['auc']
all_val_auc  = h1['val_auc']     + h2['val_auc']

epochs_total = range(1, len(all_acc) + 1)
phase1_end   = len(h1['accuracy'])

cm_data = np.array(metrics['confusion_matrix'])

fig, axes = plt.subplots(2, 2, figsize=(14, 10))
fig.suptitle('TBScan MobileNetV2 - Training History', fontsize=16)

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

im = axes[1,1].imshow(cm_data, interpolation='nearest', cmap=plt.cm.Blues)
axes[1,1].set_title('Confusion Matrix')
plt.colorbar(im, ax=axes[1,1])
axes[1,1].set_xticks([0,1]); axes[1,1].set_yticks([0,1])
axes[1,1].set_xticklabels(['Normal','TB']); axes[1,1].set_yticklabels(['Normal','TB'])
for i in range(2):
    for j in range(2):
        axes[1,1].text(j, i, str(cm_data[i,j]), ha='center', va='center',
            color='white' if cm_data[i,j] > cm_data.max()/2 else 'black')

plt.tight_layout()
plt.savefig(OUTPUT_FILE, dpi=150)
print(f"[OK] Plot tersimpan di {OUTPUT_FILE}")
