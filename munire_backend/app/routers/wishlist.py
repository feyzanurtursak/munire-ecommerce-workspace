from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session
from typing import List
from .. import database, models, schemas, auth_jwt

router = APIRouter(prefix="/wishlist", tags=["Wishlist (Favoriler)"])


# Kullanıcının favori ürünlerini listele
@router.get("/", response_model=List[schemas.WishlistResponse])
def get_wishlist(
    db: Session = Depends(database.get_db),
    current_user: models.User = Depends(auth_jwt.get_current_user),
):
  wishlist_items = (
      db.query(models.Wishlist)
      .filter(models.Wishlist.user_id == current_user.id)
      .all()
  )
  return wishlist_items


# Ürünü favorilere ekle
@router.post("/", response_model=schemas.WishlistResponse)
def add_to_wishlist(
    wishlist_data: schemas.WishlistCreate,
    db: Session = Depends(database.get_db),
    current_user: models.User = Depends(auth_jwt.get_current_user),
):
  # 1. Ürün var mı kontrol et
  product = (
      db.query(models.Product)
      .filter(models.Product.id == wishlist_data.product_id)
      .first()
  )
  if not product:
    raise HTTPException(status_code=404, detail="Ürün bulunamadı!")

  # 2. Bu ürün zaten favorilerde var mı?
  existing_item = (
      db.query(models.Wishlist)
      .filter(
          models.Wishlist.user_id == current_user.id,
          models.Wishlist.product_id == wishlist_data.product_id,
      )
      .first()
  )
  if existing_item:
    raise HTTPException(
        status_code=400, detail="Bu ürün zaten favorilerinizde ekli!"
    )

  # 3. Favorilere ekle
  new_wishlist_item = models.Wishlist(
      user_id=current_user.id, product_id=wishlist_data.product_id
  )
  db.add(new_wishlist_item)
  db.commit()
  db.refresh(new_wishlist_item)

  return new_wishlist_item


# Ürünü favorilerden kaldır
@router.delete("/{product_id}", status_code=status.HTTP_204_NO_CONTENT)
def remove_from_wishlist(
    product_id: int,
    db: Session = Depends(database.get_db),
    current_user: models.User = Depends(auth_jwt.get_current_user),
):
  wishlist_item = (
      db.query(models.Wishlist)
      .filter(
          models.Wishlist.user_id == current_user.id,
          models.Wishlist.product_id == product_id,
      )
      .first()
  )

  if not wishlist_item:
    raise HTTPException(
        status_code=404, detail="Bu ürün favorilerinizde bulunamadı!"
    )

  db.delete(wishlist_item)
  db.commit()
  return None