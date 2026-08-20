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
    
    db_product = models.Product(**product.dict())
    db.add(db_product)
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
    
    query_obj = db.query(models.Product) # 'query' ismini çakışmaması için değiştirdim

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

    products = db.query(models.Product).options(joinedload(models.Product.images)).all() 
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

  # 3. Veritabanındaki ürünün image_url alanını güncelle
  product.image_url = f"/{file_path}"
  db.commit()
  db.refresh(product)

  return product