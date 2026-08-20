from datetime import datetime, timezone
from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session
from typing import List
from .. import database, models, schemas, auth_jwt

router = APIRouter(prefix="/coupons", tags=["Coupons & Discounts"])


# 1. Admin yeni kupon oluşturur
@router.post("/", response_model=schemas.CouponResponse)
def create_coupon(
    coupon: schemas.CouponCreate,
    db: Session = Depends(database.get_db),
    current_user: models.User = Depends(auth_jwt.get_current_admin_user),
):
  existing = (
      db.query(models.Coupon)
      .filter(models.Coupon.code == coupon.code.upper())
      .first()
  )
  if existing:
    raise HTTPException(status_code=400, detail="Bu kupon kodu zaten mevcut!")

  new_coupon = models.Coupon(
      code=coupon.code.upper(),
      discount_percent=coupon.discount_percent,
      valid_until=coupon.valid_until,
  )
  db.add(new_coupon)
  db.commit()
  db.refresh(new_coupon)
  return new_coupon


# 2. Kullanıcı kupon sorgular/uygular (Sepet tutarından ne kadar düşeceğini hesaplar)
@router.post("/apply")
def apply_coupon(
    coupon_data: schemas.CouponApply,
    db: Session = Depends(database.get_db),
    current_user: models.User = Depends(auth_jwt.get_current_user),
):
  coupon = (
      db.query(models.Coupon)
      .filter(models.Coupon.code == coupon_data.code.upper())
      .first()
  )

  if not coupon or not coupon.active:
    raise HTTPException(
        status_code=404, detail="Geçersiz veya süresi dolmuş kupon kodu!"
    )

  # Son kullanma tarihi kontrolü
  if coupon.valid_until and coupon.valid_until < datetime.now(timezone.utc):
    raise HTTPException(
        status_code=400, detail="Bu kuponun kullanım süresi dolmuştur!"
    )

  # Kullanıcının sepetini bul ve toplam tutarı hesapla
  cart = (
      db.query(models.Cart).filter(models.Cart.user_id == current_user.id).first()
  )
  if not cart or not cart.items:
    raise HTTPException(status_code=400, detail="Sepetiniz boş!")

  subtotal = sum(item.product.price * item.quantity for item in cart.items)
  discount_amount = (subtotal * coupon.discount_percent) / 100
  final_total = subtotal - discount_amount

  return {
      "coupon_code": coupon.code,
      "discount_percent": coupon.discount_percent,
      "subtotal": subtotal,
      "discount_amount": discount_amount,
      "final_total": final_total,
      "detail": (
          f"%{coupon.discount_percent} indirim başarıyla uygulandı!"
      ),
  }