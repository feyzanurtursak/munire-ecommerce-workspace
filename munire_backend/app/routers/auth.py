from datetime import timedelta, datetime, timezone
from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session
import bcrypt
from ..database import get_db
from .. import models, schemas, auth_jwt
from ..auth_jwt import create_access_token, ACCESS_TOKEN_EXPIRE_MINUTES
from fastapi.security import OAuth2PasswordRequestForm
from pydantic import BaseModel
from jose import JWTError, jwt
import bcrypt
import secrets
from ..utils import send_order_email

router = APIRouter(prefix="/auth", tags=["Authentication"])

def get_password_hash(password: str) -> str:
    # Şifreyi byte'a çevirip bcrypt ile güvenli şekilde hashliyoruz
    pwd_bytes = password.encode('utf-8')
    salt = bcrypt.gensalt()
    hashed = bcrypt.hashpw(pwd_bytes, salt)
    return hashed.decode('utf-8')

def verify_password(plain_password: str, hashed_password: str) -> bool:
    return bcrypt.checkpw(plain_password.encode('utf-8'), hashed_password.encode('utf-8'))

@router.post("/register", response_model=schemas.UserResponse)
def register(user: schemas.UserCreate, db: Session = Depends(get_db)):
    # E-posta kullanımda mı kontrol et
    existing_user = db.query(models.User).filter(models.User.email == user.email).first()
    if existing_user:
        raise HTTPException(status_code=400, detail="Bu e-posta adresi zaten kayıtlı!")
    
    # Şifreyi hashle
    hashed_password = auth_jwt.get_password_hash(user.password)
    
    # Yeni kullanıcıyı oluştur
    new_user = models.User(
        email=user.email,
        hashed_password=hashed_password,
        first_name=user.first_name,
        last_name=user.last_name,
    )
    
    db.add(new_user)
    db.commit()
    db.refresh(new_user)
    
    return new_user

@router.post("/login")
def login(
    form_data: OAuth2PasswordRequestForm = Depends(),
    db: Session = Depends(get_db),
):
  user = db.query(models.User).filter(models.User.email == form_data.username).first()
  if not user or not bcrypt.checkpw(form_data.password.encode('utf-8'), user.hashed_password.encode('utf-8')):
    raise HTTPException(status_code=400, detail="Geçersiz e-posta veya şifre!")

  # Token verilerini hazırla
  access_token = auth_jwt.create_access_token(data={"sub": user.email})
  refresh_token = auth_jwt.create_refresh_token(data={"sub": user.email})

  return {
      "access_token": access_token,
      "refresh_token": refresh_token,
      "token_type": "bearer",
  }

@router.get("/me", response_model=schemas.UserResponse)
def get_current_user_profile(
    current_user: models.User = Depends(auth_jwt.get_current_user),
):
  # Giriş yapan kullanıcının bilgilerini döndür
  return current_user


class RefreshTokenRequest(BaseModel):
  refresh_token: str


@router.post("/refresh")
def refresh_token(request: RefreshTokenRequest):
  try:
    # Token'ı çözümle
    payload = jwt.decode(
        request.refresh_token,
        auth_jwt.SECRET_KEY,
        algorithms=[auth_jwt.ALGORITHM],
    )
    email: str = payload.get("sub")
    token_type: str = payload.get("type")

    # Bu gerçekten bir refresh token mı kontrol et
    if email is None or token_type != "refresh":
      raise HTTPException(status_code=401, detail="Geçersiz refresh token!")

    # Yeni bir access_token üret
    new_access_token = auth_jwt.create_access_token(data={"sub": email})
    return {"access_token": new_access_token, "token_type": "bearer"}

  except JWTError:
    raise HTTPException(
        status_code=401, detail="Refresh token süresi dolmuş veya geçersiz!"
    )


