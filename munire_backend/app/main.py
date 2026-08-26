import os
from fastapi import FastAPI, Request
from sqlalchemy import text
from . import models
from .database import engine
from .routers import auth, cart, categories, order, products, reviews, wishlist, admin, coupons, profile, notification 
from fastapi.responses import JSONResponse
from .utils import logger
from fastapi.staticfiles import StaticFiles

app = FastAPI(title="Münire Hatun E-Ticaret API", version="1.0.0")

# Tabloları oluştur
models.Base.metadata.create_all(bind=engine)

# Var olan SQLite tablolarına eksik sütunları otomatik ekleme (Migration)
migrations = [
    "ALTER TABLE coupons ADD COLUMN is_global BOOLEAN DEFAULT 1;",
    "ALTER TABLE coupons ADD COLUMN discount_type VARCHAR DEFAULT 'percent';",
    "ALTER TABLE coupons ADD COLUMN discount_value FLOAT DEFAULT 0.0;",
    "ALTER TABLE coupons ADD COLUMN min_order_amount FLOAT DEFAULT 0.0;",
    "ALTER TABLE coupons ADD COLUMN valid_until DATETIME;",
    "ALTER TABLE user_coupons ADD COLUMN is_used BOOLEAN DEFAULT 0;",
    "ALTER TABLE user_coupons ADD COLUMN created_at DATETIME;",
    "ALTER TABLE products ADD COLUMN is_flash_sale BOOLEAN DEFAULT 0;",
    "ALTER TABLE products ADD COLUMN flash_sale_end DATETIME;",
    "ALTER TABLE notifications ADD COLUMN type VARCHAR DEFAULT 'duyuru';",
    "ALTER TABLE notifications ADD COLUMN is_read BOOLEAN DEFAULT 0;",
    "ALTER TABLE notifications ADD COLUMN created_at DATETIME;",
    "ALTER TABLE products ADD COLUMN flash_sale_title VARCHAR DEFAULT 'GÜNÜN FIRSATI ⏳';",
]

for sql in migrations:
    try:
        with engine.connect() as conn:
            conn.execute(text(sql))
            conn.commit()
    except Exception:
        pass  # Sütun zaten varsa hata vermeden devam eder

if not os.path.exists("static"):
    os.makedirs("static")

app.mount("/static", StaticFiles(directory="static"), name="static")

# Routerlar
app.include_router(products.router)
app.include_router(auth.router)
app.include_router(cart.router)
app.include_router(order.router)
app.include_router(categories.router)
app.include_router(reviews.router)
app.include_router(wishlist.router)
app.include_router(admin.router)
app.include_router(coupons.router)
app.include_router(profile.router)
app.include_router(notification.router)

@app.get("/")
def read_root():
    return {"message": "Münire Hatun Backend API Çalışıyor ve Veritabanı Hazır! 🌿"}

@app.exception_handler(Exception)
async def global_exception_handler(request: Request, exc: Exception):
    logger.error(f"Beklenmeyen Hata: {exc}, Yol: {request.url}")
    return JSONResponse(
        status_code=500,
        content={"detail": "Sunucu taraflı beklenmeyen bir hata oluştu."},
    )
