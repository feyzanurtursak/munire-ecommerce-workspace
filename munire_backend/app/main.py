import os
from fastapi import FastAPI, Request
from sqlalchemy import text
from . import models
from .database import engine, SessionLocal
from .routers import auth, cart, categories, order, products, reviews, wishlist, admin, coupons, profile, notification, payment
from fastapi.responses import JSONResponse
from .utils import logger
from fastapi.staticfiles import StaticFiles
from .auth_jwt import get_password_hash

app = FastAPI(title="Münire Hatun E-Ticaret API", version="1.0.0")

# Tabloları oluştur
models.Base.metadata.create_all(bind=engine)

# Var olan tablolara eksik sütunları otomatik ekleme (Migration)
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
        pass

if not os.path.exists("static"):
    os.makedirs("static")
if not os.path.exists("static/uploads"):
    os.makedirs("static/uploads")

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
app.include_router(payment.router)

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

        # 3. 80 Ürünlük Gerçek Katalog (Görsellerle Güncellendi)
        products_data = [
            # --- Doğal Taşlar (Kategori 1) ---
            {"name": "Akik ve ametist küpeler", "price": 400.00, "old_price": None, "stock": 25, "category_id": 1, "description": "Doğanın şifalı ikilisi akik ve ametist bir arada! Akik taşı koruyucu enerjisiyle negatifliği uzaklaştırırken, ametist zihni dinginleştirir.", "images": ["/static/uploads/image_1.1.jpeg", "/static/uploads/image_1.2.jpeg"]},
            {"name": "Eşbek kehribar kolye", "price": 1000.00, "old_price": None, "stock": 15, "category_id": 1, "description": "Milyonlarca yıllık şifa kaynağı kehribar, bağışıklık sistemini destekleyici ve ağrı hafifletici özellikleriyle bilinir.", "images": ["/static/uploads/image_2.1.jpeg"]},
            {"name": "10 mm küre kesim sitrin bileklik", "price": 700.00, "old_price": None, "stock": 20, "category_id": 1, "description": "Güneşin neşesini yansıtan sitrin, bolluk, bereket ve pozitif enerji taşıdır.", "images": ["/static/uploads/image_3.1.jpeg"]},
            {"name": "Damla kesim florit bileklik", "price": 1600.00, "old_price": None, "stock": 10, "category_id": 1, "description": "Zihinsel netlik arayanların taşı florit, karmaşık düşünceleri düzenler ve odaklanmayı artırır.", "images": ["/static/uploads/image_4.1.jpeg"]},
            {"name": "Ametist kolye", "price": 4000.00, "old_price": None, "stock": 8, "category_id": 1, "description": "Ruhsal koruma ve huzur taşı ametist, uyku kalitesini artırır ve stresi minimize eder.", "images": ["/static/uploads/image_5.1.jpeg"]},
            {"name": "İnci kolye", "price": 1000.00, "old_price": None, "stock": 30, "category_id": 1, "description": "Denizin saf zarafeti inci, feminen enerjiyi ve sadakati simgeler.", "images": ["/static/uploads/image_6.1.jpeg"]},
            {"name": "Zümrüt bileklik", "price": 1200.00, "old_price": None, "stock": 18, "category_id": 1, "description": "Kalp çakrasını uyaran zümrüt, koşulsuz sevgi ve sadakati artırır.", "images": ["/static/uploads/image_7.1.jpeg"]},
            {"name": "Kyanit bileklik", "price": 2000.00, "old_price": None, "stock": 12, "category_id": 1, "description": "Enerji temizliğine ihtiyaç duymayan kyanit, iletişim becerilerini geliştirir ve aurayı dengeler.", "images": ["/static/uploads/image_8.1.jpeg"]},
            {"name": "Yakut bileklik", "price": 2000.00, "old_price": None, "stock": 12, "category_id": 1, "description": "Tutku ve canlılığın sembolü yakut, yaşam enerjisini yükseltir.", "images": ["/static/uploads/image_9.1.jpeg"]},
            {"name": "Doğal taş çakra bileklik", "price": 800.00, "old_price": None, "stock": 25, "category_id": 1, "description": "7 farklı çakrayı temsil eden taşlar ile enerji merkezinizi dengeleyin.", "images": ["/static/uploads/image_10.1.jpeg"]},
            {"name": "Çilek kuvars bileklik", "price": 700.00, "old_price": None, "stock": 30, "category_id": 1, "description": "Neşe ve sevgi enerjisi yayan çilek kuvars, kalbinizdeki huzuru artırır.", "images": ["/static/uploads/image_11.1.jpeg"]},
            {"name": "Rodokrozit bileklik", "price": 1000.00, "old_price": None, "stock": 15, "category_id": 1, "description": "Duygusal şifanın taşı rodokrozit, öz sevgi ve öz değer bilincini artırır.", "images": ["/static/uploads/image_12.1.jpeg"]},
            {"name": "Arşuha bileklik", "price": 800.00, "old_price": None, "stock": 20, "category_id": 1, "description": "Mistik ve nadir bulunan arşuha taşı, kişisel koruma ve topraklandırma sağlar.", "images": ["/static/uploads/image_13.1.jpeg"]},
            {"name": "Mix kaplangözü bileklik", "price": 700.00, "old_price": None, "stock": 20, "category_id": 1, "description": "İrade ve cesaret taşı kaplangözü, korkuları yenmenize yardımcı olur.", "images": ["/static/uploads/image_14.1.jpeg"]},
            {"name": "Ruby zoisit bileklik", "price": 400.00, "old_price": None, "stock": 30, "category_id": 1, "description": "Yakutun tutkusu ve zoisitin yeşil huzuru bir arada.", "images": ["/static/uploads/image_15.1.jpeg", "/static/uploads/image_15.2.jpeg"]},
            {"name": "Firuze bileklik", "price": 700.00, "old_price": None, "stock": 20, "category_id": 1, "description": "Kadim şans taşı firuze, nazara karşı korur ve huzur verir.", "images": ["/static/uploads/image_16.1.jpeg", "/static/uploads/image_16.2.jpeg"]},
            {"name": "Pembe kuvars & yakut kolye", "price": 1000.00, "old_price": None, "stock": 15, "category_id": 1, "description": "Sevgi ve gücün muazzam dengesi. İlişkilerinde denge ve güç arayanlar için.", "images": ["/static/uploads/image_17.1.jpeg"]},
            {"name": "Jel amazonit kolye", "price": 1200.00, "old_price": None, "stock": 10, "category_id": 1, "description": "Stres giderici amazonit, duygusal dengeyi korur.", "images": ["/static/uploads/image_18.1.jpeg"]},
            {"name": "Malahit bileklik", "price": 800.00, "old_price": None, "stock": 20, "category_id": 1, "description": "Dönüşüm taşı malahit, değişimi kolaylaştırır.", "images": ["/static/uploads/image_19.1.jpeg"]},
            {"name": "Mercan & inci kolye", "price": 4000.00, "old_price": None, "stock": 5, "category_id": 1, "description": "Lüksün ve zarafetin en çarpıcı birleşimi.", "images": ["/static/uploads/image_20.1.jpeg"]},
            {"name": "Riyolit kolye", "price": 400.00, "old_price": None, "stock": 30, "category_id": 1, "description": "Doğal desenleriyle eşsiz bir parça.", "images": ["/static/uploads/image_21.1.jpeg"]},
            {"name": "Etiyopya opal kolye", "price": 3200.00, "old_price": None, "stock": 8, "category_id": 1, "description": "Işık oyunlarıyla büyüleyen opal, yaratıcılığı destekler.", "images": ["/static/uploads/image_22.1.jpeg", "/static/uploads/image_22.2.jpeg"]},
            {"name": "Zebercet bileklik", "price": 2000.00, "old_price": None, "stock": 12, "category_id": 1, "description": "Zeytin yeşili ışıltısıyla neşe veren peridot, toksinleri atmaya yardımcıdır.", "images": ["/static/uploads/image_23.1.jpeg"]},
            {"name": "Zümrüt bileklik", "price": 6000.00, "old_price": None, "stock": 5, "category_id": 1, "description": "Asalet ve zenginliğin zirvesi. Kalıcı ve değerli bir hediye.", "images": ["/static/uploads/image_24.1.jpeg"]},
            {"name": "Spinal kolye", "price": 3000.00, "old_price": None, "stock": 10, "category_id": 1, "description": "Dayanıklılık ve zarafetin simgesi. Minimalist ama güçlü bir tarz.", "images": ["/static/uploads/image_26.1.jpeg"]},
            {"name": "Ay taşı & sedef kolye", "price": 1200.00, "old_price": None, "stock": 15, "category_id": 1, "description": "Dişil enerjiyi destekleyen ay taşı, sezgileri güçlendirir.", "images": ["/static/uploads/image_27.1.jpeg"]},
            {"name": "Ural zümrüt bileklik", "price": 3600.00, "old_price": None, "stock": 8, "category_id": 1, "description": "Nadir bulunan Ural zümrütü. Seçkin ve eşsiz bir parça.", "images": ["/static/uploads/image_28.1.jpeg"]},
            {"name": "Obsidyen kolye", "price": 800.00, "old_price": None, "stock": 25, "category_id": 1, "description": "Güçlü topraklanma ve koruma taşı.", "images": ["/static/uploads/image_29.1.jpeg"]},
            {"name": "Florit kolye", "price": 1600.00, "old_price": None, "stock": 12, "category_id": 1, "description": "Odaklanmayı artıran gökkuşağı floriti.", "images": ["/static/uploads/image_31.1.jpeg"]},
            {"name": "Kehribar erkek bileklik", "price": 1200.00, "old_price": None, "stock": 15, "category_id": 1, "description": "Doğal şifayı maskülen bir tasarımda buluşturduk.", "images": ["/static/uploads/image_32.1.jpeg"]},
            {"name": "Kehribar bileklik", "price": 1200.00, "old_price": None, "stock": 25, "category_id": 1, "description": "Kadim kehribarın şifalı gücü.", "images": ["/static/uploads/image_33.1.jpeg"]},
            {"name": "Sitrin bileklik", "price": 400.00, "old_price": None, "stock": 35, "category_id": 1, "description": "Bereketin küçük ama etkili hali.", "images": ["/static/uploads/image_34.1.jpeg"]},
            {"name": "Aventurin bileklik", "price": 700.00, "old_price": None, "stock": 25, "category_id": 1, "description": "Fırsatları hayatına davet et! Şansına şans katmak isteyenler için.", "images": ["/static/uploads/image_35.1.jpeg", "/static/uploads/image_35.2.jpeg"]},
            {"name": "Mercan bileklik", "price": 4000.00, "old_price": None, "stock": 8, "category_id": 1, "description": "Kırmızı mercanın cesur ve koruyucu gücü.", "images": ["/static/uploads/image_36.1.jpeg"]},
            {"name": "Abalone sedef kolye", "price": 1200.00, "old_price": None, "stock": 15, "category_id": 1, "description": "Okyanusun ışıltısı boynunda.", "images": ["/static/uploads/image_37.1.jpeg"]},
            {"name": "Zümrüt & spinal kolye", "price": 2500.00, "old_price": None, "stock": 10, "category_id": 1, "description": "Siyahın asaletini yeşilin canlılığıyla birleştirdik.", "images": ["/static/uploads/image_38.1.jpeg"]},
            {"name": "Kehribar kolye", "price": 1000.00, "old_price": None, "stock": 15, "category_id": 1, "description": "Geleneksel şifanın modern yansıması.", "images": []},
            {"name": "Yeşil turmalin bileklik", "price": 1200.00, "old_price": None, "stock": 12, "category_id": 1, "description": "Yaşam enerjisini tazeleyen doğal yeşil turmalin.", "images": []},

            # --- Aromaterapi (Kategori 2) ---
            {"name": "Aynısefa yağı 30 ml", "price": 290.00, "old_price": 300.00, "stock": 40, "category_id": 2, "description": "Doğal cilt onarıcı ve yatıştırıcı organik merhem.", "images": ["/static/uploads/image_39.1.jpeg"]},
            {"name": "Itır yağı 10 ml", "price": 458.33, "old_price": None, "stock": 30, "category_id": 2, "description": "Saf ıtır uçucu yağı, cildi dengelerken zihni sakinleştirir.", "images": ["/static/uploads/image_40.1.jpeg"]},
            {"name": "Hodan yağı 10 ml", "price": 328.33, "old_price": None, "stock": 20, "category_id": 2, "description": "Ciltteki yaşlanma belirtilerine karşı koruyucu doğal hodan yağı.", "images": ["/static/uploads/image_41.1.jpeg"]},
            {"name": "Fesleğen yağı 10 ml", "price": 348.33, "old_price": None, "stock": 20, "category_id": 2, "description": "Saf fesleğen yağı, zihni odaklamak ve ferahlamak için kullanılır.", "images": ["/static/uploads/image_42.1.jpeg"]},
            {"name": "Çay ağacı yağı 10 ml", "price": 338.33, "old_price": None, "stock": 50, "category_id": 2, "description": "Akne ve cilt kusurlarına karşı %100 doğal arındırıcı.", "images": ["/static/uploads/image_43.1.jpeg"]},
            {"name": "Kantaron yağı 100 ml", "price": 333.33, "old_price": None, "stock": 40, "category_id": 2, "description": "Geleneksel yara ve leke onarıcı sarı kantaron yağı.", "images": ["/static/uploads/image_44.1.jpeg"]},
            {"name": "Defne yaprağı yağı 10 ml", "price": 328.33, "old_price": None, "stock": 25, "category_id": 2, "description": "Saç köklerini güçlendiren saf defne yağı.", "images": ["/static/uploads/image_45.1.jpeg"]},
            {"name": "Keten tohumu yağı 250 ml", "price": 400.00, "old_price": None, "stock": 20, "category_id": 2, "description": "Omega-3 zengini soğuk sıkım doğal bakım yağı.", "images": ["/static/uploads/image_46.1.jpeg"]},
            {"name": "Lavanta hidrosolü 100 ml", "price": 200.00, "old_price": 225.00, "stock": 40, "category_id": 2, "description": "Saf lavanta suyu. Tonik olarak cildi sakinleştirir.", "images": ["/static/uploads/image_47.1.jpeg"]},
            {"name": "Itır hidrosolü 100 ml", "price": 250.00, "old_price": 280.00, "stock": 30, "category_id": 2, "description": "Doğal çiçek hidrosolü, cildi canlandırır.", "images": ["/static/uploads/image_48.1.jpeg"]},
            {"name": "Altınotu hidrosolü 100 ml", "price": 200.00, "old_price": 237.50, "stock": 25, "category_id": 2, "description": "Gençlik iksiri altınotu suyu.", "images": ["/static/uploads/image_49.1.jpeg"]},
            {"name": "Gül hidrosolü 100 ml", "price": 240.00, "old_price": None, "stock": 35, "category_id": 2, "description": "Saf Isparta gül suyu. Cildin pH dengesini sağlar.", "images": ["/static/uploads/image_50.1.jpeg"]},
            {"name": "Udi hindi yağı 100 ml", "price": 350.00, "old_price": None, "stock": 20, "category_id": 2, "description": "Geleneksel şifa kaynağı udi hindi yağı.", "images": ["/static/uploads/image_51.1.jpeg"]},
            {"name": "At kestanesi yağı 100 ml", "price": 300.00, "old_price": 393.33, "stock": 25, "category_id": 2, "description": "Bacak yorgunluğu ve ödem için rahatlatıcı masaj yağı.", "images": ["/static/uploads/image_52.1.jpeg"]},
            {"name": "Niaouli yağı 10 ml", "price": 300.00, "old_price": 323.33, "stock": 30, "category_id": 2, "description": "Hijyenik koruma sağlayan doğal antiseptik uçucu yağ.", "images": ["/static/uploads/image_53.1.jpeg"]},
            {"name": "Anason yağı 10 ml", "price": 300.00, "old_price": 333.33, "stock": 20, "category_id": 2, "description": "Huzur veren aromasıyla bilinen saf uçucu yağ.", "images": ["/static/uploads/image_54.1.jpeg"]},
            {"name": "Greyfurt kabuğu yağı 10 ml", "price": 300.00, "old_price": 378.33, "stock": 25, "category_id": 2, "description": "Canlandırıcı ve selülit görünümüne karşı etkili.", "images": ["/static/uploads/image_55.1.jpeg"]},
            {"name": "Biberiye yağı 10 ml", "price": 300.00, "old_price": 348.33, "stock": 30, "category_id": 2, "description": "Saç uzamasını destekleyen ve zihni açan doğal mucize.", "images": ["/static/uploads/image_56.1.jpeg"]},
            {"name": "Okaliptüs yağı 10 ml", "price": 300.00, "old_price": 318.33, "stock": 40, "category_id": 2, "description": "Nefes açıcı, ferahlatıcı saf uçucu yağ.", "images": ["/static/uploads/image_57.1.jpeg"]},
            {"name": "Limon kabuğu yağı 10 ml", "price": 300.00, "old_price": 328.33, "stock": 30, "category_id": 2, "description": "Temizlik ve ferahlık veren saf limon yağı.", "images": ["/static/uploads/image_58.1.jpeg"]},
            {"name": "Ardıç tohumu yağı 10 ml", "price": 300.00, "old_price": 338.33, "stock": 20, "category_id": 2, "description": "Detoks ve arınma sağlayan masaj yağı.", "images": ["/static/uploads/image_59.1.jpeg"]},
            {"name": "Nane yağı 10 ml", "price": 300.00, "old_price": 308.33, "stock": 50, "category_id": 2, "description": "Anında ferahlık ve baş ağrısı giderme etkisi.", "images": ["/static/uploads/image_60.1.jpeg"]},
            {"name": "Karanfil yağı 10 ml", "price": 300.00, "old_price": 338.33, "stock": 20, "category_id": 2, "description": "Yoğun kokulu, doğal ağız bakımı ve hijyen yardımcısı.", "images": ["/static/uploads/image_61.1.jpeg"]},
            {"name": "Rezene yağı 10 ml", "price": 300.00, "old_price": 323.33, "stock": 20, "category_id": 2, "description": "Sindirim sistemi ve rahatlama için bitkisel destek.", "images": ["/static/uploads/image_62.1.jpeg"]},
            {"name": "Lavanta yağı 10 ml", "price": 300.00, "old_price": 308.33, "stock": 60, "category_id": 2, "description": "Kaliteli uyku ve sakinlik sağlayan saf lavanta yağı.", "images": ["/static/uploads/image_63.1.jpeg"]},
            {"name": "Çam terebentin yağı 10 ml", "price": 250.00, "old_price": 288.33, "stock": 30, "category_id": 2, "description": "Hızlı uzayan gür saçlar için şampuan katkısı.", "images": ["/static/uploads/image_64.1.jpeg"]},
            {"name": "Akgünlük yağı 10 ml", "price": 300.00, "old_price": 368.33, "stock": 15, "category_id": 2, "description": "Yaşlanma karşıtı lüks bakım ve meditatif kullanım.", "images": ["/static/uploads/image_65.1.jpeg"]},
            {"name": "Portakal kabuğu yağı 10 ml", "price": 300.00, "old_price": 328.33, "stock": 35, "category_id": 2, "description": "Neşe veren, pozitif enerji yayan tatlı narenciye kokusu.", "images": ["/static/uploads/image_66.1.jpeg"]},

            # --- Doğal Ürünler (Kategori 3) ---
            {"name": "Çuha tohumu yağı 10 ml", "price": 300.00, "old_price": 338.33, "stock": 20, "category_id": 3, "description": "Hassas ciltleri dengeleyen ve besleyen doğal yağ.", "images": ["/static/uploads/image_67.1.jpeg"]},
            {"name": "Argan yağı 10 ml", "price": 300.00, "old_price": 338.33, "stock": 35, "category_id": 3, "description": "Sıvı altın; saçların ve cildin en büyük dostu.", "images": ["/static/uploads/image_68.1.jpeg"]},
            {"name": "Acı badem yağı 10 ml", "price": 250.00, "old_price": 288.33, "stock": 30, "category_id": 3, "description": "Kuru ciltler için yoğun nemlendirici ve yumuşatıcı.", "images": ["/static/uploads/image_69.1.jpeg"]},
            {"name": "Devedikeni tohumu yağı 100 ml", "price": 370.00, "old_price": None, "stock": 15, "category_id": 3, "description": "Güçlü antioksidan kaynağı sağlıklı yaşam takviyesi.", "images": ["/static/uploads/image_70.1.jpeg"]},
            {"name": "Aspir tohumu yağı 100 ml", "price": 291.67, "old_price": None, "stock": 20, "category_id": 3, "description": "Sağlıklı yağ asitleri içeren doğal besin takviyesi.", "images": ["/static/uploads/image_71.1.jpeg"]},
            {"name": "Susam yağı 100 ml", "price": 303.33, "old_price": None, "stock": 25, "category_id": 3, "description": "Cilt bakımında yumuşaklık ve besleyicilik sağlar.", "images": ["/static/uploads/image_72.1.jpeg"]},
            {"name": "Biberiye sirkesi 500 ml", "price": 400.00, "old_price": None, "stock": 20, "category_id": 3, "description": "Saç parlatan doğal durulama suyu ve tonik.", "images": ["/static/uploads/image_73.1.jpeg"]},
            {"name": "Havlıcan sirkesi 500 ml", "price": 583.33, "old_price": None, "stock": 10, "category_id": 3, "description": "Özel üretim, sağlıklı yaşamın fermente gücü.", "images": ["/static/uploads/image_74.1.jpeg"]},
            {"name": "Çam balı 850 gr", "price": 800.00, "old_price": None, "stock": 30, "category_id": 3, "description": "Muğla yöresinin saf ve katkısız çam balı.", "images": []},
            {"name": "Çiçek balı 850 gr", "price": 800.00, "old_price": None, "stock": 30, "category_id": 3, "description": "Yayla çiçeklerinin şifalı nektarı, %100 saf bal.", "images": []},
            {"name": "Bal sirkesi 500 ml", "price": 400.00, "old_price": None, "stock": 15, "category_id": 3, "description": "Doğal fermantasyon bal sirkesi.", "images": []},
            {"name": "Hindistan cevizi yağı 150 ml", "price": 350.00, "old_price": None, "stock": 40, "category_id": 3, "description": "Çok yönlü doğal bakım; soğuk sıkım Hindistan cevizi yağı.", "images": ["/static/uploads/image_78.1.jpeg"]},
            {"name": "Çörekotu yağı 250 ml", "price": 600.00, "old_price": None, "stock": 25, "category_id": 3, "description": "Bağışıklık dostu, soğuk sıkım saf çörekotu yağı.", "images": []},
            {"name": "Bergamot yağı 10 ml", "price": 350.00, "old_price": 438.33, "stock": 20, "category_id": 3, "description": "Ferahlatan narenciye özlü uçucu yağ.", "images": ["/static/uploads/image_80.1.jpeg"]},
        ]

        # Veritabanını güncel ürün ve görsellerle yenile
        db.query(models.ProductImage).delete()
        db.query(models.Product).delete()
        db.commit()

        for item in products_data:
            prod = models.Product(
                name=item["name"],
                description=item["description"],
                price=item["price"],
                old_price=item["old_price"],
                stock=item["stock"],
                category_id=item["category_id"],
            )
            db.add(prod)
            db.flush()

            if item.get("images"):
                for img_url in item["images"]:
                    img_obj = models.ProductImage(product_id=prod.id, image_url=img_url)
                    db.add(img_obj)

        db.commit()
        print("Tüm 80 Ürün ve Görselleri Başarıyla Veritabanına Yüklendi! 🌿")
    except Exception as e:
        print("Otomatik veri yükleme hatası:", e)
    finally:
        db.close()

seed_database()