# Kullanıcı kendi profilini günceller
@router.put("/me", response_model=schemas.UserResponse)
def update_user_profile(
    user_update: schemas.UserUpdate,
    db: Session = Depends(get_db),
    current_user: models.User = Depends(auth_jwt.get_current_user),
):
  if user_update.email:
    # E-posta başka biri tarafından kullanılıyor mu kontrol et
    existing_user = (
        db.query(models.User)
        .filter(models.User.email == user_update.email)
        .first()
    )
    if existing_user and existing_user.id != current_user.id:
      raise HTTPException(
          status_code=400, detail="Bu e-posta adresi zaten kullanımda!"
      )
    current_user.email = user_update.email

  db.commit()
  db.refresh(current_user)
  return current_user


# Kullanıcı şifresini değiştirir
@router.put("/change-password")
def change_password(
    pass_data: schemas.PasswordChange,
    db: Session = Depends(get_db if "get_db" in globals() else get_db),
    current_user: models.User = Depends(auth_jwt.get_current_user),
):
  # 1. Eski şifre doğru mu kontrol et
  if not bcrypt.checkpw(
      pass_data.old_password.encode("utf-8"),
      current_user.hashed_password.encode("utf-8"),
  ):
    raise HTTPException(status_code=400, detail="Eski şifreniz hatalı!")

  # 2. Yeni şifreyi hashle ve kaydet
  hashed_new_password = bcrypt.hashpw(
      pass_data.new_password.encode("utf-8"), bcrypt.gensalt()
  ).decode("utf-8")
  current_user.hashed_password = hashed_new_password

  db.commit()
  return {"detail": "Şifreniz başarıyla değiştirildi!"}

class RefreshTokenRequest(BaseModel):
  refresh_token: str


# --- BURAYI EKLEMELİSİN ---
class ForgotPasswordRequest(BaseModel):
  email: str


class ResetPasswordRequest(BaseModel):
  token: str
  new_password: str
# -------------------------

# 1. Şifre Sıfırlama Talebi (Token üret ve e-posta gönder)
@router.post("/forgot-password")
def forgot_password(req: ForgotPasswordRequest, db: Session = Depends(get_db)):
  user = db.query(models.User).filter(models.User.email == req.email).first()
  if not user:
    # Güvenlik açısından kullanıcı bulunamasa bile başarılı dönülebilir
    raise HTTPException(status_code=404, detail="Bu e-posta adresiyle kayıtlı kullanıcı bulunamadı!")

  # Güvenli rastgele token üret (Örn: 32 baytlık hex string)
  token = secrets.token_hex(32)
  user.reset_token = token
  # Token 1 saat geçerli olsun
  user.reset_token_expire = datetime.now(timezone.utc) + timedelta(hours=1)
  
  db.commit()

  # Normalde burada e-posta gönderilir. Test için şimdilik konsola yazdıralım veya e-posta servisi kullanalım:
  print(f"--- ŞİFRE SIFIRLAMA TOKEN'I ({user.email}): {token} ---")
  
  # İsteğe bağlı e-posta gönderme fonksiyonu çağrılabilir:
  # send_reset_email(user.email, token)

  return {"detail": "Şifre sıfırlama talimatları e-posta adresinize gönderildi."}


# 2. Token ile Yeni Şifre Belirleme
@router.post("/reset-password")
def reset_password(req: ResetPasswordRequest, db: Session = Depends(get_db)):
  user = db.query(models.User).filter(models.User.reset_token == req.token).first()
  
  if not user:
    raise HTTPException(status_code=400, detail="Geçersiz şifre sıfırlama token'ı!")

  # Token süresi dolmuş mu kontrol et
  if user.reset_token_expire is None or user.reset_token_expire < datetime.now(timezone.utc):
    raise HTTPException(status_code=400, detail="Şifre sıfırlama token'ının süresi dolmuş!")

  # Yeni şifreyi hashle ve kaydet
  hashed_new_password = bcrypt.hashpw(req.new_password.encode('utf-8'), bcrypt.gensalt()).decode('utf-8')
  user.hashed_password = hashed_new_password
  
  # Token'ı sıfırla ki bir daha kullanılamasın
  user.reset_token = None
  user.reset_token_expire = None
  
  db.commit()

  return {"detail": "Şifreniz başarıyla yenilendi. Yeni şifrenizle giriş yapabilirsiniz."}