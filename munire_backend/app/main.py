from .database import SessionLocal
from .auth_jwt import get_password_hash

# Canlı veritabanı boşsa otomatik örnek ürünleri ve admini yükler
def seed_database():
    db = SessionLocal()
    try:
        # 1. Kategoriler
        if db.query(models.Category).count() == 0:
            c1 = models.Category(id=1, name="Doğal Taşlar")
            c2 = models.Category(id=2, name="Aromaterapi")
            c3 = models.Category(id=3, name="Doğal Ürünler")
            db.add_all([c1, c2, c3])
            db.commit()

        # 2. Admin Kullanıcı
        admin_user = db.query(models.User).filter(models.User.email == "admin@munire.com").first()
        if not admin_user:
            admin_user = models.User(
                first_name="Münire",
                last_name="Admin",
                email="admin@munire.com",
                hashed_password=get_password_hash("admin123"),
                is_admin=True
            )
            db.add(admin_user)
            db.commit()

        # 3. Örnek Ürünler
        if db.query(models.Product).count() == 0:
            p1 = models.Product(
                name="Ametist Taşı Kolye",
                description="Huzur ve pozitif enerji veren %100 doğal işlenmemiş Ametist kristali.",
                price=350.0,
                old_price=450.0,
                stock=15,
                category_id=1,
                is_flash_sale=True,
                flash_sale_title="GÜNÜN FIRSATI ⏳"
            )
            p2 = models.Product(
                name="Saf Lavanta Uçucu Yağı (10ml)",
                description="Isparta lavantalarından soğuk sıkım distilasyon ile üretilmiş saf uçucu yağ.",
                price=180.0,
                old_price=220.0,
                stock=25,
                category_id=2
            )
            p3 = models.Product(
                name="Doğal Gül Suyu (250ml)",
                description="Gül mayası içeren %100 saf ve katkısız Isparta gül suyu toniği.",
                price=140.0,
                old_price=175.0,
                stock=40,
                category_id=2
            )
            p4 = models.Product(
                name="Pembe Kuvars Masaj Taşı (Gua Sha)",
                description="Yüz kaslarını rahatlatan ve kan dolaşımını hızlandıran pembe kuvars Gua Sha.",
                price=260.0,
                old_price=320.0,
                stock=12,
                category_id=1
            )
            p5 = models.Product(
                name="Organik Adaçayı Demeti",
                description="Mekan enerjisini temizlemek için doğal tütsü adaçayı demeti.",
                price=95.0,
                old_price=120.0,
                stock=50,
                category_id=3
            )
            p6 = models.Product(
                name="Doğal Balmumu Mum",
                description="Kimyasal içermeyen, bal aromalı %100 saf petek balmumu mum.",
                price=120.0,
                old_price=150.0,
                stock=20,
                category_id=3
            )
            db.add_all([p1, p2, p3, p4, p5, p6])
            db.commit()
    except Exception as e:
        print("Otomatik veri yükleme:", e)
    finally:
        db.close()

seed_database()
