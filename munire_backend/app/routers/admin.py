from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session
from sqlalchemy import func
from .. import database, models, auth_jwt, schemas
from typing import List


router = APIRouter(prefix="/admin", tags=["Admin Dashboard"])

@router.get("/stats")
def get_admin_statistics(
    db: Session = Depends(database.get_db),
    current_user: models.User = Depends(auth_jwt.get_current_admin_user), # Sadece admin!
):
    total_users = db.query(models.User).count()
    total_products = db.query(models.Product).count()
    total_orders = db.query(models.Order).count()
    total_revenue = db.query(func.sum(models.Order.total_amount)).scalar() or 0.0
    # Not: Order.status default değeri "pending" (models.py). Önceden burada
    # "Beklemede" aranıyordu, siparişler hiçbir zaman bu string ile
    # oluşmadığı için sayaç her zaman 0 dönüyordu.
    pending_orders_count = db.query(models.Order).filter(models.Order.status == "pending").count()

    return {
        "total_users": total_users,
        "total_products": total_products,
        "total_orders": total_orders,
        "total_revenue": total_revenue,
        "pending_orders_count": pending_orders_count,
    }



@router.get("/low-stock-products", response_model=List[schemas.ProductResponse])
def get_low_stock_products(
    threshold: int = 5,  # Varsayılan olarak stoğu 5 ve altı olanlar
    db: Session = Depends(database.get_db),
    current_user: models.User = Depends(auth_jwt.get_current_admin_user), # Sadece admin!
):
    low_stock_products = (
        db.query(models.Product)
        .filter(models.Product.stock <= threshold)
        .all()
    )
    return low_stock_products

# Admin tüm siparişleri listeler
@router.get("/orders", response_model=List[schemas.OrderResponse])
def get_all_admin_orders(
    db: Session = Depends(database.get_db),
    current_user: models.User = Depends(auth_jwt.get_current_admin_user),
):
    orders = (
        db.query(models.Order)
        .order_by(models.Order.created_at.desc())
        .all()
    )
    return orders


# Admin sipariş durumunu ve kargo bilgilerini günceller
@router.put("/orders/{order_id}/status", response_model=schemas.OrderResponse)
def update_order_status(
    order_id: int,
    shipping_data: schemas.OrderStatusUpdate,
    db: Session = Depends(database.get_db),
    current_user: models.User = Depends(auth_jwt.get_current_admin_user),
):
    order = db.query(models.Order).filter(models.Order.id == order_id).first()
    if not order:
        raise HTTPException(status_code=404, detail="Sipariş bulunamadı!")

    order.status = shipping_data.status
    if shipping_data.tracking_number:
        order.tracking_number = shipping_data.tracking_number
    if shipping_data.shipping_company:
        order.shipping_company = shipping_data.shipping_company

    db.commit()
    db.refresh(order)
    return order

# Admin Kullanıcı Listesi (Kişi bazlı bildirim ve kupon için)
@router.get("/users")
def get_all_users(
    db: Session = Depends(database.get_db),
    current_user: models.User = Depends(auth_jwt.get_current_admin_user),
):
    users = db.query(models.User).all()
    return [{"id": u.id, "email": u.email, "name": f"{u.first_name} {u.last_name}"} for u in users]
