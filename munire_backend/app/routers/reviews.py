from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session
from typing import List
from .. import database, models, schemas, auth_jwt

router = APIRouter(prefix="/reviews", tags=["Reviews (Yorumlar)"])


# Belirli bir ürüne ait yorumları listele
@router.get("/product/{product_id}", response_model=List[schemas.ReviewResponse])
def get_product_reviews(product_id: int, db: Session = Depends(database.get_db)):
    reviews = (
        db.query(models.Review)
        .filter(models.Review.product_id == product_id)
        .all()
    )
    return reviews


# Kullanıcının bu ürünü satın alıp almadığını kontrol eden endpoint
@router.get("/product/{product_id}/can-review")
def can_user_review(
    product_id: int,
    db: Session = Depends(database.get_db),
    current_user: models.User = Depends(auth_jwt.get_current_user),
):
    # 1. Kullanıcı bu ürünü daha önce sipariş etmiş mi? (Tamamlanan siparişlerde)
    purchased = (
        db.query(models.OrderItem)
        .join(models.Order)
        .filter(
            models.Order.user_id == current_user.id,
            models.OrderItem.product_id == product_id,
            models.Order.status.in_(["completed", "delivered", "teslim edildi"]),
        )
        .first()
    )

    # 2. Kullanıcı bu ürüne daha önce yorum yapmış mı?
    already_reviewed = (
        db.query(models.Review)
        .filter(
            models.Review.user_id == current_user.id,
            models.Review.product_id == product_id,
        )
        .first()
    )

    return {
        "can_review": purchased is not None and already_reviewed is None,
        "has_purchased": purchased is not None,
        "already_reviewed": already_reviewed is not None,
    }


# Bir ürüne yorum yap (Sadece satın almış kullanıcılar)
@router.post("/product/{product_id}", response_model=schemas.ReviewResponse)
def create_review(
    product_id: int,
    review_data: schemas.ReviewCreate,
    db: Session = Depends(database.get_db),
    current_user: models.User = Depends(auth_jwt.get_current_user),
):
    # 1. Ürün var mı kontrol et
    product = (
        db.query(models.Product).filter(models.Product.id == product_id).first()
    )
    if not product:
        raise HTTPException(status_code=404, detail="Ürün bulunamadı!")

    # 2. Kullanıcı bu ürünü satın almış mı? (Tamamlanan siparişlerde)
    purchased = (
        db.query(models.OrderItem)
        .join(models.Order)
        .filter(
            models.Order.user_id == current_user.id,
            models.OrderItem.product_id == product_id,
            models.Order.status.in_(["completed", "delivered", "teslim edildi"]),
        )
        .first()
    )
    if not purchased:
        raise HTTPException(
            status_code=403,
            detail="Bu ürünü yalnızca satın alan müşteriler değerlendirebilir!",
        )

    # 3. Aynı kullanıcı aynı ürüne daha önce yorum yapmış mı?
    existing_review = (
        db.query(models.Review)
        .filter(
            models.Review.user_id == current_user.id,
            models.Review.product_id == product_id,
        )
        .first()
    )
    if existing_review:
        raise HTTPException(
            status_code=400,
            detail="Bu ürüne zaten bir değerlendirme yapmışsınız!",
        )

    # 4. Puan aralığı kontrolü (1-5 arası)
    if not (1 <= review_data.rating <= 5):
        raise HTTPException(
            status_code=400, detail="Puan 1 ile 5 arasında olmalıdır!"
        )

    # 5. Yeni yorum oluştur
    new_review = models.Review(
        user_id=current_user.id,
        product_id=product_id,
        rating=review_data.rating,
        comment=review_data.comment,
    )
    db.add(new_review)
    db.commit()
    db.refresh(new_review)

    return new_review