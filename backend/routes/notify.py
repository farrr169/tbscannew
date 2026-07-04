# backend/routes/notify.py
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
    label          = data.get('label', 'NORMAL')
    confidence     = data.get('confidence', 0)
    recommendation = data.get('recommendation', '-')

    if not to_email:
        return jsonify({'success': False, 'message': 'to_email wajib diisi'}), 400

    is_positive    = label == 'TB POSITIF'
    status_color   = '#C62828' if is_positive else '#2E7D32'
    status_bg      = '#FFEBEE' if is_positive else '#E8F5E9'
    status_icon    = '⚠️' if is_positive else '✅'
    subject        = f'[TBScan] Hasil Scan: {label} — {patient_name}'

    html = f"""
    <div style="font-family:Arial,sans-serif;max-width:600px;margin:0 auto;
                border:1px solid #e0e0e0;border-radius:8px;overflow:hidden;">

      <!-- Header -->
      <div style="background:#1565C0;padding:20px;text-align:center;">
        <h2 style="color:white;margin:0;">TBScan</h2>
        <p style="color:#90CAF9;margin:4px 0 0;">TB Detection with Explainable AI</p>
      </div>

      <!-- Body -->
      <div style="padding:24px;">
        <p style="color:#333;">Pemeriksaan X-Ray telah selesai dilakukan.</p>

        <!-- Hasil -->
        <div style="background:{status_bg};border:2px solid {status_color};
                    border-radius:8px;padding:16px;margin:16px 0;text-align:center;">
          <div style="font-size:32px;">{status_icon}</div>
          <div style="font-size:22px;font-weight:bold;color:{status_color};">
            {label}
          </div>
          <div style="font-size:18px;color:{status_color};margin-top:4px;">
            Confidence: {confidence}%
          </div>
        </div>

        <!-- Detail -->
        <table style="width:100%;border-collapse:collapse;margin:16px 0;">
          <tr style="background:#f5f5f5;">
            <td style="padding:10px;font-weight:bold;width:40%;">Nama Pasien</td>
            <td style="padding:10px;">{patient_name}</td>
          </tr>
          <tr>
            <td style="padding:10px;font-weight:bold;">Hasil Analisis</td>
            <td style="padding:10px;color:{status_color};font-weight:bold;">{label}</td>
          </tr>
          <tr style="background:#f5f5f5;">
            <td style="padding:10px;font-weight:bold;">Tingkat Kepercayaan</td>
            <td style="padding:10px;">{confidence}%</td>
          </tr>
          <tr>
            <td style="padding:10px;font-weight:bold;vertical-align:top;">Rekomendasi</td>
            <td style="padding:10px;">{recommendation}</td>
          </tr>
        </table>

        <p style="color:#666;font-size:12px;border-top:1px solid #e0e0e0;
                  padding-top:12px;margin-top:16px;">
          ⚠️ <em>Hasil ini adalah skrining awal AI, bukan diagnosis medis resmi.
          Konsultasikan dengan dokter untuk pemeriksaan lanjutan.</em>
        </p>
      </div>

      <!-- Footer -->
      <div style="background:#f5f5f5;padding:12px;text-align:center;">
        <p style="color:#999;font-size:11px;margin:0;">
          Email ini dikirim otomatis oleh sistem TBScan.
        </p>
      </div>
    </div>
    """

    try:
        _send_email(to_email, subject, html)
        logger.info(f"Email scan result terkirim ke {to_email} ({label})")
        return jsonify({'success': True}), 200
    except Exception as e:
        logger.error(f"Gagal kirim email: {e}", exc_info=True)
        return jsonify({'success': False, 'message': str(e)}), 500
