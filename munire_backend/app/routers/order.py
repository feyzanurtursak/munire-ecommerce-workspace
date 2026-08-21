from fastapi import APIRouter, Depends, HTTPException, status, BackgroundTasks
from sqlalchemy.orm import Session
from typing import List
from .. import database, models, schemas, auth_jwt
from ..auth_jwt import get_current_admin_user
from ..utils import send_order_email
from ..utils import logger

router = APIRouter(prefix="/orders", tags=["Orders"])


@router.post("/", response_model=schemas.OrderResponse)
def create_order(
    order_data: schemas.OrderCreate,
    background_tasks: BackgroundTasks,
    db: Session = Depends(database.get_db),
    current_user: models.User = Depends(auth_jwt.get_current_user),
):
  logger.info(
      f"Kullanıcı ID {current_user.id} için yeni sipariş oluşturuluyor..."
  )
  # 1. Kullanıcının sepetini bul
  cart = (
      db.query(models.Cart).filter(models.Cart.user_id == current_user.id).first()
  )

  if not cart or not cart.items:
    raise HTTPException(status_code=400, detail="Sepetiniz boş!")

  # 2. Stok Kontrolü: Sepetteki her ürün için yeterli stok var mı?
  for item in cart.items:
    product = item.product
    if product.stock < item.quantity:
      raise HTTPException(
          status_code=400,
          detail=(
              f"Yetersiz stok! '{product.name}' ürününden stokta sadece"
              f" {product.stock} adet var."
          ),
      )

  # 3. Toplam tutarı hesapla
  total_amount = 0
  for item in cart.items:
    total_amount += item.product.price * item.quantity

  # 4. Yeni Sipariş oluştur
  new_order = models.Order(
      user_id=current_user.id,
      total_amount=total_amount,
      shipping_address=order_data.shipping_address,
  )
  db.add(new_order)
  db.commit()
  db.refresh(new_order)

  # 5. Sepet kalemlerini sipariş kalemlerine dönüştür ve stoktan düş
  for item in cart.items:
    order_item = models.OrderItem(
        order_id=new_order.id,
        product_id=item.product_id,
        quantity=item.quantity,
        price=item.product.price,  # O anki fiyatı sabitle
    )
    db.add(order_item)

    # Stoktan düşme işlemi
    item.product.stock -= item.quantity

  # 6. Sepeti temizle
  db.query(models.CartItem).filter(models.CartItem.cart_id == cart.id).delete()
  db.commit()
  db.refresh(new_order)

  # 7. ARKA PLANDA E-POSTA GÖNDERİMİ
  background_tasks.add_task(
      send_order_email,
      to_email=current_user.email,
      order_id=new_order.id,
      total_amount=new_order.total_amount,
  )


  return new_order

@router.get("/", response_model=List[schemas.OrderResponse])
def get_user_orders(
    db: Session = Depends(database.get_db),
    current_user: models.User = Depends(auth_jwt.get_current_user),
):
  # Giriş yapan kullanıcının siparişlerini veritabanından çek
  orders = (
      db.query(models.Order)
      .filter(models.Order.user_id == current_user.id)
      .all()
  )
  return orders


# Giriş yapan kullanıcının sipariş geçmişi
@router.get("/my-orders", response_model=List[schemas.OrderResponse])
def get_my_orders(
    db: Session = Depends(database.get_db),
    current_user: models.User = Depends(auth_jwt.get_current_user),
):
  orders = (
      db.query(models.Order)
      .filter(models.Order.user_id == current_user.id)
      .all()
  )
  return orders

# Belirli bir siparişin detayını görüntüleme (Sadece siparişin sahibi veya admin görebilir)
@router.get("/{order_id}", response_model=schemas.OrderResponse)
def get_order_detail(
    order_id: int,
    db: Session = Depends(database.get_db),
    current_user: models.User = Depends(auth_jwt.get_current_user),
):
  order = db.query(models.Order).filter(models.Order.id == order_id).first()
  if not order:
    raise HTTPException(status_code=404, detail="Sipariş bulunamadı!")

  # Sipariş başkasına aitse ve kullanıcı admin değilse hata ver
  if order.user_id != current_user.id and not current_user.is_admin:
    raise HTTPException(
        status_code=403, detail="Bu siparişi görüntüleme yetkiniz yok!"
    )

  return order

@router.put("/{order_id}/status", response_model=schemas.OrderResponse)
def update_order_status(
    order_id: int,
    status_update: schemas.OrderStatusUpdate,
    db: Session = Depends(database.get_db),
    current_user: models.User = Depends(
        get_current_admin_user
    ),  # Sadece admin güncelleyebilir!
):
  order = db.query(models.Order).filter(models.Order.id == order_id).first()

  if not order:
    raise HTTPException(status_code=404, detail="Sipariş bulunamadı!")

  order.status = status_update.status
  db.commit()
  db.refresh(order)

  return order

# Müşterinin İade Talebi Oluşturması (Backend Entegrasyonu)
@router.put("/{order_id}/return", response_model=schemas.OrderResponse)
def request_order_return(
    order_id: int,
    status_update: schemas.OrderStatusUpdate,
    db: Session = Depends(database.get_db),
    current_user: models.User = Depends(auth_jwt.get_current_user),
):
    order = db.query(models.Order).filter(models.Order.id == order_id).first()
    if not order:
        raise HTTPException(status_code=404, detail="Sipariş bulunamadı!")

    if order.user_id != current_user.id and not current_user.is_admin:
        raise HTTPException(status_code=403, detail="Bu işlem için yetkiniz yok!")

    order.status = "iade_talebi"
    if status_update.tracking_number:
        order.tracking_number = status_update.tracking_number
    if status_update.shipping_company:
        order.shipping_company = status_update.shipping_company

    db.commit()
    db.refresh(order)
    return order