# backend/routes/notify.py
"""
Notifikasi email — dikirim lewat SMTP (Gmail App Password atau provider lain),
tidak butuh layanan pihak ketiga berbayar. Dipanggil dari Flutter setelah
hasil pemeriksaan TB POSITIF disimpan.
"""
import os
import logging
import smtplib
from email.mime.multipart import MIMEMultipart
from email.mime.text import MIMEText
from flask import Blueprint, request, jsonify

logger    = logging.getLogger(__name__)
notify_bp = Blueprint('notify', __name__)


def _send_email(to_email: str, subject: str, html_body: str) -> None:
    smtp_host = os.getenv('SMTP_HOST', 'smtp.gmail.com')
    smtp_port = int(os.getenv('SMTP_PORT', '587'))
    smtp_user = os.getenv('SMTP_USER', '')
    smtp_pass = os.getenv('SMTP_PASSWORD', '')
    smtp_from = os.getenv('SMTP_FROM', smtp_user)

    if not smtp_user or not smtp_pass:
        raise RuntimeError('SMTP_USER/SMTP_PASSWORD belum diisi di .env')

    msg = MIMEMultipart('alternative')
    msg['Subject'] = subject
    msg['From']    = smtp_from
    msg['To']      = to_email
    msg.attach(MIMEText(html_body, 'html'))

    with smtplib.SMTP(smtp_host, smtp_port) as server:
        server.starttls()
        server.login(smtp_user, smtp_pass)
        server.sendmail(smtp_from, [to_email], msg.as_string())


@notify_bp.route('/notify/tb-alert', methods=['POST'])
def tb_alert():
    data = request.get_json(silent=True) or {}

    to_email       = data.get('to_email')
    patient_name   = data.get('patient_name', '-')
    confidence     = data.get('confidence', 0)
    recommendation = data.get('recommendation', '-')

    if not to_email:
        return jsonify({'success': False, 'message': 'to_email wajib diisi'}), 400

    subject = f'[TBScan] Hasil TB Positif — {patient_name}'
    html = f"""
        <p>Pemeriksaan atas nama <b>{patient_name}</b> menunjukkan hasil
        <b>TB POSITIF</b> dengan confidence {confidence}%.</p>
        <p><b>Rekomendasi:</b> {recommendation}</p>
        <p>Silakan buka aplikasi TBScan untuk detail lengkap dan tindak lanjut.</p>
        <p style="color:#888;font-size:12px">Email ini dikirim otomatis oleh sistem TBScan.</p>
    """

    try:
        _send_email(to_email, subject, html)
        logger.info(f"Email TB alert terkirim ke {to_email}")
        return jsonify({'success': True}), 200
    except Exception as e:
        logger.error(f"Gagal kirim email: {e}", exc_info=True)
        return jsonify({'success': False, 'message': str(e)}), 500
