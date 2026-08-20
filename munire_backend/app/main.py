import os

from fastapi import FastAPI, Request
from . import models
from .database import engine
from .routers import products, auth, cart, order
from .routers import auth, cart, categories, order, products, reviews, wishlist, admin, coupons, profile
from fastapi.responses import JSONResponse
from .utils import logger
from fastapi.staticfiles import StaticFiles

app = FastAPI(title="Münire Hatun E-Ticaret API", version="1.0.0")

if not os.path.exists("static"):
    os.makedirs("static")

app.mount("/static", StaticFiles(directory="static"), name="static")

# Ürünler router'ını uygulamaya dahil ediyoruz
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
app.mount("/static", StaticFiles(directory="static"), name="static")

@app.get("/")
def read_root():
    return {"message": "Münire Hatun Backend API Çalışıyor ve Veritabanı Hazır!"}





# Beklenmeyen sunucu hatalarını global olarak yakala
@app.exception_handler(Exception)
async def global_exception_handler(request: Request, exc: Exception):
  logger.error(f"Beklenmeyen Hata: {exc}, Yol: {request.url}")
  return JSONResponse(
      status_code=500,
      content={
          "detail": (
              "Sunucu taraflı beklenmeyen bir hata oluştu. Lütfen daha sonra"
              " tekrar deneyin."
          )
      },
  )