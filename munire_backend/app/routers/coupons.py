from datetime import datetime, timezone, timedelta
from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session
from typing import List, Optional
from pydantic import BaseModel
from .. import database, models, schemas, auth_jwt

router = APIRouter(prefix="/coupons", tags=["Coupons & Discounts"])


class CouponAssignPayload(BaseModel):
    code: str
    discount_type: str = "percent"  # 'percent' (%) veya 'fixed' (TL)
    discount_value: float  # Örn: 20 (%20) veya 100.0 (100 TL)
    min_order_amount: Optional[float] = 0.0
    valid_until: Optional[str] = None
    valid_days: Optional[int] = None
    target_type: Optional[str] = "all"
    user_ids: Optional[List[int]] = None
    min_order_count: Optional[int] = 1


# 1. Admin Tüm Kuponları Listeler
@router.get("/", response_model=List[schemas.CouponResponse])
@router.get("", response_model=List[schemas.CouponResponse])
def get_all_coupons(
    db: Session = Depends(database.get_db),
    current_user: models.User = Depends(auth_jwt.get_current_admin_user),
):
    return db.query(models.Coupon).order_by(models.Coupon.id.desc()).all()


# 2. Admin Yeni Kupon Oluşturur (POST /coupons/ ve POST /coupons)
@router.post("/", response_model=schemas.CouponResponse)
@router.post("", response_model=schemas.CouponResponse)
def create_coupon_direct(
    payload: CouponAssignPayload,
    db: Session = Depends(database.get_db),
    current_user: models.User = Depends(auth_jwt.get_current_admin_user),
):
    clean_code = payload.code.strip().upper()
    valid_until = None

    if payload.valid_until:
        try:
            valid_until = datetime.fromisoformat(payload.valid_until.replace("Z", "+00:00"))
        except Exception:
            valid_until = datetime.now(timezone.utc) + timedelta(days=30)
    elif payload.valid_days and payload.valid_days > 0:
        valid_until = datetime.now(timezone.utc) + timedelta(days=payload.valid_days)

    coupon = db.query(models.Coupon).filter(models.Coupon.code == clean_code).first()

    if coupon:
        coupon.discount_type = payload.discount_type
        coupon.discount_value = payload.discount_value
        coupon.discount_percent = int(payload.discount_value) if payload.discount_type == "percent" else 0
        coupon.min_order_amount = payload.min_order_amount or 0.0
        coupon.valid_until = valid_until
        coupon.is_global = True
        coupon.active = True
    else:
        coupon = models.Coupon(
            code=clean_code,
            discount_type=payload.discount_type,
            discount_value=payload.discount_value,
            discount_percent=int(payload.discount_value) if payload.discount_type == "percent" else 0,
            min_order_amount=payload.min_order_amount or 0.0,
            valid_until=valid_until,
            is_global=True,
            active=True,
        )
        db.add(coupon)

    db.commit()
    db.refresh(coupon)
    return coupon


# 3. Kullanıcının Kendi Aktif Kuponlarını Listele
@router.get("/my-coupons")
def get_my_coupons(
    db: Session = Depends(database.get_db),
    current_user: models.User = Depends(auth_jwt.get_current_user),
):
    now = datetime.now(timezone.utc)
    used_coupon_ids = {
        uc.coupon_id
        for uc in db.query(models.UserCoupon)
        .filter(
            models.UserCoupon.user_id == current_user.id,
            models.UserCoupon.is_used == True,
        )
        .all()
    }

    assigned_user_coupon_ids = {
        uc.coupon_id
        for uc in db.query(models.UserCoupon)
        .filter(
            models.UserCoupon.user_id == current_user.id,
            models.UserCoupon.is_used == False,
        )
        .all()
    }

    all_active_coupons = (
        db.query(models.Coupon)
        .filter(models.Coupon.active == True)
        .all()
    )

    valid_coupons = []
    for c in all_active_coupons:
        if c.id in used_coupon_ids:
            continue

        is_glob = (c.is_global is None or c.is_global is True or c.is_global == 1)
        is_assigned_to_me = c.id in assigned_user_coupon_ids

        if not is_glob and not is_assigned_to_me:
            continue

        if c.valid_until:
            v_date = c.valid_until
            if v_date.tzinfo is None:
                v_date = v_date.replace(tzinfo=timezone.utc)
            if v_date < now:
                continue

        valid_coupons.append(c)

    return [
        {
            "id": c.id,
            "code": c.code,
            "discount_type": getattr(c, "discount_type", None) or "percent",
            "discount_value": float(getattr(c, "discount_value", 0) or getattr(c, "discount_percent", 0) or 0),
            "discount_percent": int(getattr(c, "discount_percent", 0) or getattr(c, "discount_value", 0) or 0),
            "min_order_amount": float(getattr(c, "min_order_amount", 0) or 0.0),
            "is_global": bool(c.is_global) if c.is_global is not None else True,
            "valid_until": c.valid_until.isoformat() if c.valid_until else None,
        }
        for c in valid_coupons
    ]


