import smtplib
from email.message import EmailMessage
import logging
import sys
import bcrypt

def send_order_email(to_email: str, order_id: int, total_amount: float):
    # SMTP Ayarları (Test için Gmail veya Mailtrap kullanılabilir)
    SMTP_SERVER = "smtp.gmail.com"
    SMTP_PORT = 587
    SENDER_EMAIL = "senin_email_adresin@gmail.com"
    SENDER_PASSWORD = "gmail_uygulama_sifren"  # Gmail App Password

    msg = EmailMessage()
    msg.set_content(
        f"Merhaba,\n\n#{order_id} numaralı siparişiniz başarıyla alınmıştır!\n"
        f"Toplam Tutar: {total_amount} TL\n\nBizi tercih ettiğiniz için"
        " teşekkür ederiz!"
    )
    msg["Subject"] = f"Sipariş Onayı - #{order_id}"
    msg["From"] = SENDER_EMAIL
    msg["To"] = to_email

    try:
        with smtplib.SMTP(SMTP_SERVER, SMTP_PORT) as server:
            server.starttls()
            server.login(SENDER_EMAIL, SENDER_PASSWORD)
            server.send_message(msg)
        print(f"E-posta başarıyla gönderildi: {to_email}")
    except Exception as e:
        print(f"E-posta gönderilemedi: {e}")


logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s - %(levelname)s - %(name)s - %(message)s",
    handlers=[
        logging.StreamHandler(sys.stdout),  # Konsola yazdır
        logging.FileHandler("app.log", encoding="utf-8"),  # Dosyaya kaydet
    ],
)

logger = logging.getLogger("munire_backend")

def verify_password(plain_password: str, hashed_password: str) -> bool:
    # 72 bayt sınırını aşmaması için güvenli kırpma ve doğrudan bcrypt kontrolü
    password_bytes = plain_password.encode('utf-8')[:72]
    hashed_bytes = hashed_password.encode('utf-8')
    try:
        return bcrypt.checkpw(password_bytes, hashed_bytes)
    except Exception:
        return False

def get_password_hash(password: str) -> str:
    # 72 bayt sınırını aşmaması için güvenli kırpma ve doğrudan bcrypt hashleme
    password_bytes = password.encode('utf-8')[:72]
    salt = bcrypt.gensalt()
    hashed = bcrypt.hashpw(password_bytes, salt)
    return hashed.decode('utf-8')