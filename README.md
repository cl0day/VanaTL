<p align="center">
  <img src="src/vana.png" width="72" alt="VanaTL İkonu" />
</p>

<h1 align="center">VanaTL</h1>

<p align="center">
  <strong>Windows Steam mağazasında USD fiyatların yanında anlık yaklaşık TL karşılığını görün.</strong><br />
  Cüzdanı, hesap ülkesini veya ödeme akışını değiştirmez — yalnızca mağaza fiyatlarını okumayı kolaylaştırır.
</p>

<p align="center">
  <img src="src/VanaTl-arayüz.png" width="560" alt="VanaTL Mağaza ve Masaüstü Görünümü" />
</p>

---

## Neler Sunar?
- **Mağazada TL Etiketleri:** Steam mağaza sayfalarındaki ABD doları (`USD`) fiyatlarının yanında güncel kur üzerinden yaklaşık Türk lirası (`TL`) karşılığını gösterir.
- **Otomatik Kur Güncelleme:** Kuru tek tıkla otomatik güncel tutar, güncel kur bilgisini ve kaynağını ekranda gösterir.
- **Sade ve Hızlı Arayüz:** Tek tuşla Steam'i başlatır ve mağaza bağlantısının durumunu anlık bildirir.
- **Dokunmadan Gösterir:** Hesap bölgesini, cüzdan bakiyesini veya satın alma/ödeme sistemini değiştirmez. *Valve ile resmi bir bağlantısı yoktur.*

## Kullanım
1. **Releases** sayfasından `VanaTL.exe` dosyasını indirip çalıştırın.
2. **Steam'i başlat** düğmesine basın.
3. **Mağazada TL etiketleri** ve **Kuru otomatik güncelle** seçeneklerini dilediğiniz gibi açıp kapatın.

> **Not:** Uygulama dijital olarak imzalı değildir; ilk çalıştırmada Windows SmartScreen veya antivirüs yazılımınız uyarı gösterebilir.

## Güvenlik ve Risk Uyarısı
Steam, arayüz entegrasyonu için `-cef-enable-debugging` parametresiyle başlatılır. Bu hata ayıklama bağlantısında kimlik doğrulaması bulunmadığından, Steam açık olduğu sürece bilgisayarınızdaki diğer yerel süreçler Steam arayüzü bağlamında kod çalıştırabilir.

Ayrıca Steam Abone Sözleşmesi, istemci arayüzüne üçüncü taraf yazılımlarla müdahaleyi kısıtlar. Uygulamayı kullanma sorumluluğu kullanıcıya aittir.

## Kaynaktan Derleme
Projeyi yerel ortamınızda derlemek için PowerShell üzerinden şu komutu çalıştırabilirsiniz:

```powershell
powershell -ExecutionPolicy Bypass -File build.ps1
