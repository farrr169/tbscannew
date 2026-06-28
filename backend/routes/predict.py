# backend/routes/predict.py
import logging
import time
from flask import Blueprint, request, jsonify, current_app
from models.tb_detector import get_detector
from utils.validators   import validate_image
# from utils.jwt_verify import require_supabase_auth  # Uncomment untuk proteksi endpoint

logger     = logging.getLogger(__name__)
predict_bp = Blueprint('predict', __name__)

ALLOWED_EXT = {'jpg', 'jpeg', 'png', 'webp'}

@predict_bp.route('/predict', methods=['POST'])
# @require_supabase_auth  # Uncomment jika ingin proteksi JWT
def predict():
    start_time = time.time()

    # ── Validasi request ──────────────────────────────────────────────────
    if 'image' not in request.files:
        return jsonify({
            'success': False,
            'message': 'File gambar wajib dikirim dengan key "image"'
        }), 400

    file = request.files['image']
    if file.filename == '':
        return jsonify({'success': False, 'message': 'Tidak ada file terpilih'}), 400

    ext = file.filename.rsplit('.', 1)[-1].lower() if '.' in file.filename else ''
    if ext not in ALLOWED_EXT:
        return jsonify({
            'success': False,
            'message': f'Format tidak didukung. Gunakan: {ALLOWED_EXT}'
        }), 400

    # ── Baca & validasi gambar ────────────────────────────────────────────
    image_bytes = file.read()
    if len(image_bytes) > 10 * 1024 * 1024:
        return jsonify({'success': False, 'message': 'Ukuran file > 10MB'}), 413

    ok, msg = validate_image(image_bytes)
    if not ok:
        return jsonify({'success': False, 'message': msg}), 400

    # ── Jalankan analisis ─────────────────────────────────────────────────
    try:
        model_path = current_app.config['MODEL_PATH']
        threshold  = float(current_app.config.get('CONFIDENCE_THRESHOLD', 79.0))
        detector   = get_detector(model_path)
        result     = detector.analyze(image_bytes, threshold=threshold)

        elapsed = round(time.time() - start_time, 2)
        logger.info(
            f"Prediksi: {result['label']} ({result['confidence']}%) | {elapsed}s"
        )

        return jsonify({
            'success':         True,
            'label':           result['label'],
            'confidence':      result['confidence'],
            'recommendation':  result['recommendation'],
            'heatmap_base64':  result['heatmap_base64'],
            'processing_time': elapsed,
        }), 200

    except ValueError as ve:
        logger.warning(f"ValueError: {ve}")
        return jsonify({'success': False, 'message': str(ve)}), 400
    except Exception as e:
        logger.error(f"Server error: {e}", exc_info=True)
        return jsonify({'success': False, 'message': 'Internal server error'}), 500
