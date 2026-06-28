"""
Model wrapper untuk deteksi TB dengan MobileNetV2 + Grad-CAM.
Semua I/O dilakukan di layer routes.
"""
import base64
import logging

import cv2
import numpy as np
import tensorflow as tf
from tensorflow import keras

logger = logging.getLogger(__name__)

IMG_SIZE = 224


class TBDetector:
    def __init__(self, model_path: str):
        self.model = None
        self.backbone = None
        self.head_layers = []
        self._load_model(model_path)

    def _load_model(self, path: str):
        logger.info(f"Loading model: {path}")
        self.model = keras.models.load_model(path)

        # Struktur model hasil training:
        # input -> mobilenetv2_xxx -> global_average_pooling2d -> dense_128 -> ... -> output
        self.backbone = None
        for layer in self.model.layers:
            if isinstance(layer, keras.Model) and "mobilenet" in layer.name.lower():
                self.backbone = layer
                break

        if self.backbone is None:
            raise ValueError("Backbone MobileNetV2 tidak ditemukan pada model.")

        # Semua layer setelah backbone dianggap head classifier.
        backbone_idx = self.model.layers.index(self.backbone)
        self.head_layers = self.model.layers[backbone_idx + 1 :]

        if not self.head_layers:
            raise ValueError("Head classifier tidak ditemukan setelah backbone.")

        logger.info(
            f"Model loaded. Backbone: {self.backbone.name}, head layers: "
            f"{[l.name for l in self.head_layers]}"
        )

    @staticmethod
    def preprocess(image_bytes: bytes) -> np.ndarray:
        nparr = np.frombuffer(image_bytes, np.uint8)
        img = cv2.imdecode(nparr, cv2.IMREAD_COLOR)
        if img is None:
            raise ValueError("Gagal membaca gambar")
        img = cv2.cvtColor(img, cv2.COLOR_BGR2RGB)
        img = cv2.resize(img, (IMG_SIZE, IMG_SIZE))
        img = img.astype(np.float32) / 255.0
        return np.expand_dims(img, axis=0)

    def _forward_from_backbone(self, img_tf: tf.Tensor):
        # feature_map shape: (B, 7, 7, 1280) untuk MobileNetV2 224x224
        feature_map = self.backbone(img_tf, training=False)

        x = feature_map
        for layer in self.head_layers:
            # Dropout/BatchNorm harus inference mode saat serving
            if isinstance(layer, (keras.layers.Dropout, keras.layers.BatchNormalization)):
                x = layer(x, training=False)
            else:
                x = layer(x)

        return feature_map, x

    def predict(self, img_tensor: np.ndarray, threshold: float = 50.0) -> dict:
        predictions = self.model.predict(img_tensor, verbose=0)
        if predictions.shape[-1] == 1:
            tb_conf = float(predictions[0][0]) * 100
        else:
            tb_conf = float(predictions[0][1]) * 100

        is_tb = tb_conf >= float(threshold)
        label = "TB POSITIF" if is_tb else "NORMAL"
        recommendation = (
            "Terdeteksi indikasi Tuberkulosis. Segera rujuk ke fasilitas kesehatan "
            "untuk pemeriksaan lanjutan (TCM/kultur dahak, foto toraks ulang, "
            "konsultasi dokter spesialis paru)."
            if is_tb
            else "Tidak terdeteksi indikasi Tuberkulosis pada citra ini. Tetap jaga "
            "kesehatan paru-paru. Lakukan pemeriksaan berkala jika ada gejala."
        )
        return {
            "label": label,
            "confidence": round(tb_conf, 2),
            "recommendation": recommendation,
            "is_positive": is_tb,
        }

    def generate_gradcam(self, img_tensor: np.ndarray, original_img_bytes: bytes) -> bytes:
        img_tf = tf.cast(img_tensor, tf.float32)

        with tf.GradientTape() as tape:
            feature_map, predictions = self._forward_from_backbone(img_tf)
            # grad terhadap feature_map
            tape.watch(feature_map)
            target = predictions[:, 0] if predictions.shape[-1] == 1 else predictions[:, 1]

        grads = tape.gradient(target, feature_map)
        if grads is None:
            raise ValueError("Grad-CAM gagal: gradien bernilai None.")

        pooled_grads = tf.reduce_mean(grads, axis=(0, 1, 2))
        fmap = feature_map[0].numpy()
        weights = pooled_grads.numpy()

        # Bobotkan setiap channel feature map
        for i in range(weights.shape[-1]):
            fmap[:, :, i] *= weights[i]

        heatmap = np.mean(fmap, axis=-1)
        heatmap = np.maximum(heatmap, 0)

        if float(heatmap.max()) > 0:
            heatmap = heatmap / (heatmap.max() + 1e-8)

        heatmap = (heatmap * 255).astype(np.uint8)
        heatmap_resized = cv2.resize(heatmap, (IMG_SIZE, IMG_SIZE))
        heatmap_colored = cv2.applyColorMap(heatmap_resized, cv2.COLORMAP_JET)

        nparr = np.frombuffer(original_img_bytes, np.uint8)
        orig_img = cv2.imdecode(nparr, cv2.IMREAD_COLOR)
        if orig_img is None:
            raise ValueError("Gagal membaca gambar asli untuk overlay heatmap.")
        orig_img = cv2.resize(orig_img, (IMG_SIZE, IMG_SIZE))

        overlay = cv2.addWeighted(heatmap_colored, 0.4, orig_img, 0.6, 0)
        ok, buf = cv2.imencode(".jpg", overlay, [cv2.IMWRITE_JPEG_QUALITY, 92])
        if not ok:
            raise ValueError("Gagal encode heatmap ke JPEG.")
        return buf.tobytes()

    def analyze(self, image_bytes: bytes, threshold: float = 50.0) -> dict:
        img_tensor = self.preprocess(image_bytes)
        result = self.predict(img_tensor, threshold=threshold)

        # Tetap kirim prediksi walau heatmap gagal dibuat
        try:
            heatmap = self.generate_gradcam(img_tensor, image_bytes)
            result["heatmap_base64"] = base64.b64encode(heatmap).decode("utf-8")
        except Exception as e:
            logger.warning(f"Grad-CAM dinonaktifkan sementara: {e}")
            result["heatmap_base64"] = None

        return result


_detector_instance: TBDetector | None = None


def get_detector(model_path: str) -> TBDetector:
    global _detector_instance
    if _detector_instance is None:
        _detector_instance = TBDetector(model_path)
    return _detector_instance
