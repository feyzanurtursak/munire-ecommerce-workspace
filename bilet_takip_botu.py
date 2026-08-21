import time
import winsound
from playwright.sync_api import sync_playwright

# ==========================================
# AYARLAR (CONFIG)
# ==========================================
# Takip etmek istediğiniz etkinlik sayfasının URL'si:
EVENT_URL = "https://www.bubilet.com.tr/"  # Buraya etkinliğin tam linkini yapıştırın

# Kaç saniyede bir sayfanın kontrol edileceği (Çok hızlı yaparsanız IP engeli yiyebilirsiniz, 2-4 saniye idealdir)
CHECK_INTERVAL_SECONDS = 3

# ==========================================
# BİLET TAKİP BOTU
# ==========================================
def run_bot():
    print("🚀 Bubilet Bilet Takip & Otomatik Açılış Botu Başlatılıyor...")
    print(f"🔗 Hedef URL: {EVENT_URL}")
    print(f"⏱️ Kontrol Aralığı: {CHECK_INTERVAL_SECONDS} saniye\n")

    with sync_playwright() as p:
        # Tarayıcıyı görünür şekilde (headless=False) başlatıyoruz
        browser = p.chromium.launch(
            headless=False,
            args=["--start-maximized"]
        )
        context = browser.new_context(no_viewport=True)
        page = context.new_page()

        try:
            page.goto(EVENT_URL, timeout=60000)
        except Exception as e:
            print(f"⚠️ İlk yükleme hatası (Site yavaş veya çökmüş olabilir): {e}")

        check_count = 0
        ticket_found = False

        while not ticket_found:
            check_count += 1
            print(f"[{time.strftime('%H:%M:%S')}] #{check_count} Kontrol ediliyor...")

            try:
                # Sayfayı yenile
                page.reload(wait_until="domcontentloaded", timeout=15000)
                
                # Sitenin çökme durumunda (500/502/504) sayfa içeriğini kontrol et
                content = page.content().lower()
                if "502 bad gateway" in content or "504 gateway timeout" in content or "service unavailable" in content:
                    print("⚠️ Sunucu yanıt vermiyor (502/504), tekrar deneniyor...")
                    time.sleep(CHECK_INTERVAL_SECONDS)
                    continue

                # Bubilet bilet durum kontrolleri
                is_sold_out = page.locator("text='Tükendi'").is_visible() or page.locator("text='Biletler Tükendi'").is_visible()
                buy_button = page.locator("button:has-text('Bilet Al'), a:has-text('Bilet Al')").first

                # Eğer "Tükendi" yazmıyorsa veya "Bilet Al" / Kategori butonu görünürse
                if not is_sold_out and buy_button.is_visible():
                    print("\n🎉 BİLET BULUNDU / SATIŞ AÇILDI! 🎉")
                    ticket_found = True
                    
                    # Otomatik "Bilet Al" butonuna basma denemesi
                    try:
                        buy_button.click()
                        print("✅ 'Bilet Al' butonuna otomatik tıklandı!")
                    except Exception as err:
                        print(f"⚠️ Butona otomatik tıklanamadı, lütfen ekranda kendiniz tıklayın: {err}")

                    # Sesli Uyarı Ver (Windows Beep - Yüksek sesle 10 kez uyarı verir)
                    print("🔔 SESLİ UYARI VERİLİYOR! Ekran başına geçin!")
                    for _ in range(10):
                        winsound.Beep(1200, 400)  # 1200 Hz frekans, 400ms süre
                        time.sleep(0.1)

                    print("\n👉 Açılan ekranda kategorinizi seçip T.C. / Ödeme (3D Secure) adımlarını tamamlayın.")
                    print("📌 Tarayıcının kapanmaması için bot beklemede kalacak. Kapatmak için terminalde Ctrl+C yapabilirsiniz.")
                    
                    # İşlem bitene kadar tarayıcıyı açık tut
                    while True:
                        time.sleep(1)

            except Exception as e:
                print(f"⚠️ Geçici hata veya bağlantı kopması (yeniden deneniyor): {e}")
            
            time.sleep(CHECK_INTERVAL_SECONDS)

if __name__ == "__main__":
    run_bot()
