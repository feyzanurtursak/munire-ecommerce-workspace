from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session
from ..database import get_db
from .. import models, schemas, database, auth_jwt
from ..auth_jwt import get_current_user

router = APIRouter(prefix="/cart", tags=["Cart (Sepet)"])

# Sepeti getir veya yoksa oluştur
@router.get("/", response_model=schemas.CartResponse)
def get_cart(current_user: models.User = Depends(get_current_user), db: Session = Depends(get_db)):
    cart = db.query(models.Cart).filter(models.Cart.user_id == current_user.id).first()
    if not cart:
        cart = models.Cart(user_id=current_user.id)
        db.add(cart)
        db.commit()
        db.refresh(cart)
    return cart

# Sepete ürün ekle
@router.post("/add", response_model=schemas.CartResponse)
def add_to_cart(item: schemas.CartItemCreate, current_user: models.User = Depends(get_current_user), db: Session = Depends(get_db)):
    # Ürün gerçekten var mı kontrol et
    product = db.query(models.Product).filter(models.Product.id == item.product_id).first()
    if not product:
        raise HTTPException(status_code=404, detail="Ürün bulunamadı!")

    # Kullanıcının sepetini bul (yoksa oluştur)
    cart = db.query(models.Cart).filter(models.Cart.user_id == current_user.id).first()
    if not cart:
        cart = models.Cart(user_id=current_user.id)
        db.add(cart)
        db.commit()
        db.refresh(cart)

    # Ürün daha önce sepette var mı kontrol et
    cart_item = db.query(models.CartItem).filter(
        models.CartItem.cart_id == cart.id,
        models.CartItem.product_id == item.product_id
    ).first()

    yeni_adet = item.quantity
    if cart_item:  # varsa mevcut + yeni
        yeni_adet = cart_item.quantity + item.quantity
    if product.stock < yeni_adet:
        raise HTTPException(status_code=400, detail="Yetersiz stok!")

    if cart_item:
        # Varsa miktarını artır
        cart_item.quantity += item.quantity
    else:
        # Yoksa yeni item ekle
        cart_item = models.CartItem(cart_id=cart.id, product_id=item.product_id, quantity=item.quantity)
        db.add(cart_item)

    db.commit()
    db.refresh(cart)
    return cart


# Sepetteki belirli bir ürünün miktarını güncelle
@router.put("/item/{item_id}", response_model=schemas.CartResponse)
def update_cart_item(
    item_id: int,
    item_update: schemas.CartItemUpdate,
    db: Session = Depends(database.get_db),
    current_user: models.User = Depends(auth_jwt.get_current_user),
):
  if item_update.quantity < 1:
    raise HTTPException(status_code=400, detail="Miktar en az 1 olmalıdır!")

  # Sepet kalemini bul ve kullanıcının sepetine ait mi kontrol et
  cart_item = (
      db.query(models.CartItem)
      .filter(models.CartItem.id == item_id)
      .first()
  )
  if not cart_item:
    raise HTTPException(
        status_code=404, detail="Sepette bu ürün bulunamadı!"
    )

  # Kalem kullanıcının kendi sepetinde mi?
  cart = db.query(models.Cart).filter(models.Cart.id == cart_item.cart_id).first()
  if cart.user_id != current_user.id:
    raise HTTPException(
        status_code=403, detail="Bu işlem için yetkiniz yok!"
    )

  # Stok kontrolü
  if cart_item.product.stock < item_update.quantity:
    raise HTTPException(
        status_code=400,
        detail=(
            f"Yetersiz stok! Bu üründen en fazla {cart_item.product.stock} adet"
            " alabilirsiniz."
        ),
    )

  cart_item.quantity = item_update.quantity
  db.commit()
  db.refresh(cart)
  return cart


# Sepetteki belirli bir ürünü tamamen sil
@router.delete("/item/{item_id}", status_code=status.HTTP_204_NO_CONTENT)
def remove_cart_item(
    item_id: int,
    db: Session = Depends(database.get_db),
    current_user: models.User = Depends(auth_jwt.get_current_user),
):
  cart_item = (
      db.query(models.CartItem)
      .filter(models.CartItem.id == item_id)
      .first()
  )
  if not cart_item:
    raise HTTPException(
        status_code=404, detail="Sepette bu ürün bulunamadı!"
    )

  cart = db.query(models.Cart).filter(models.Cart.id == cart_item.cart_id).first()
  if cart.user_id != current_user.id:
    raise HTTPException(
        status_code=403, detail="Bu işlem için yetkiniz yok!"
    )

  db.delete(cart_item)
  db.commit()
  return None