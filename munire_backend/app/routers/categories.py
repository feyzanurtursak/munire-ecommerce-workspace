from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session
from typing import List
from .. import database, models, schemas, auth_jwt

router = APIRouter(prefix="/categories", tags=["Categories (Kategoriler)"])


@router.get("/", response_model=List[schemas.CategoryResponse])
def get_categories(db: Session = Depends(database.get_db)):
  categories = db.query(models.Category).all()
  return categories


@router.post("/", response_model=schemas.CategoryResponse)
def create_category(
    category: schemas.CategoryCreate,
    db: Session = Depends(database.get_db),
    current_user: models.User = Depends(auth_jwt.get_current_admin_user),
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