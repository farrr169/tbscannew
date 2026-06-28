# backend/utils/supabase_client.py
"""
Supabase client singleton untuk backend Flask.
Menggunakan SERVICE_ROLE key agar bisa bypass RLS untuk operasi backend.
"""
import os
import logging
from supabase import create_client, Client

logger = logging.getLogger(__name__)
_client: Client | None = None

def get_supabase() -> Client:
    """Return Supabase client singleton dengan SERVICE_ROLE key."""
    global _client
    if _client is None:
        url = os.getenv('SUPABASE_URL', '')
        key = os.getenv('SUPABASE_SERVICE_KEY', '')
        if not url or not key:
            logger.warning("SUPABASE_URL atau SUPABASE_SERVICE_KEY belum diisi di .env")
        else:
            _client = create_client(url, key)
            logger.info("Supabase client berhasil diinisialisasi")
    return _client
