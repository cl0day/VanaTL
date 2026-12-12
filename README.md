# VanaTL

Windows Steam istemcisindeki mağazada USD fiyatlarının yanında yaklaşık TL karşılığını gösterir.
Cüzdanı, hesap ülkesini ve ödemeyi değiştirmez. Valve ile bağlantısı yoktur.

## Kullanım
1. Releases sayfasından `VanaTL.exe` dosyasını indirip çalıştırın.
2. **Steam'i başlat** düğmesine basın.

Uygulama imzalı değildir; Windows SmartScreen veya antivirüs uyarı verebilir.

## Güvenlik uyarısı
Steam `-cef-enable-debugging` ile açılır. Bu bağlantıda kimlik doğrulaması yoktur: Steam kapatılana kadar
bilgisayarınızdaki başka programlar da Steam arayüzünde kod çalıştırabilir.
Steam Abone Sözleşmesi arayüze üçüncü taraf yazılımla müdahaleyi kısıtlar; kullanım riski size aittir.

## Kaynaktan derleme
`powershell -ExecutionPolicy Bypass -File build.ps1`
