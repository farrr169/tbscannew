# backend/app.py
import os
import logging
from flask import Flask
from flask_cors import CORS
from dotenv import load_dotenv
from routes.predict import predict_bp
from routes.health  import health_bp
from routes.notify  import notify_bp

load_dotenv()
logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

def create_app():
    app = Flask(__name__)
    CORS(app, resources={r"/api/*": {"origins": "*"}})

    app.config['MAX_CONTENT_LENGTH'] = 10 * 1024 * 1024  # 10 MB
    app.config['MODEL_PATH']          = os.getenv('MODEL_PATH', 'models/tb_mobilenetv2.h5')
    # Threshold optimal F1 dari hasil training model terbaru (ml_training/models)
    app.config['CONFIDENCE_THRESHOLD']= float(os.getenv('CONFIDENCE_THRESHOLD', '79.0'))

    # Supabase config (opsional, untuk verifikasi JWT dari Flutter)
    app.config['SUPABASE_URL']        = os.getenv('SUPABASE_URL', '')
    app.config['SUPABASE_SERVICE_KEY']= os.getenv('SUPABASE_SERVICE_KEY', '')

    app.register_blueprint(predict_bp, url_prefix='/api')
    app.register_blueprint(health_bp,  url_prefix='/api')
    app.register_blueprint(notify_bp,  url_prefix='/api')

    logger.info("TBScan Backend (Supabase) siap dijalankan")
    return app

if __name__ == '__main__':
    app = create_app()
    app.run(host='0.0.0.0', port=5000, debug=False)
