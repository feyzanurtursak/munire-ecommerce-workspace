import os
import shutil
from fastapi import APIRouter, Depends, HTTPException, File, UploadFile
from sqlalchemy.orm import Session, joinedload
from typing import List
from ..database import get_db
from .. import models, schemas, database, auth_jwt
from typing import Optional
from ..auth_jwt import ( get_current_admin_user, )
from typing import Optional
from app.database import get_db
from datetime import datetime, timezone, timedelta
from pydantic import BaseModel


router = APIRouter(prefix="/products", tags=["Products & Categories"])
UPLOAD_DIR = "static/images"
os.makedirs(UPLOAD_DIR, exist_ok=True)

# --- KATEGORİ İŞLEMLERİ ---

@router.post("/categories", response_model=schemas.CategoryResponse)
def create_category(
    category: schemas.CategoryCreate,
    db: Session = Depends(database.get_db),
    current_user: models.User = Depends(
        get_current_admin_user
    ),  # BURASI DEĞİŞTİ
):
  existing_category = (
      db.query(models.Category)
      .filter(models.Category.name == category.name)
      .first()
  )
  if existing_category:
    raise HTTPException(
        status_code=400, detail="Bu kategori zaten mevcut!"
    )

  new_category = models.Category(name=category.name)
  db.add(new_category)
  db.commit()
  db.refresh(new_category)
  return new_category

@router.get("/categories", response_model=List[schemas.CategoryResponse])
def get_categories(db: Session = Depends(get_db)):
    return db.query(models.Category).all()

# --- ÜRÜN İŞLEMLERİ ---

@router.post("/", response_model=schemas.ProductResponse)
def create_product(
    product: schemas.ProductCreate,
    db: Session = Depends(database.get_db),
    current_user: models.User = Depends(
        get_current_admin_user
    ),  # BURASI DEĞİŞTİ
):
    # Kategori var mı diye kontrol edelim
    category = db.query(models.Category).filter(models.Category.id == product.category_id).first()
    if not category:
        raise HTTPException(status_code=404, detail="Kategori bulunamadı!")
    
    # ÖNCEDEN: models.Product(**product.dict()) kullanılıyordu. Bu, ProductCreate
    # şemasındaki 'desc' ve 'image_url' alanlarını olduğu gibi Product modeline
    # geçiriyordu ama Product modelinde bu isimlerle sütun yok ('description' var,
    # 'image_url' hiç yok) — bu yüzden her ürün ekleme denemesi
    # "'desc' is an invalid keyword argument for Product" hatasıyla çöküyordu.
    db_product = models.Product(
        name=product.name,
        description=product.desc,
        price=product.price,
        old_price=product.old_price,
        stock=product.stock,
        category_id=product.category_id,
    )
    db.add(db_product)
    db.commit()
    db.refresh(db_product)

    # image_url gönderildiyse ayrı bir ProductImage kaydı olarak ekliyoruz
    # (Product modelinde tekil bir image_url sütunu yok, görseller ProductImage
    # tablosunda tutuluyor).
    if product.image_url:
        new_image = models.ProductImage(product_id=db_product.id, image_url=product.image_url)
        db.add(new_image)
        db.commit()
        db.refresh(db_product)

    return db_product

from typing import Optional


@router.get("/", response_model=List[schemas.ProductResponse])
def get_products(
    category_id: Optional[int] = None,
    min_price: Optional[float] = None,
    max_price: Optional[float] = None,
    query: Optional[str] = None, # <-- Yeni ekledik
    sort_by: Optional[str] = None,
    skip: int = 0,
    limit: int = 100,
    db: Session = Depends(get_db),
):
    
    query_obj = db.query(models.Product).options(joinedload(models.Product.images)) # 'query' ismini çakışmaması için değiştirdim

    if category_id and category_id != 0:
        query_obj = query_obj.filter(models.Product.category_id == category_id)
    
    # Arama özelliği eklendi
    if query:
        query_obj = query_obj.filter(models.Product.name.ilike(f"%{query}%"))

    if min_price is not None:
        query_obj = query_obj.filter(models.Product.price >= min_price)

    if max_price is not None:
        query_obj = query_obj.filter(models.Product.price <= max_price)

    if sort_by == "price_asc":
        query_obj = query_obj.order_by(models.Product.price.asc())
    elif sort_by == "price_desc":
        query_obj = query_obj.order_by(models.Product.price.desc())
    elif sort_by == "name":
        query_obj = query_obj.order_by(models.Product.name.asc())

    # ÖNCEDEN BURASI query_obj'i YOK SAYIP TÜM ÜRÜNLERİ DÖNÜYORDU.
    # Artık gerçekten filtrelenmiş/sıralanmış query_obj kullanılıyor ve
    # skip/limit (sayfalama) de uygulanıyor.
    products = query_obj.offset(skip).limit(limit).all()
    return products


