from flask import Blueprint, jsonify
import os, time

health_bp = Blueprint('health', __name__)

@health_bp.route('/health', methods=['GET'])
def health():
    model_path = os.getenv('MODEL_PATH', 'models/tb_mobilenetv2.h5')
    return jsonify({
        'status': 'ok', 'service': 'TBScan Backend API (Supabase)',
        'version': '2.0.0', 'model_ready': os.path.exists(model_path),
        'supabase_config': bool(os.getenv('SUPABASE_URL', '')),
        'timestamp': int(time.time()),
    }), 200
