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
    min_order_amount: Optional[float] = 0.0  # Alt limit
    valid_days: Optional[int] = None  # Kaç gün geçerli (Örn: 7, 30 gün)
    target_type: str  # 'all', 'specific_users', 'no_orders', 'frequent_buyers'
    user_ids: Optional[List[int]] = None
    min_order_count: Optional[int] = 1


# 1. Admin Tüm Kuponları Listeler
@router.get("/", response_model=List[schemas.CouponResponse])
def get_all_coupons(
    db: Session = Depends(database.get_db),
    current_user: models.User = Depends(auth_jwt.get_current_admin_user),
):
    return db.query(models.Coupon).order_by(models.Coupon.id.desc()).all()

# 2. Kullanıcının Kendi Aktif & Henüz Kullanmadığı Kuponlarını Listele
@router.get("/my-coupons")
def get_my_coupons(
    db: Session = Depends(database.get_db),
    current_user: models.User = Depends(auth_jwt.get_current_user),
):
    now = datetime.now(timezone.utc)

    # 1. Kullanıcının daha önce KULLANDIĞI kupon ID'leri
    used_coupon_ids = {
        uc.coupon_id
        for uc in db.query(models.UserCoupon)
        .filter(
            models.UserCoupon.user_id == current_user.id,
            models.UserCoupon.is_used == True,
        )
        .all()
    }

    # 2. Kullanıcıya özel ATANMIŞ (ve henüz kullanılmamış) kupon ID'leri
    assigned_user_coupon_ids = {
        uc.coupon_id
        for uc in db.query(models.UserCoupon)
        .filter(
            models.UserCoupon.user_id == current_user.id,
            models.UserCoupon.is_used == False,
        )
        .all()
    }

    # 3. Veritabanındaki tüm aktif kuponları çekelim
    all_active_coupons = (
        db.query(models.Coupon)
        .filter(models.Coupon.active == True)
        .all()
    )

    valid_coupons = []
    for c in all_active_coupons:
        # Kullanıcı bu kuponu daha önce kullandıysa gösterme
        if c.id in used_coupon_ids:
            continue

        # Kupon genel mi yoksa bu kullanıcıya özel mi atanmış kontrolü
        is_glob = (c.is_global is None or c.is_global is True or c.is_global == 1)
        is_assigned_to_me = c.id in assigned_user_coupon_ids

        # Eğer kupon genel değilse ve bu kullanıcıya özel atanmamışsa gösterme
        if not is_glob and not is_assigned_to_me:
            continue

        # Son kullanım tarihi geçmiş mi kontrolü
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


# 3. Admin İçin Kullanıcı Listesi
@router.get("/targetable-users")
def get_targetable_users(
    db: Session = Depends(database.get_db),
    current_user: models.User = Depends(auth_jwt.get_current_admin_user),
):
    users = db.query(models.User).all()
    results = []
    for u in users:
        order_count = db.query(models.Order).filter(models.Order.user_id == u.id).count()
        results.append({
            "id": u.id,
            "email": u.email,
            "name": f"{u.first_name or ''} {u.last_name or ''}".strip(),
            "order_count": order_count,
        })
    return results