@router.get("/search", response_model=List[schemas.ProductResponse])
def search_products(
    query: str,
    db: Session = Depends(database.get_db),
):
  # Ürün adında (name) arama kelimesini içerenleri bul (ILIKE büyük/küçük harf duyarsız arama yapar)
  products = (
      db.query(models.Product)
      .filter(models.Product.name.ilike(f"%{query}%"))
      .all()
  )
  return products

@router.post("/{product_id}/upload-image", response_model=schemas.ProductResponse)
def upload_product_image(
    product_id: int,
    file: UploadFile = File(...),
    db: Session = Depends(database.get_db),
    current_user: models.User = Depends(
        auth_jwt.get_current_admin_user
    ),  # Sadece admin görsel yükleyebilir!
):
  # 1. Ürün var mı kontrol et
  product = db.query(models.Product).filter(models.Product.id == product_id).first()
  if not product:
    raise HTTPException(status_code=404, detail="Ürün bulunamadı!")

  # 2. Dosya adını güvenli hale getir ve kaydet
  file_path = os.path.join(UPLOAD_DIR, file.filename)
  with open(file_path, "wb") as buffer:
    shutil.copyfileobj(file.file, buffer)

  # 3. Görseli ProductImage tablosuna yeni bir kayıt olarak ekle.
  # ÖNCEDEN: product.image_url = f"/{file_path}" yapılıyordu ama Product
  # modelinde böyle bir sütun olmadığı için SQLAlchemy bunu sessizce yok
  # sayıyordu — görsel diske kaydediliyordu ama veritabanına hiç işlenmiyordu.
  new_image = models.ProductImage(product_id=product_id, image_url=f"/{file_path}")
  db.add(new_image)
  db.commit()
  db.refresh(product)

  return product


# Admin ürün fiyatını ve indirimli fiyatı günceller
@router.put("/{product_id}/price", response_model=schemas.ProductResponse)
def update_product_price(
    product_id: int,
    price_data: schemas.ProductPriceUpdate,
    db: Session = Depends(database.get_db),
    current_user: models.User = Depends(get_current_admin_user),
):
    product = db.query(models.Product).filter(models.Product.id == product_id).first()
    if not product:
        raise HTTPException(status_code=404, detail="Ürün bulunamadı!")

    if price_data.old_price is not None:
        product.old_price = price_data.old_price
    if price_data.price is not None:
        product.price = price_data.price

    db.commit()
    db.refresh(product)
    return product


# Admin ürün bilgilerini günceller (ad, açıklama, stok, kategori, fiyat)
@router.put("/{product_id}", response_model=schemas.ProductResponse)
def update_product(
    product_id: int,
    product_data: schemas.ProductUpdate,
    db: Session = Depends(database.get_db),
    current_user: models.User = Depends(get_current_admin_user),
):
    product = db.query(models.Product).filter(models.Product.id == product_id).first()
    if not product:
        raise HTTPException(status_code=404, detail="Ürün bulunamadı!")

    if product_data.name is not None:
        product.name = product_data.name
    if product_data.desc is not None:
        product.description = product_data.desc
    if product_data.price is not None:
        product.price = product_data.price
    if product_data.old_price is not None:
        product.old_price = product_data.old_price
    if product_data.stock is not None:
        product.stock = product_data.stock
    if product_data.category_id is not None:
        product.category_id = product_data.category_id
    if product_data.image_url:
        existing_img = db.query(models.ProductImage).filter(models.ProductImage.product_id == product.id).first()
        if existing_img:
            existing_img.image_url = product_data.image_url
        else:
            db.add(models.ProductImage(product_id=product.id, image_url=product_data.image_url))


    db.commit()
    db.refresh(product)
    return product


# Admin ürünü siler
@router.delete("/{product_id}")
def delete_product(
    product_id: int,
    db: Session = Depends(database.get_db),
    current_user: models.User = Depends(get_current_admin_user),
):
    product = db.query(models.Product).filter(models.Product.id == product_id).first()
    if not product:
        raise HTTPException(status_code=404, detail="Ürün bulunamadı!")
    db.delete(product)
    db.commit()
    return {"detail": f"'{product.name}' ürünü başarıyla silindi!"}

class FlashSaleSetPayload(BaseModel):
    product_id: int
    discounted_price: float
    duration_hours: int = 24  # Kaç saat geçerli olacağı


