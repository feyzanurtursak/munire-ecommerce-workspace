from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session
from .. import models, schemas, database, auth_jwt
from ..utils import logger

router = APIRouter(prefix="/profile", tags=["Profile"])

@router.get("/me", response_model=schemas.UserResponse)
def get_me(current_user: models.User = Depends(auth_jwt.get_current_user)):
    return current_user

@router.put("/update", response_model=schemas.UserResponse)
def update_profile(
    user_update: schemas.UserUpdate,
    db: Session = Depends(database.get_db),
    current_user: models.User = Depends(auth_jwt.get_current_user)
):
    # Güncellenecek alanları kontrol et
    if user_update.first_name:
        current_user.first_name = user_update.first_name
    if user_update.last_name:
        current_user.last_name = user_update.last_name
    if user_update.email:
        existing = db.query(models.User).filter(models.User.email == user_update.email).first()
        if existing and existing.id != current_user.id:
            raise HTTPException(status_code=400, detail="Bu e-posta zaten kullanımda!")
        current_user.email = user_update.email
    
    db.commit()
    db.refresh(current_user)
    logger.info(f"Kullanıcı profili güncellendi: {current_user.email}")
    return current_user

@router.post("/change-password")
def change_password(
    pwd_data: schemas.PasswordChange,
    db: Session = Depends(database.get_db),
    current_user: models.User = Depends(auth_jwt.get_current_user)
):
    # Doğrudan utils.py üzerinden çağırıyoruz:
    from ..utils import verify_password, get_password_hash

    if not verify_password(pwd_data.old_password, current_user.hashed_password):
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="Eski şifre hatalı")

    current_user.hashed_password = get_password_hash(pwd_data.new_password)
    db.commit()
    return {"detail": "Şifre başarıyla güncellendi"}


# 4. Kullanıcı Hesabını ve Tüm Verilerini Silme (Google Play Zorunlu Şartı)
@router.delete("/delete-account")
def delete_account(
    db: Session = Depends(database.get_db),
    current_user: models.User = Depends(auth_jwt.get_current_user)
):
    # 1. Kullanıcının sepetini ve sepet kalemlerini temizle
    cart = db.query(models.Cart).filter(models.Cart.user_id == current_user.id).first()
    if cart:
        db.query(models.CartItem).filter(models.CartItem.cart_id == cart.id).delete()
        db.delete(cart)

    # 2. Favorileri sil
    db.query(models.Wishlist).filter(models.Wishlist.user_id == current_user.id).delete()

    # 3. Tanımlı kupon kayıtlarını sil
    db.query(models.UserCoupon).filter(models.UserCoupon.user_id == current_user.id).delete()

    # 4. Bildirimleri sil
    db.query(models.Notification).filter(models.Notification.user_id == current_user.id).delete()

    # 5. Kullanıcı hesabını sil
    db.delete(current_user)
    db.commit()
    return {"detail": "Hesabınız ve tüm verileriniz başarıyla silindi."}
