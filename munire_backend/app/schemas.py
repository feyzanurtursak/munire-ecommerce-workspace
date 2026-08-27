from pydantic import BaseModel, EmailStr, field_validator
from typing import Optional, List
from datetime import datetime

# --- KATEGORİ ŞEMALARI ---
class CategoryBase(BaseModel):
    name: str
    desc: Optional[str] = None

class CategoryCreate(CategoryBase):
    pass

class CategoryResponse(CategoryBase):
    id: int

    class Config:
        from_attributes = True


# --- ÜRÜN ŞEMALARI ---
class ProductCreate(BaseModel):
    name: str
    desc: str
    price: float
    old_price: Optional[float] = None
    stock: int
    category_id: int
    image_url: Optional[str] = None

class ProductImageResponse(BaseModel):
    image_url: str
    class Config:
        from_attributes = True

class ProductResponse(BaseModel):
    id: int
    name: str
    description: Optional[str] = None
    price: float
    old_price: Optional[float] = None
    stock: int
    images: List[ProductImageResponse] = [] # Artık liste dönüyoruz

    class Config:
        from_attributes = True


# --- KULLANICI / AUTH & PROFİL ŞEMALARI ---
class UserCreate(BaseModel):
    email: EmailStr
    password: str
    password_confirm: str
    first_name: str
    last_name: str

    @field_validator('password_confirm')
    @classmethod
    def passwords_match(cls, v: str, info) -> str:
        values = info.data
        if 'password' in values and v != values['password']:
            raise ValueError('Şifreler eşleşmiyor!')
        return v

class UserLogin(BaseModel):
    email: EmailStr
    password: str

class UserResponse(BaseModel):
    id: int
    email: str
    first_name: str
    last_name: str
    is_admin: bool = False

    class Config:
        from_attributes = True

class UserUpdate(BaseModel):
    first_name: Optional[str] = None
    last_name: Optional[str] = None
    email: Optional[EmailStr] = None

class PasswordChange(BaseModel):
    old_password: str
    new_password: str


# --- SEPET ŞEMALARI ---
class CartItemCreate(BaseModel):
    product_id: int
    quantity: int = 1

class CartItemUpdate(BaseModel):
    quantity: int

class CartItemResponse(BaseModel):
    id: int
    product_id: int
    quantity: int
    product: ProductResponse

    class Config:
        from_attributes = True

class CartResponse(BaseModel):
    id: int
    items: List[CartItemResponse] = []

    class Config:
        from_attributes = True


# --- SİPARİŞ (ORDER) ŞEMALARI ---
class OrderItemResponse(BaseModel):
    id: int
    product_id: int
    quantity: int
    price: float
    # Ürünün o anki adını/görselini de dönüyoruz ki Flutter tarafında
    # "Siparişlerim" ekranında ekstra bir istek atmadan gösterebilelim.
    product: Optional[ProductResponse] = None

    class Config:
        from_attributes = True

class OrderCreate(BaseModel):
    shipping_address: str
    coupon_code: Optional[str] = None

class OrderResponse(BaseModel):
    id: int
    user_id: int
    total_amount: float
    status: str
    shipping_address: str
    tracking_number: Optional[str] = None
    shipping_company: Optional[str] = None
    created_at: Optional[datetime] = None
    user: Optional[UserResponse] = None
    items: List[OrderItemResponse] = []

    class Config:
        from_attributes = True

class OrderStatusUpdate(BaseModel):
    status: str  # Beklemede, Hazırlanıyor, Kargoda, Teslim Edildi vb.
    tracking_number: Optional[str] = None
    shipping_company: Optional[str] = None


# --- YORUM (REVIEW) ŞEMALARI ---
class ReviewCreate(BaseModel):
    rating: int  # 1-5 arası
    comment: Optional[str] = None

class ReviewResponse(BaseModel):
    id: int
    user_id: int
    product_id: int
    rating: int
    comment: Optional[str] = None

    class Config:
        from_attributes = True


# --- FAVORİ (WISHLIST) ŞEMALARI ---
class WishlistCreate(BaseModel):
    product_id: int

class WishlistResponse(BaseModel):
    id: int
    user_id: int
    product_id: int
    product: ProductResponse

    class Config:
        from_attributes = True


# --- KUPON ŞEMALARI ---
class CouponCreate(BaseModel):
    code: str
    discount_percent: int
    valid_until: Optional[datetime] = None

class CouponResponse(BaseModel):
    id: int
    code: str
    discount_percent: int
    active: bool
    valid_until: Optional[datetime] = None

    class Config:
        from_attributes = True

class CouponApply(BaseModel):
    code: str

class ProductPriceUpdate(BaseModel):
    price: Optional[float] = None
    old_price: Optional[float] = None


class ProductUpdate(BaseModel):
    name: Optional[str] = None
    desc: Optional[str] = None
    price: Optional[float] = None
    old_price: Optional[float] = None
    stock: Optional[int] = None
    category_id: Optional[int] = None
    image_url: Optional[str] = None



class NotificationCreate(BaseModel):
    title: str
    message: str
    target_type: str = "all"  # 'all', 'specific_users', 'no_orders', 'with_orders'
    user_ids: Optional[List[int]] = None

class NotificationResponse(BaseModel):
    id: int
    user_id: Optional[int] = None
    title: str
    message: str
    type: str
    is_read: bool
    created_at: Optional[datetime] = None

    class Config:
        from_attributes = True