# 1. Canlı Günün Fırsatı Ürününü Getir
@router.get("/flash-sale/current")
def get_current_flash_sale(db: Session = Depends(database.get_db)):
    now = datetime.now(timezone.utc)
    product = (
        db.query(models.Product)
        .filter(
            models.Product.is_flash_sale == True,
            models.Product.flash_sale_end > now,
        )
        .first()
    )
    if not product:
        return None
    return {
        "id": product.id,
        "name": product.name,
        "description": product.description,
        "price": product.price,
        "old_price": product.old_price,
        "stock": product.stock,
        "images": [img.image_url for img in product.images],
        "flash_sale_end": product.flash_sale_end.isoformat() if product.flash_sale_end else None,
    }
# 2. Admin Günün Fırsatı Belirler / Günceller
@router.post("/flash-sale/set")
def set_flash_sale(
    payload: FlashSaleSetPayload,
    db: Session = Depends(database.get_db),
    current_user: models.User = Depends(get_current_admin_user),
):
    # Önceki tüm fırsatları sıfırla
    db.query(models.Product).filter(models.Product.is_flash_sale == True).update({"is_flash_sale": False})
    product = db.query(models.Product).filter(models.Product.id == payload.product_id).first()
    if not product:
        raise HTTPException(status_code=404, detail="Ürün bulunamadı!")
    if product.old_price is None or product.old_price == 0:
        product.old_price = product.price
    product.price = payload.discounted_price
    product.is_flash_sale = True
    product.flash_sale_end = datetime.now(timezone.utc) + timedelta(hours=payload.duration_hours)
    db.commit()
    db.refresh(product)
    return {"detail": f"'{product.name}' {payload.duration_hours} saatliğine Günün Fırsatı olarak ayarlandı! ⏳"}
# 3. Admin Fırsatı İptal Eder
@router.post("/flash-sale/cancel")
def cancel_flash_sale(
    db: Session = Depends(database.get_db),
    current_user: models.User = Depends(get_current_admin_user),
):
    db.query(models.Product).filter(models.Product.is_flash_sale == True).update({"is_flash_sale": False})
    db.commit()
    return {"detail": "Günün fırsatı sonlandırıldı."}



# ==========================================
# GÜNÜN FIRSATI (FLASH SALE) ENDPOINT'LERİ
# ==========================================
from datetime import datetime, timezone, timedelta
from pydantic import BaseModel

class FlashSaleSetPayload(BaseModel):
    product_id: int
    discounted_price: float
    duration_hours: int = 24
    title: Optional[str] = "GÜNÜN FIRSATI ⏳"  # Adminin girdiği özel başlık

@router.get("/flash-sale/current")
def get_current_flash_sale(db: Session = Depends(database.get_db)):
    now = datetime.now(timezone.utc)
    product = (
        db.query(models.Product)
        .filter(
            models.Product.is_flash_sale == True,
            models.Product.flash_sale_end > now,
        )
        .first()
    )
    if not product:
        return None
    return {
        "id": product.id,
        "name": product.name,
        "description": product.description,
        "price": product.price,
        "old_price": product.old_price,
        "stock": product.stock,
        "images": [img.image_url for img in product.images],
        "flash_sale_title": product.flash_sale_title or "GÜNÜN FIRSATI ⏳",
        "flash_sale_end": product.flash_sale_end.isoformat() if product.flash_sale_end else None,
    }

@router.post("/flash-sale/set")
def set_flash_sale(
    payload: FlashSaleSetPayload,
    db: Session = Depends(database.get_db),
    current_user: models.User = Depends(get_current_admin_user),
):
    db.query(models.Product).filter(models.Product.is_flash_sale == True).update({"is_flash_sale": False})

    product = db.query(models.Product).filter(models.Product.id == payload.product_id).first()
    if not product:
        raise HTTPException(status_code=404, detail="Ürün bulunamadı!")

    if product.old_price is None or product.old_price == 0:
        product.old_price = product.price

    product.price = payload.discounted_price
    product.is_flash_sale = True
    product.flash_sale_title = payload.title or "GÜNÜN FIRSATI ⏳"
    product.flash_sale_end = datetime.now(timezone.utc) + timedelta(hours=payload.duration_hours)

    db.commit()
    db.refresh(product)
    return {"detail": f"'{product.name}' ürünü '{product.flash_sale_title}' başlığıyla yayına alındı!"}


# 3. Admin Günün Fırsatını İptal Eder
@router.post("/flash-sale/cancel")
def cancel_flash_sale(
    db: Session = Depends(database.get_db),
    current_user: models.User = Depends(get_current_admin_user),
):
    db.query(models.Product).filter(models.Product.is_flash_sale == True).update({"is_flash_sale": False})
    db.commit()
    return {"detail": "Günün fırsatı sonlandırıldı."}
