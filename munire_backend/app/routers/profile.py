from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session
from typing import List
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


# --- BULUT VERİTABANI ADRES YÖNETİMİ ---
@router.get("/addresses", response_model=List[schemas.AddressResponse])
def get_user_addresses(
    db: Session = Depends(database.get_db),
    current_user: models.User = Depends(auth_jwt.get_current_user)
):
    return db.query(models.UserAddress).filter(models.UserAddress.user_id == current_user.id).order_by(models.UserAddress.id.desc()).all()


@router.post("/addresses", response_model=schemas.AddressResponse)
def create_user_address(
    addr: schemas.AddressCreate,
    db: Session = Depends(database.get_db),
    current_user: models.User = Depends(auth_jwt.get_current_user)
):
    new_addr = models.UserAddress(
        user_id=current_user.id,
        title=addr.title.strip() if addr.title else "Evim",
        full_name=addr.full_name.strip(),
        phone=addr.phone.strip(),
        city=addr.city.strip(),
        district=addr.district.strip(),
        full_address=addr.full_address.strip(),
        is_default=addr.is_default or False
    )
    db.add(new_addr)
    db.commit()
    db.refresh(new_addr)
    return new_addr


@router.delete("/addresses/{address_id}")
def delete_user_address(
    address_id: int,
    db: Session = Depends(database.get_db),
    current_user: models.User = Depends(auth_jwt.get_current_user)
):
    addr = db.query(models.UserAddress).filter(models.UserAddress.id == address_id, models.UserAddress.user_id == current_user.id).first()
    if not addr:
        raise HTTPException(status_code=404, detail="Adres bulunamadı!")
    db.delete(addr)
    db.commit()
    return {"detail": "Adres başarıyla silindi."}


# --- DİNAMİK MAĞAZA VE KARGO AYARLARI ---
@router.get("/store-settings", response_model=schemas.StoreSettingsResponse)
def get_store_settings(db: Session = Depends(database.get_db)):
    fee_setting = db.query(models.StoreSetting).filter(models.StoreSetting.key == "shipping_fee").first()
    limit_setting = db.query(models.StoreSetting).filter(models.StoreSetting.key == "free_shipping_min_amount").first()
    
    fee = float(fee_setting.value) if fee_setting else 49.90
    limit = float(limit_setting.value) if limit_setting else 300.0
    return schemas.StoreSettingsResponse(shipping_fee=fee, free_shipping_min_amount=limit)


@router.put("/store-settings", response_model=schemas.StoreSettingsResponse)
def update_store_settings(
    settings: schemas.StoreSettingsUpdate,
    db: Session = Depends(database.get_db),
    current_user: models.User = Depends(auth_jwt.get_current_admin_user)
):
    if settings.shipping_fee is not None:
        fee_s = db.query(models.StoreSetting).filter(models.StoreSetting.key == "shipping_fee").first()
        if fee_s:
            fee_s.value = str(settings.shipping_fee)
        else:
            db.add(models.StoreSetting(key="shipping_fee", value=str(settings.shipping_fee)))
            
    if settings.free_shipping_min_amount is not None:
        limit_s = db.query(models.StoreSetting).filter(models.StoreSetting.key == "free_shipping_min_amount").first()
        if limit_s:
            limit_s.value = str(settings.free_shipping_min_amount)
        else:
            db.add(models.StoreSetting(key="free_shipping_min_amount", value=str(settings.free_shipping_min_amount)))
            
    db.commit()
    return get_store_settings(db)


@router.delete("/delete-account")
def delete_account(
    db: Session = Depends(database.get_db),
    current_user: models.User = Depends(auth_jwt.get_current_user)
):
    cart = db.query(models.Cart).filter(models.Cart.user_id == current_user.id).first()
    if cart:
        db.query(models.CartItem).filter(models.CartItem.cart_id == cart.id).delete()
        db.delete(cart)

    db.query(models.Wishlist).filter(models.Wishlist.user_id == current_user.id).delete()
    db.query(models.UserCoupon).filter(models.UserCoupon.user_id == current_user.id).delete()
    db.query(models.Notification).filter(models.Notification.user_id == current_user.id).delete()
    db.query(models.UserAddress).filter(models.UserAddress.user_id == current_user.id).delete()

    db.delete(current_user)
    db.commit()
    return {"detail": "Hesabınız ve tüm verileriniz başarıyla silindi."}
