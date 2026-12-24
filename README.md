<p align="center">
  <img src=".github/images/kapak.png" alt="3 Sütun" width="100%">
</p>

<p align="center">
  <b>Bir yurt odası. Bir gece. Üç sütun.</b><br>
  Birinci şahıs, retro görünümlü, Türkçe bir psikolojik korku oyunu.
</p>

<p align="center">
  <a href="https://github.com/YerdemA/3-sutun/releases/latest/download/3-Sutun.zip"><b>⬇ OYUNU İNDİR (Windows, ücretsiz)</b></a>
</p>

---

## Oyun hakkında

Yüksektepe Erkek Öğrenci Yurdu'nda sıradan bir akşam. Oda arkadaşların konuşuyor, yarın sınav var, ışıklar birazdan sönecek.
Gece yarısı uyandığında ise yurt artık aynı yurt değil.

**3 Sütun**'da seni kovalayan bir canavar yok, bağırarak ekrana atlayan bir şey de yok.
Korku seslerden, ışıktan, boş koridorlardan ve birilerinin bıraktığı izlerden gelir.

- Tek kişilik, hikâye odaklı
- PS1 döneminden ilham alan düşük çözünürlüklü görüntü
- Türkçe altyazı ve seslendirme
- Can, silah ve savaş yok

| | |
| --- | --- |
| ![Yurt odası](.github/images/oda.png) | ![Koridor](.github/images/koridor.png) |
| ![Karanlık koridor](.github/images/koridor-karanlik.png) | ![Girişteki pano](.github/images/pano.png) |

## Nasıl oynanır?

1. [3-Sutun.zip](https://github.com/YerdemA/3-sutun/releases/latest/download/3-Sutun.zip) dosyasını indir.
2. Zip dosyasına sağ tıkla, **Tümünü ayıkla** de.
3. `3-Sutun.exe` dosyasını aç. Kurulum gerekmez.

> Windows ilk açılışta "Windows kişisel bilgisayarınızı korudu" diyebilir. Bunun nedeni oyunun ücretli bir dijital imzasının olmaması.
> Oyunu bu sayfadan indirdiysen **Ek bilgi**, ardından **Yine de çalıştır** ile açabilirsin.

Kulaklıkla ve karanlıkta oynamanı öneririm.

| Tuş | Ne yapar |
| --- | --- |
| `W` `A` `S` `D` | Yürü |
| Fare | Etrafa bak |
| `E` | Kullan |
| `TAB` | Cebine bak |
| `G` | Cebini boşalt |
| `ESC` | Durdur: kayıt, ayarlar, çıkış |

**Gereken:** 64 bit Windows 10 veya 11 ve DirectX 12 destekleyen bir ekran kartı.

## İçerik uyarısı

Oyun yas, yalnızlık, kaygı ve kayıp konularını işler. Karanlık ortamlar ve titreyen ışıklar içerir.
Hikâye, kişiler ve yerler tamamen kurgudur.

## Geliştirici notu

Merhaba, ben Yusuf Erdem. **3 Sütun benim ilk 3D oyun geliştirme deneyimim.**
Eksikleri olduğunu biliyorum, ama baştan sona oynanabilen bir oyun ortaya çıkarmak benim için çok öğreticiydi.
Kod, model ve seslerin yapımında yapay zeka araçlarından (Claude ve Codex) yararlandım.

Bir hata bulursan ya da fikrini söylemek istersen [buraya yazabilirsin](https://github.com/YerdemA/3-sutun/issues).

## Kaynak kodu açmak

Oyun [Godot 4.7](https://godotengine.org) ve GDScript ile yapıldı.

1. [Git LFS](https://git-lfs.com) kuruluyken repoyu klonla.
2. Klasörü Godot 4.7 ile aç ve `F5` tuşuna bas.

Testler: `godot --headless --path . -s addons/gut/gut_cmdln.gd -gdir=res://tests -gexit`

## Teşekkürler

[Godot Engine](https://godotengine.org), [Dialogue Manager](https://github.com/nathanhoad/godot_dialogue_manager) (Nathan Hoad),
[PSX gölgelendiricileri](https://github.com/MenacingMecha/godot-psx-style-demo) (MenacingMecha),
[GUT](https://github.com/bitwes/Gut) (Butch Wesley), [FreyaTTS](https://github.com/freyavoiceai/FreyaTTS) (Freya Voice)
ve [VoxCPM2](https://huggingface.co/openbmb/VoxCPM2) (OpenBMB). Lisansların tamamı [CREDITS.md](assets/CREDITS.md) dosyasında.
