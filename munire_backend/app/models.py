from sqlalchemy import Boolean, Column, DateTime, Float, ForeignKey, Integer, String, Text
from sqlalchemy.orm import relationship
from sqlalchemy.sql import func
from .database import Base


# Yeni Kategori Modeli
class Category(Base):
  __tablename__ = "categories"

  id = Column(Integer, primary_key=True, index=True)
  name = Column(String, unique=True, index=True, nullable=False)

  products = relationship("Product", back_populates="category")


class Cart(Base):
  __tablename__ = "carts"

  id = Column(Integer, primary_key=True, index=True)
  user_id = Column(Integer, ForeignKey("users.id"), unique=True)

  user = relationship("User", back_populates="cart")
  items = relationship("CartItem", back_populates="cart", cascade="all, delete-orphan")


class CartItem(Base):
  __tablename__ = "cart_items"

  id = Column(Integer, primary_key=True, index=True)
  cart_id = Column(Integer, ForeignKey("carts.id"))
  product_id = Column(Integer, ForeignKey("products.id"))
  quantity = Column(Integer, default=1)

  cart = relationship("Cart", back_populates="items")
  product = relationship("Product")


# --- Sipariş Modelleri ---
class Order(Base):
  __tablename__ = "orders"

  id = Column(Integer, primary_key=True, index=True)
  user_id = Column(Integer, ForeignKey("users.id"), nullable=False)
  total_amount = Column(Float, nullable=False)
  status = Column(String, default="pending")
  shipping_address = Column(String, nullable=False)
  tracking_number = Column(String, nullable=True)
  shipping_company = Column(String, nullable=True)
  created_at = Column(DateTime(timezone=True), server_default=func.now())

  user = relationship("User", back_populates="orders")
  items = relationship("OrderItem", back_populates="order", cascade="all, delete-orphan")


class OrderItem(Base):
  __tablename__ = "order_items"

  id = Column(Integer, primary_key=True, index=True)
  order_id = Column(Integer, ForeignKey("orders.id"), nullable=False)
  product_id = Column(Integer, ForeignKey("products.id"), nullable=False)
  quantity = Column(Integer, nullable=False)
  price = Column(Float, nullable=False)

  order = relationship("Order", back_populates="items")
  product = relationship("Product")


class User(Base):
  __tablename__ = "users"

  id = Column(Integer, primary_key=True, index=True)
  email = Column(String, unique=True, index=True, nullable=False)
  hashed_password = Column(String, nullable=False)
  first_name = Column(String, nullable=True)
  last_name = Column(String, nullable=True)
  is_admin = Column(Boolean, default=False)
  reset_token = Column(String, nullable=True)
  reset_token_expire = Column(DateTime(timezone=True), nullable=True)

  reviews = relationship("Review", back_populates="user")
  orders = relationship("Order", back_populates="user")
  cart = relationship("Cart", back_populates="user", uselist=False)
  wishlist_items = relationship("Wishlist", back_populates="user")
  user_coupons = relationship("UserCoupon", back_populates="user")
  notifications = relationship("Notification", back_populates="user")
  addresses = relationship("UserAddress", back_populates="user", cascade="all, delete-orphan")


# --- VERİTABANI ADRES TABLOSU ---
class UserAddress(Base):
    __tablename__ = "user_addresses"

    id = Column(Integer, primary_key=True, index=True)
    user_id = Column(Integer, ForeignKey("users.id"), nullable=False)
    title = Column(String, default="Evim")
    full_name = Column(String, nullable=False)
    phone = Column(String, nullable=False)
    city = Column(String, nullable=False)
    district = Column(String, nullable=False)
    full_address = Column(Text, nullable=False)
    is_default = Column(Boolean, default=False)
    created_at = Column(DateTime(timezone=True), server_default=func.now())

    user = relationship("User", back_populates="addresses")


# --- MAĞAZA VE KARGO AYARLARI TABLOSU ---
class StoreSetting(Base):
    __tablename__ = "store_settings"

    key = Column(String, primary_key=True, index=True)
    value = Column(String, nullable=False)


class Review(Base):
  __tablename__ = "reviews"

  id = Column(Integer, primary_key=True, index=True)
  user_id = Column(Integer, ForeignKey("users.id"), nullable=False)
  product_id = Column(Integer, ForeignKey("products.id"), nullable=False)
  rating = Column(Integer, nullable=False)
  comment = Column(Text, nullable=True)

  user = relationship("User", back_populates="reviews")
  product = relationship("Product", back_populates="reviews")


class Wishlist(Base):
  __tablename__ = "wishlists"

  id = Column(Integer, primary_key=True, index=True)
  user_id = Column(Integer, ForeignKey("users.id"), nullable=False)
  product_id = Column(Integer, ForeignKey("products.id"), nullable=False)

  user = relationship("User", back_populates="wishlist_items")
  product = relationship("Product")


class Product(Base):
    __tablename__ = "products"

    id = Column(Integer, primary_key=True, index=True)
    name = Column(String, index=True, nullable=False)
    description = Column(Text, nullable=True)
    price = Column(Float, nullable=False)
    old_price = Column(Float, nullable=True)
    stock = Column(Integer, default=0)
    category_id = Column(Integer, ForeignKey("categories.id"))

    is_flash_sale = Column(Boolean, default=False)
    flash_sale_end = Column(DateTime(timezone=True), nullable=True)
    flash_sale_title = Column(String, default="GÜNÜN FIRSATI ⏳")

    category = relationship("Category", back_populates="products")
    images = relationship("ProductImage", back_populates="product", cascade="all, delete-orphan")
    reviews = relationship("Review", back_populates="product", cascade="all, delete-orphan")


class Coupon(Base):
    __tablename__ = "coupons"

    id = Column(Integer, primary_key=True, index=True)
    code = Column(String, unique=True, index=True, nullable=False)
    discount_type = Column(String, default="percent")
    discount_value = Column(Float, nullable=False, default=0.0)
    discount_percent = Column(Integer, default=0)
    min_order_amount = Column(Float, default=0.0)
    is_global = Column(Boolean, default=True)
    active = Column(Boolean, default=True)
    valid_until = Column(DateTime(timezone=True), nullable=True)

    user_coupons = relationship("UserCoupon", back_populates="coupon", cascade="all, delete-orphan")


class UserCoupon(Base):
    __tablename__ = "user_coupons"

    id = Column(Integer, primary_key=True, index=True)
    user_id = Column(Integer, ForeignKey("users.id"), nullable=False)
    coupon_id = Column(Integer, ForeignKey("coupons.id"), nullable=False)
    is_used = Column(Boolean, default=False)
    created_at = Column(DateTime(timezone=True), server_default=func.now())

    user = relationship("User", back_populates="user_coupons")
    coupon = relationship("Coupon", back_populates="user_coupons")


class ProductImage(Base):
    __tablename__ = "product_images"
    id = Column(Integer, primary_key=True, index=True)
    product_id = Column(Integer, ForeignKey("products.id"))
    image_url = Column(String, nullable=False)
    
    product = relationship("Product", back_populates="images")


class Notification(Base):
    __tablename__ = "notifications"

    id = Column(Integer, primary_key=True, index=True)
    user_id = Column(Integer, ForeignKey("users.id"), nullable=True)
    title = Column(String, nullable=False)
    message = Column(Text, nullable=False)
    type = Column(String, default="duyuru")
    is_read = Column(Boolean, default=False)
    created_at = Column(DateTime(timezone=True), server_default=func.now())

    user = relationship("User", back_populates="notifications")