# 4. Admin Kupon Tanımlama (Yüzde / TL / Alt Limit / Son Kullanım Tarihi)
@router.post("/create-targeted")
def create_targeted_coupon(
    payload: CouponAssignPayload,
    db: Session = Depends(database.get_db),
    current_user: models.User = Depends(auth_jwt.get_current_admin_user),
):
    clean_code = payload.code.strip().upper()
    is_global = payload.target_type == "all"

    # Son kullanım tarihi hesapla
    valid_until = None
    if payload.valid_days and payload.valid_days > 0:
        valid_until = datetime.now(timezone.utc) + timedelta(days=payload.valid_days)

    coupon = db.query(models.Coupon).filter(models.Coupon.code == clean_code).first()

    if coupon:
        coupon.discount_type = payload.discount_type
        coupon.discount_value = payload.discount_value
        coupon.discount_percent = int(payload.discount_value) if payload.discount_type == "percent" else 0
        coupon.min_order_amount = payload.min_order_amount or 0.0
        coupon.valid_until = valid_until
        coupon.is_global = is_global
        coupon.active = True
    else:
        coupon = models.Coupon(
            code=clean_code,
            discount_type=payload.discount_type,
            discount_value=payload.discount_value,
            discount_percent=int(payload.discount_value) if payload.discount_type == "percent" else 0,
            min_order_amount=payload.min_order_amount or 0.0,
            valid_until=valid_until,
            is_global=is_global,
            active=True,
        )
        db.add(coupon)

    db.commit()
    db.refresh(coupon)

    discount_text = f"%{int(payload.discount_value)}" if payload.discount_type == "percent" else f"{payload.discount_value:.0f} TL"

    if is_global:
        return {"detail": f"{clean_code} kuponu ({discount_text} indirim) tüm kullanıcılara tanımlandı! 🌿"}

    # Hedef Kitle Belirleme
    target_users = []
    if payload.target_type == "specific_users" and payload.user_ids:
        target_users = db.query(models.User).filter(models.User.id.in_(payload.user_ids)).all()
    elif payload.target_type == "no_orders":
        target_users = db.query(models.User).filter(~models.User.orders.any()).all()
    elif payload.target_type == "frequent_buyers":
        min_orders = payload.min_order_count or 1
        all_users = db.query(models.User).all()
        for u in all_users:
            if len(u.orders) >= min_orders:
                target_users.append(u)

    assigned_count = 0
    for u in target_users:
        existing_assignment = (
            db.query(models.UserCoupon)
            .filter(
                models.UserCoupon.user_id == u.id,
                models.UserCoupon.coupon_id == coupon.id,
            )
            .first()
        )
        if not existing_assignment:
            db.add(models.UserCoupon(user_id=u.id, coupon_id=coupon.id, is_used=False))
        else:
            existing_assignment.is_used = False

        limit_info = f" (Alt Limit: {payload.min_order_amount:.0f} TL)" if payload.min_order_amount and payload.min_order_amount > 0 else ""
        db.add(models.Notification(
            user_id=u.id,
            title=f"Size Özel {discount_text} İndirim Kuponu! 🌿",
            message=f"Hesabınıza '{clean_code}' kodlu indirim kuponu tanımlandı{limit_info}. Keyifli alışverişler!",
            type="kampanya",
        ))
        assigned_count += 1

    db.commit()
    return {"detail": f"{clean_code} kuponu ({discount_text} indirim) {assigned_count} kullanıcıya özel tanımlandı! 🎉"}


# 5. Kupon Silme & Toggle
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


# 6. Sepette Kupon Uygulama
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

    # Tarih kontrolü
    if coupon.valid_until:
        v_date = coupon.valid_until
        if v_date.tzinfo is None:
            v_date = v_date.replace(tzinfo=timezone.utc)
        if v_date < datetime.now(timezone.utc):
            raise HTTPException(status_code=400, detail="Bu kuponun son kullanım süresi dolmuştur!")

    # Daha önce kullanıldı mı kontrolü
    already_used = (
        db.query(models.UserCoupon)
        .filter(
            models.UserCoupon.user_id == current_user.id,
            models.UserCoupon.coupon_id == coupon.id,
            models.UserCoupon.is_used == True,
        )
        .first()
    )
    if already_used:
        raise HTTPException(status_code=400, detail="Bu indirim kuponunu daha önce kullandınız!")

    if not coupon.is_global:
        user_coupon = (
            db.query(models.UserCoupon)
            .filter(
                models.UserCoupon.user_id == current_user.id,
                models.UserCoupon.coupon_id == coupon.id,
            )
            .first()
        )
        if not user_coupon:
            raise HTTPException(status_code=403, detail="Bu kupon sizin hesabınıza tanımlı değil!")

    cart = db.query(models.Cart).filter(models.Cart.user_id == current_user.id).first()
    if not cart or not cart.items:
        raise HTTPException(status_code=400, detail="Sepetiniz boş!")

    subtotal = sum(item.product.price * item.quantity for item in cart.items)

    # Minimum Sepet Tutarı (Alt Limit) Kontrolü
    if coupon.min_order_amount and coupon.min_order_amount > 0 and subtotal < coupon.min_order_amount:
        raise HTTPException(
            status_code=400,
            detail=f"Bu kuponu kullanabilmek için sepet tutarınız en az {coupon.min_order_amount:.2f} TL olmalıdır! (Mevcut Sepet: {subtotal:.2f} TL)",
        )

    # İndirim Hesaplama (Yüzde veya Sabit TL)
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
