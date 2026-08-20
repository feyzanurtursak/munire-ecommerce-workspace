from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker, declarative_base

# SQLite veritabanı dosyasının oluşturulacağı URL
SQLALCHEMY_DATABASE_URL = "sqlite:///./ecommerce.db"

# Engine, veritabanı ile iletişimi sağlar. 
# check_same_thread=False sadece SQLite için gereklidir.
engine = create_engine(
    SQLALCHEMY_DATABASE_URL, connect_args={"check_same_thread": False}
)

# Her işlemde kullanılacak veritabanı oturumu
SessionLocal = sessionmaker(autocommit=False, autoflush=False, bind=engine)

# Tablo modellerimizi türeteceğimiz temel sınıf
Base = declarative_base()

# Veritabanı oturumunu yönetmek için bağımlılık fonksiyonu
def get_db():
    db = SessionLocal()
    try:
        yield db
    finally:
        db.close()