# 4. Kupon Aktif/Pasif Yapma ve Silme
@router.put("/{coupon_id}/toggle")
def toggle_coupon(coupon_id: int, db: Session = Depends(database.get_db), current_user: models.User = Depends(auth_jwt.get_current_admin_user)):
    coupon = db.query(models.Coupon).filter(models.Coupon.id == coupon_id).first()
    if not coupon:
        raise HTTPException(status_code=404, detail="Kupon bulunamadı!")
    coupon.active = not coupon.active
    db.commit()
    return coupon

@router.delete("/{coupon_id}")
def delete_coupon(coupon_id: int, db: Session = Depends(database.get_db), current_user: models.User = Depends(auth_jwt.get_current_admin_user)):
    coupon = db.query(models.Coupon).filter(models.Coupon.id == coupon_id).first()
    if not coupon:
        raise HTTPException(status_code=404, detail="Kupon bulunamadı!")
    db.delete(coupon)
    db.commit()
    return {"detail": f"{coupon.code} kuponu silindi!"}


# 5. Sepette Kupon Uygulama
@router.post("/apply")
def apply_coupon(
    coupon_data: schemas.CouponApply,
    db: Session = Depends(database.get_db),
    current_user: models.User = Depends(auth_jwt.get_current_user),
):
    clean_code = coupon_data.code.strip().upper()
    coupon = db.query(models.Coupon).filter(models.Coupon.code == clean_code).first()

    if not coupon or not coupon.active:
        raise HTTPException(status_code=404, detail="Geçersiz veya pasif kupon kodu!")

    if coupon.valid_until:
        v_date = coupon.valid_until
        if v_date.tzinfo is None:
            v_date = v_date.replace(tzinfo=timezone.utc)
        if v_date < datetime.now(timezone.utc):
            raise HTTPException(status_code=400, detail="Bu kuponun son kullanım süresi dolmuştur!")

    cart = db.query(models.Cart).filter(models.Cart.user_id == current_user.id).first()
    if not cart or not cart.items:
        raise HTTPException(status_code=400, detail="Sepetiniz boş!")

    subtotal = sum(item.product.price * item.quantity for item in cart.items)

    if coupon.min_order_amount and coupon.min_order_amount > 0 and subtotal < coupon.min_order_amount:
        raise HTTPException(
            status_code=400,
            detail=f"Bu kuponu kullanabilmek için sepet tutarınız en az {coupon.min_order_amount:.2f} TL olmalıdır! (Mevcut Sepet: {subtotal:.2f} TL)",
        )

    if coupon.discount_type == "fixed":
        discount_amount = min(subtotal, coupon.discount_value)
    else:
        d_val = coupon.discount_value if coupon.discount_value > 0 else float(coupon.discount_percent or 0)
        discount_amount = (subtotal * d_val) / 100

    final_total = max(0.0, subtotal - discount_amount)
    discount_display = f"%{int(coupon.discount_value)}" if coupon.discount_type == "percent" else f"{coupon.discount_value:.2f} TL"

    return {
        "coupon_code": coupon.code,
        "discount_type": coupon.discount_type,
        "discount_amount": discount_amount,
        "subtotal": subtotal,
        "final_total": final_total,
        "detail": f"{discount_display} indirim başarıyla uygulandı!",
    }
