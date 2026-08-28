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
    category_id: Optional[int] = None
    images: List[ProductImageResponse] = []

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


# --- ADRES ŞEMALARI (BULUT VERİTABANI) ---
class AddressCreate(BaseModel):
    title: str = "Evim"
    full_name: str
    phone: str
    city: str
    district: str
    full_address: str
    is_default: Optional[bool] = False

class AddressResponse(BaseModel):
    id: int
    user_id: int
    title: str
    full_name: str
    phone: str
    city: str
    district: str
    full_address: str
    is_default: bool
    created_at: Optional[datetime] = None

    class Config:
        from_attributes = True


# --- MAĞAZA VE KARGO AYARLARI ---
class StoreSettingsResponse(BaseModel):
    shipping_fee: float = 49.90
    free_shipping_min_amount: float = 300.0

class StoreSettingsUpdate(BaseModel):
    shipping_fee: Optional[float] = None
    free_shipping_min_amount: Optional[float] = None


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
    status: str
    tracking_number: Optional[str] = None
    shipping_company: Optional[str] = None


# --- YORUM (REVIEW) ŞEMALARI ---
class ReviewCreate(BaseModel):
    rating: int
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
    discount_type: str = "percent"
    discount_value: float = 0.0
    discount_percent: Optional[int] = 0
    min_order_amount: Optional[float] = 0.0
    valid_until: Optional[datetime] = None
    is_global: Optional[bool] = True

class CouponResponse(BaseModel):
    id: int
    code: str
    discount_type: str = "percent"
    discount_value: float = 0.0
    discount_percent: int = 0
    min_order_amount: float = 0.0
    is_global: bool = True
    active: bool = True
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
    target_type: str = "all"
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
