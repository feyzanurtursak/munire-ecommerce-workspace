from sqlalchemy.orm import Session
from app.database import Base, SessionLocal, engine
from app import models

def seed_database():
    # Veritabanı tablolarının temizlenmesi ve yeniden oluşturulması
    models.Base.metadata.drop_all(bind=engine)
    models.Base.metadata.create_all(bind=engine)
    
    db = SessionLocal()

    # 1. Kategorileri Oluştur (ID otomatik atanacak)
    categories = [
        {"id": 1, "name": "Doğal Taşlar"},
        {"id": 2, "name": "Aromaterapi Ürünleri"},
        {"id": 3, "name": "Doğal Ürünler"},
    ]

    for cat_data in categories:
        category = models.Category(name=cat_data["name"])
        db.add(category)
    db.commit()

    # 2. Ürünleri Hazırla (manuel ID'ler kaldırıldı)
    products_data = [
        # --- Doğal Taşlar ---
        { "name": "Akik ve ametist küpeler", "price": 400.00, "old_price": None, "stock": 25, "category_id": 1, "description": "Doğanın şifalı ikilisi akik ve ametist bir arada! Akik taşı koruyucu enerjisiyle negatifliği uzaklaştırırken, ametist zihni dinginleştirir. Günlük stiline asil bir dokunuş katmak, odaklanmak ve stresten arınmak isteyenler için mükemmel bir seçim.", "images": ["/static/uploads/1.1.jpeg", "/static/uploads/1.2.jpeg"]},
        { "name": "Eşbek kehribar kolye", "price": 1000.00, "old_price": None, "stock": 15, "category_id": 1, "description": "Milyonlarca yıllık şifa kaynağı kehribar, özellikle bağışıklık sistemini destekleyici ve ağrı hafifletici özellikleriyle bilinir. Doğal şifayı boynunda taşımak isteyenler ve özellikle diş çıkarma dönemindeki bebeklerin aileleri için geleneksel bir tercihtir.", "images": ["/static/uploads/2.1.jpeg"]},
        {"name": "10 mm küre kesim sitrin bileklik", "price": 700.00, "old_price": None, "stock": 20, "category_id": 1, "description": "Güneşin neşesini yansıtan sitrin, bolluk, bereket ve pozitif enerji taşıdır. İş ve okul hayatında motivasyona ihtiyaç duyanlar, hayatına bereket çekmek isteyenler ve karamsarlıktan uzak durmak isteyenler için idealdir.", "images": ["/static/uploads/3.1.jpeg", "/static/uploads/3.2.jpeg"]},
        {"name": "Damla kesim florit bileklik", "price": 1600.00, "old_price": None, "stock": 10, "category_id": 1, "description": "Zihinsel netlik arayanların taşı florit, karmaşık düşünceleri düzenler ve odaklanmayı artırır. Yoğun sınav dönemindeki öğrenciler, yazılımcılar ve analitik düşünmesi gereken profesyoneller için vazgeçilmez bir yardımcıdır.", "images": ["/static/uploads/4.1.jpeg", "/static/uploads/4.2.jpeg"]},
        { "name": "Ametist kolye", "price": 4000.00, "old_price": None, "stock": 8, "category_id": 1, "description": "Ruhsal koruma ve huzur taşı ametist, uyku kalitesini artırır ve stresi minimize eder. İç huzur arayanlar, meditasyon yapanlar ve günün yorgunluğunu üzerinden atmak isteyenler için şık bir ruhsal arınma aracıdır.", "images": None},
        {"name": "İnci kolye", "price": 1000.00, "old_price": None, "stock": 30, "category_id": 1, "description": "Denizin saf zarafeti inci, feminen enerjiyi ve sadakati simgeler. Klasik ve zarif tarzı sevenler, özel günlerinde asaletini sergilemek isteyenler ve zarafete önem veren kadınlar için zamansız bir aksesuar.", "images": ["/static/uploads/6.1.jpeg", "/static/uploads/6.2.jpeg"]},
        {"name": "Zümrüt bileklik", "price": 1200.00, "old_price": None, "stock": 18, "category_id": 1, "description": "Kalp çakrasını uyaran zümrüt, koşulsuz sevgi ve sadakati artırır. İlişkilerinde uyum arayanlar, kalbini sevgiye açmak isteyenler ve yeşilin en değerli tonunu üzerinde taşımak isteyenler için büyüleyici bir parça.", "images": ["/static/uploads/7.1.jpeg", "/static/uploads/7.2.jpeg"]},
        { "name": "Kyanit bileklik", "price": 2000.00, "old_price": None, "stock": 12, "category_id": 1, "description": "Enerji temizliğine ihtiyaç duymayan kyanit, iletişim becerilerini geliştirir ve aurayı dengeler. Topluluk önünde konuşma yapanlar, kendini daha etkili ifade etmek isteyenler ve zihinsel denge arayanlar için güçlü bir rehberdir.", "images": ["/static/uploads/8.1.jpeg", "/static/uploads/8.2.jpeg"]},
        {"name": "Yakut bileklik", "price": 2000.00, "old_price": None, "stock": 12, "category_id": 1, "description": "Tutku ve canlılığın sembolü yakut, yaşam enerjisini yükseltir. Kendini bitkin hissedenler, cesaretini tazelemek isteyenler ve liderlik özelliklerini öne çıkarmak isteyenler için enerji dolu bir tercih.", "images": ["/static/uploads/9.1.jpeg", "/static/uploads/9.2.jpeg"]},
        {"name": "Doğal taş çakra bileklik", "price": 800.00, "old_price": None, "stock": 25, "category_id": 1, "description": "7 farklı çakrayı temsil eden taşlar ile enerji merkezinizi dengeleyin. Spiritüel yolculukta olanlar ve hayatında denge arayanlar için bir enerji haritasıdır.", "images": []},
        {"name": "Çilek kuvars bileklik", "price": 700.00, "old_price": None, "stock": 30, "category_id": 1, "description": "Neşe ve sevgi enerjisi yayan çilek kuvars, kalbinizdeki huzuru artırır. Pozitif bakış açısı kazanmak isteyenler için günlük neşe kaynağıdır.", "images": []},
        {"name": "Rodokrozit bileklik", "price": 1000.00, "old_price": None, "stock": 15, "category_id": 1, "description": "Duygusal şifanın taşı rodokrozit, öz sevgi ve öz değer bilincini artırır. Geçmişteki duygusal kırgınlıkları iyileştirmek isteyenler için şefkatli bir yardımcıdır.", "images": []},
        {"name": "Arşuha bileklik", "price": 800.00, "old_price": None, "stock": 20, "category_id": 1, "description": "Mistik ve nadir bulunan arşuha taşı, kişisel koruma ve topraklandırma sağlar. Farklı ve mistik aksesuarları sevenler için özgün bir tercih.", "images": []},
        {"name": "Mix kaplangözü bileklik", "price": 700.00, "old_price": None, "stock": 20, "category_id": 1, "description": "İrade ve cesaret taşı kaplangözü, korkuları yenmenize yardımcı olur. Hedef belirleyenler ve zorlu süreçlerden geçenler için mükemmel bir motivasyon aracıdır.", "images": []},
        {"name": "Ruby zoisit bileklik", "price": 400.00, "old_price": None, "stock": 30, "category_id": 1, "description": "Yakutun tutkusu ve zoisitin yeşil huzuru bir arada. Yaşama sevincini artırmak ve zihni tazelemek isteyenler için şifa dolu bir takıdır.", "images": []},
        {"name": "Firuze bileklik", "price": 700.00, "old_price": None, "stock": 20, "category_id": 1, "description": "Kadim şans taşı firuze, nazara karşı korur ve huzur verir. İyileştirici enerjisine inananlar ve ferah bir görünüm arayanlar için vazgeçilmezdir.", "images": []},
        {"name": "Pembe kuvars & yakut kolye", "price": 1000.00, "old_price": None, "stock": 15, "category_id": 1, "description": "Sevgi ve gücün muazzam dengesi. İlişkilerinde denge ve güç arayanlar için tasarlanmış şık bir kolye.", "images": []},
        {"name": "Jel amazonit kolye", "price": 1200.00, "old_price": None, "stock": 10, "category_id": 1, "description": "Stres giderici amazonit, duygusal dengeyi korur. Modern çağın stresinden uzaklaşmak isteyen herkes için huzur vericidir.", "images": []},
        {"name": "Malahit bileklik", "price": 800.00, "old_price": None, "stock": 20, "category_id": 1, "description": "Dönüşüm taşı malahit, değişimi kolaylaştırır. Yeni başlangıçlar yapanlar ve yenilenmek isteyenler için harikadır.", "images": []},
        {"name": "Mercan & inci kolye", "price": 4000.00, "old_price": None, "stock": 5, "category_id": 1, "description": "Lüksün ve zarafetin en çarpıcı birleşimi. Özel günlerin en dikkat çekici aksesuarı.", "images": []},
        {"name": "Riyolit kolye", "price": 400.00, "old_price": None, "stock": 30, "category_id": 1, "description": "Doğal desenleriyle eşsiz bir parça. Kendini özgün hissetmek isteyenler için doğanın bir parçası.", "images": []},
        {"name": "Etiyopya opal kolye", "price": 3200.00, "old_price": None, "stock": 8, "category_id": 1, "description": "Işık oyunlarıyla büyüleyen opal, yaratıcılığı destekler. Sanatçılar ve özgün tasarımları sevenler için başyapıttır.", "images": []},
        {"name": "Zebercet bileklik", "price": 2000.00, "old_price": None, "stock": 12, "category_id": 1, "description": "Zeytin yeşili ışıltısıyla neşe veren peridot, toksinleri atmaya yardımcıdır. Ruhsal yenilenme arayanlar için.", "images": []},
        {"name": "Zümrüt bileklik", "price": 6000.00, "old_price": None, "stock": 5, "category_id": 1, "description": "Asalet ve zenginliğin zirvesi. Kalıcı ve değerli bir hediye arayanlar için ömürlük bir parça.", "images": []},
        {"name": "Spinal kolye", "price": 3000.00, "old_price": None, "stock": 10, "category_id": 1, "description": "Dayanıklılık ve zarafetin simgesi. Minimalist ama güçlü bir tarz arayanlar için.", "images": []},
        {"name": "Ay taşı & sedef kolye", "price": 1200.00, "old_price": None, "stock": 15, "category_id": 1, "description": "Dişil enerjiyi destekleyen ay taşı, sezgileri güçlendirir. İç sesini dinlemek isteyenler için ideal.", "images": []},
        {"name": "Ural zümrüt bileklik", "price": 3600.00, "old_price": None, "stock": 8, "category_id": 1, "description": "Nadir bulunan Ural zümrütü. Seçkin ve eşsiz bir koleksiyon parçası arayanlar için.", "images": []},
        {"name": "Obsidyen kolye", "price": 800.00, "old_price": None, "stock": 25, "category_id": 1, "description": "Güçlü topraklanma ve koruma taşı. Negatif enerjilerden arınmak isteyenler için siyahın en güçlü hali.", "images": []},
        {"name": "Florit kolye", "price": 1600.00, "old_price": None, "stock": 12, "category_id": 1, "description": "Odaklanmayı artıran gökkuşağı floriti. Zihinsel yorgunluğu gidermek isteyenler için.", "images": []},
        {"name": "Kehribar erkek bileklik", "price": 1200.00, "old_price": None, "stock": 15, "category_id": 1, "description": "Doğal şifayı maskülen bir tasarımda buluşturduk. Sağlık ve tarzı bir arada seven erkekler için.", "images": []},
        {"name": "Kehribar bileklik", "price": 1200.00, "old_price": None, "stock": 25, "category_id": 1, "description": "Kadim kehribarın şifalı gücü. Bağışıklık dostu ve klasik şıklık arayanlar için.", "images": []},
        {"name": "Sitrin bileklik", "price": 400.00, "old_price": None, "stock": 35, "category_id": 1, "description": "Bereketin küçük ama etkili hali. Günlük enerjisini yüksek tutmak isteyenler için uygun fiyatlı motivasyon.", "images": []},
        {"name": "Aventurin bileklik", "price": 700.00, "old_price": None, "stock": 25, "category_id": 1, "description": "Fırsatları hayatına davet et! Şansına şans katmak isteyen herkes için doğal bir uğur taşı.", "images": []},
        {"name": "Mercan bileklik", "price": 4000.00, "old_price": None, "stock": 8, "category_id": 1, "description": "Kırmızı mercanın cesur ve koruyucu gücü. Güçlü ve dikkat çekici tarzı olanlar için.", "images": []},
        {"name": "Abalone sedef kolye", "price": 1200.00, "old_price": None, "stock": 15, "category_id": 1, "description": "Okyanusun ışıltısı boynunda. Denizi ve doğal güzelliği sevenler için mistik bir parça.", "images": []},
        {"name": "Zümrüt & spinal kolye", "price": 2500.00, "old_price": None, "stock": 10, "category_id": 1, "description": "Siyahın asaletini yeşilin canlılığıyla birleştirdik. Modern ve sofistike kombinlerin tamamlayıcısı.", "images": []},
        {"name": "Kehribar kolye", "price": 1000.00, "old_price": None, "stock": 15, "category_id": 1, "description": "Geleneksel şifanın modern yansıması. Her yaştan doğa dostu için ideal.", "images": []},
        {"name": "Yeşil turmalin bileklik", "price": 1200.00, "old_price": None, "stock": 12, "category_id": 1, "description": "Yaşam enerjisini tazeleyen doğal yeşil turmalin. Canlılık ve huzur arayanlar için.", "images": []},

        # --- Aromaterapi ---
        {"name": "Aynısefa yağı 30 ml", "price": 290.00, "old_price": 300.00, "stock": 40, "category_id": 2, "description": "Tamamen doğal yöntemlerle elde edilen bu yağ, cilt bariyerini onarır. Hassas ve tahriş olmuş ciltleri yatıştırmak isteyenler için organik bir merhemdir.", "images": []},
        { "name": "Itır yağı 10 ml", "price": 458.33, "old_price": None, "stock": 30, "category_id": 2, "description": "Saf ıtır uçucu yağı, cildi dengelerken zihni sakinleştirir. Aromaterapi meraklıları için huzur veren doğal bir esans.", "images": []},
        {"name": "Hodan yağı 10 ml", "price": 328.33, "old_price": None, "stock": 20, "category_id": 2, "description": "Ciltteki yaşlanma belirtilerine karşı koruyucu doğal hodan yağı. Cildini derinlemesine beslemek isteyenler için.", "images": []},
        {"name": "Fesleğen yağı 10 ml", "price": 348.33, "old_price": None, "stock": 20, "category_id": 2, "description": "Saf fesleğen yağı, zihni odaklamak ve ferahlamak için kullanılır. Ofis masasında konsantrasyon isteyenler için doğal bir güç.", "images": []},
        {"name": "Çay ağacı yağı 10 ml", "price": 338.33, "old_price": None, "stock": 50, "category_id": 2, "description": "Akne ve cilt kusurlarına karşı %100 doğal arındırıcı. Kusursuz bir cilt için günlük bakımın olmazsa olmazı.", "images": []},
        {"name": "Kantaron yağı 100 ml", "price": 333.33, "old_price": None, "stock": 40, "category_id": 2, "description": "Geleneksel yara ve leke onarıcı sarı kantaron yağı. Her evin ecza dolabında bulunması gereken doğal bir şifacı.", "images": []},
        {"name": "Defne yaprağı yağı 10 ml", "price": 328.33, "old_price": None, "stock": 25, "category_id": 2, "description": "Saç köklerini güçlendiren ve dökülmeye karşı direnç kazandıran saf defne yağı.", "images": []},
        {"name": "Keten tohumu yağı 250 ml", "price": 400.00, "old_price": None, "stock": 20, "category_id": 2, "description": "Omega-3 zengini soğuk sıkım yağ. Sağlıklı beslenme ve doğal saç bakımı için mükemmel bir kaynak.", "images": []},
        {"name": "Lavanta hidrosolü 100 ml", "price": 200.00, "old_price": 225.00, "stock": 40, "category_id": 2, "description": "Saf lavanta suyu. Tonik olarak cildi sakinleştirir ve gece uykusuna hazırlar. Doğal güzellik tutkunları için.", "images": []},
        {"name": "Itır hidrosolü 100 ml", "price": 250.00, "old_price": 280.00, "stock": 30, "category_id": 2, "description": "Doğal çiçek hidrosolü, cildi canlandırır ve mis gibi kokusuyla tazeler.", "images": []},
        {"name": "Altınotu hidrosolü 100 ml", "price": 200.00, "old_price": 237.50, "stock": 25, "category_id": 2, "description": "Gençlik iksiri altınotu suyu. Yaşlanma etkilerine karşı cildi korumak isteyenlere özel.", "images": []},
        {"name": "Gül hidrosolü 100 ml", "price": 240.00, "old_price": None, "stock": 35, "category_id": 2, "description": "Saf Isparta gül suyu. Cildin pH dengesini sağlar, gözenekleri sıkılaştırır.", "images": []},
        {"name": "Udi hindi yağı 100 ml", "price": 350.00, "old_price": None, "stock": 20, "category_id": 2, "description": "Geleneksel şifa kaynağı udi hindi, bağışıklığı ve solunumu desteklemek için kullanılır.", "images": []},
        {"name": "At kestanesi yağı 100 ml", "price": 300.00, "old_price": 393.33, "stock": 25, "category_id": 2, "description": "Bacak yorgunluğu ve ödem için mükemmel masaj yağı. Aktif yaşamı olanlar için rahatlatıcı.", "images": []},
        {"name": "Niaouli yağı 10 ml", "price": 300.00, "old_price": 323.33, "stock": 30, "category_id": 2, "description": "Hijyenik koruma sağlayan uçucu yağ. Doğal antiseptik arayanlar için.", "images": []},
        {"name": "Anason yağı 10 ml", "price": 300.00, "old_price": 333.33, "stock": 20, "category_id": 2, "description": "Huzur veren aromasıyla bilinen saf uçucu yağ. Meditatif bir ortam isteyenler için.", "images": []},
        {"name": "Greyfurt kabuğu yağı 10 ml", "price": 300.00, "old_price": 378.33, "stock": 25, "category_id": 2, "description": "Canlandırıcı ve selülit görünümüne karşı etkili. Enerjik kalmak isteyenler için.", "images": []},
        {"name": "Biberiye yağı 10 ml", "price": 300.00, "old_price": 348.33, "stock": 30, "category_id": 2, "description": "Saç uzamasını destekleyen ve zihni açan doğal mucize. Öğrenciler ve saçına bakanlar için.", "images": []},
        {"name": "Okaliptüs yağı 10 ml", "price": 300.00, "old_price": 318.33, "stock": 40, "category_id": 2, "description": "Nefes açıcı, ferahlatıcı uçucu yağ. Soğuk kış günlerinde evinde temiz hava isteyenler için.", "images": []},
        {"name": "Limon kabuğu yağı 10 ml", "price": 300.00, "old_price": 328.33, "stock": 30, "category_id": 2, "description": "Temizlik ve ferahlık veren saf limon yağı. Enerjisini yükseltmek isteyenlere özel.", "images": []},
        {"name": "Ardıç tohumu yağı 10 ml", "price": 300.00, "old_price": 338.33, "stock": 20, "category_id": 2, "description": "Detoks ve arınma sağlayan masaj yağı. Vücudunu arındırmak isteyenler için.", "images": []},
        {"name": "Nane yağı 10 ml", "price": 300.00, "old_price": 308.33, "stock": 50, "category_id": 2, "description": "Anında ferahlık ve baş ağrısı giderme. Odaklanma ve canlılık için vazgeçilmez.", "images": []},
        {"name": "Karanfil yağı 10 ml", "price": 300.00, "old_price": 338.33, "stock": 20, "category_id": 2, "description": "Yoğun kokulu, doğal ağız bakımı ve hijyen yardımcısı.", "images": []},
        {"name": "Rezene yağı 10 ml", "price": 300.00, "old_price": 323.33, "stock": 20, "category_id": 2, "description": "Sindirim sistemi ve rahatlama için bitkisel destek.", "images": []},
        {"name": "Lavanta yağı 10 ml", "price": 300.00, "old_price": 308.33, "stock": 60, "category_id": 2, "description": "Kaliteli uyku ve sakinlik. Herkesin evinde bulunması gereken rahatlatıcı saf yağ.", "images": []},
        {"name": "Çam terebentin yağı 10 ml", "price": 250.00, "old_price": 288.33, "stock": 30, "category_id": 2, "description": "Hızlı uzayan gür saçlar için şampuan katkısı. Saçlarına değer verenler için.", "images": []},
        {"name": "Akgünlük yağı 10 ml", "price": 300.00, "old_price": 368.33, "stock": 15, "category_id": 2, "description": "Yaşlanma karşıtı lüks bakım ve meditatif kullanım. Doğal güzelliğine yatırım yapanlar için.", "images": []},
        {"name": "Portakal kabuğu yağı 10 ml", "price": 300.00, "old_price": 328.33, "stock": 35, "category_id": 2, "description": "Neşe veren, pozitif enerji yayan tatlı narenciye kokusu. Mod yükseltici.", "images": []},

        # --- Doğal Ürünler ---
        {"name": "Çuha tohumu yağı 10 ml", "price": 300.00, "old_price": 338.33, "stock": 20, "category_id": 3, "description": "Hassas ciltleri dengeleyen ve besleyen doğal yağ. Cilt sağlığına önem verenler için.", "images": []},
        {"name": "Argan yağı 10 ml", "price": 300.00, "old_price": 338.33, "stock": 35, "category_id": 3, "description": "Sıvı altın; saçların ve cildin en büyük dostu. Parlaklık isteyenler için tek çözüm.", "images": []},
        {"name": "Acı badem yağı 10 ml", "price": 250.00, "old_price": 288.33, "stock": 30, "category_id": 3, "description": "Geleneksel cilt yumuşatıcı. Kuru ciltler için yoğun nemlendirici.", "images": []},
        {"name": "Devedikeni tohumu yağı 100 ml", "price": 370.00, "old_price": None, "stock": 15, "category_id": 3, "description": "Güçlü antioksidan kaynağı. Sağlıklı yaşam ve vücut direnci arayanlar için.", "images": []},
        {"name": "Aspir tohumu yağı 100 ml", "price": 291.67, "old_price": None, "stock": 20, "category_id": 3, "description": "Sağlıklı yağ asitleri içeren doğal besin takviyesi.", "images": []},
        {"name": "Susam yağı 100 ml", "price": 303.33, "old_price": None, "stock": 25, "category_id": 3, "description": "Cilt bakımında yumuşaklık ve besleyicilik sağlar. Doğal masaj yağı.", "images": []},
        {"name": "Biberiye sirkesi 500 ml", "price": 400.00, "old_price": None, "stock": 20, "category_id": 3, "description": "Saç parlatan doğal durulama suyu. Kimyasal istemeyen saç tutkunları için.", "images": []},
        {"name": "Havlıcan sirkesi 500 ml", "price": 583.33, "old_price": None, "stock": 10, "category_id": 3, "description": "Özel üretim, sağlıklı yaşamın fermente gücü. Mutfakların doğal şifası.", "images": []},
        {"name": "Çam balı 850 gr", "price": 800.00, "old_price": None, "stock": 30, "category_id": 3, "description": "Muğla yöresinin saf çam balı. Kahvaltıların doğal enerji kaynağı.", "images": []},
        {"name": "Çiçek balı 850 gr", "price": 800.00, "old_price": None, "stock": 30, "category_id": 3, "description": "Yayla çiçeklerinin şifalı nektarı. Saf, doğal ve katkısız gerçek bal.", "images": []},
        {"name": "Bal sirkesi 500 ml", "price": 400.00, "old_price": None, "stock": 15, "category_id": 3, "description": "Doğal fermantasyon bal sirkesi. Sindirim sisteminin doğal destekçisi.", "images": []},
        {"name": "Hindistan cevizi yağı 150 ml", "price": 350.00, "old_price": None, "stock": 40, "category_id": 3, "description": "Çok yönlü doğal bakım; saçtan mutfağa her alanda kullanılabilir.", "images": []},
        {"name": "Çörekotu yağı 250 ml", "price": 600.00, "old_price": None, "stock": 25, "category_id": 3, "description": "Bağışıklık dostu, soğuk sıkım çörekotu yağı. Sağlıklı yaşamın vazgeçilmezi.", "images": []},
        {"name": "Bergamot yağı 10 ml", "price": 350.00, "old_price": 438.33, "stock": 20, "category_id": 3, "description": "Ferahlatan, narenciye özlü uçucu yağ. Ortamdaki kötü kokuları siler, enerji verir.", "images": []},
    ]

    for item in products_data:
        db_product = models.Product(
            name=item["name"],
            description=item["description"],
            price=item["price"],
            old_price=item["old_price"],
            stock=item["stock"],
            category_id=item["category_id"],
        )
        db.add(db_product)
        db.flush()

        if "images" in item and item["images"]:
            for img_url in item["images"]:
                db_image = models.ProductImage(product_id=db_product.id, image_url=img_url)
                db.add(db_image)

    db.commit()
    db.close()
    print("Münire Hatun ürünleri başarıyla seed edildi! 🌿")

if __name__ == "__main__":
    seed_database()