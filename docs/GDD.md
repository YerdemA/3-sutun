# 3 Sütun · Oyun Tasarım Belgesi

21 Ara 2026 · @Yusuf Erdem Aykaç · Sürüm 1.0

## Özet

3 Sütun, Türkiye’de bir KYK yurdunda geçen, en az 1 saatlik, birinci şahıs 3D psikolojik korku oyunudur. Yorgun bir öğrenci odasında uyuyakalır ve yurdun kötü duygularla beslenen “öteki katmanında” uyanır. Gerçeğe dönmek için stresini, yalnızlığını ve özlemini yenmesi gerekir; yendiği her duygu yurdun üç sütunundan birini yıkar.

| Başlık | Karar |
| --- | --- |
| Ad | 3 Sütun |
| Tür | Psikolojik korku, keşif + bulmaca, hikâye odaklı |
| Bakış | Birinci şahıs |
| Platform | PC (önce itch.io, ileride Steam) |
| Motor | Godot |
| Dil | Sadece Türkçe |
| Süre | En az 1 saat, olabildiğince uzun ve sürükleyici |
| Bütçe | Sıfır bütçe |
| Geliştirme | Claude Code ve Codex ajanları; 3D için Blender ve Sculta |

## Oyunun özü

Gerilim jump scare ile değil; müzik, ses, ışık ve ortamla, her an bir şey olacakmış hissiyle kurulur. Oyuncuya zarar veren hiçbir canlı yoktur, tehdit tamamen psikolojiktir.

**Tasarım ilkeleri**

- **Görünmeyen korku:** Varlıklar asla gösterilmez; yalnızca izleri, çizimleri ve başkalarının tepkileri görülür.
- **Keşifle anlamak:** Oyun doğrusal yönlendirmez. Oyuncu ne yapması gerektiğini ipuçlarından yavaş yavaş kendisi çözer.
- **Duygu = mekanik:** Her bölümün çözümü, o bölümün duygusunu yenmenin kendisidir. Stres bölümünde bırakmak, yalnızlık bölümünde bağ kurmak, özlem bölümünde vazgeçmeden kabullenmek.
- **Görünür ilerleme:** Yenilen her duygu yurt binasındaki üç sütundan birini yıkar.
- **İkinci oynayışı ödüllendirmek:** Girişe, ilk oynayışta fark edilmeyen ve sonda yerine oturan ipuçları ekilir.

## Hikâye

Yurt, içinde yaşayan öğrencilerin stresiyle, yalnızlığıyla ve özlemiyle beslenir; yükü ağır olanları kendi katmanına hapseder. Oyunun sırrı budur ve karakter onu, yıllar içinde bu yurtta kaybolan üç öğrencinin izlerini takip ederek öğrenir.

**Yapı**

1. **Giriş:** Akşamüstü yurda dönüş, odada uyuyakalma, gece 03:33’te tek başına uyanış.
2. **Bölüm 1 · Stres:** Bitmeyen sınav. Çözüm kalemi bırakmak.
3. **Bölüm 2 · Yalnızlık:** Kendisinden önce düşmüş Defne’yi bulmak.
4. **Bölüm 3 · Özlem:** Annesinin saç telini sonsuz koridordaki 4 numaralı yatağa bırakmak.
5. **Final:** Sabah odada uyanış; her şeyin gerçek olduğunun kanıtları.

**Kaybolan üç öğrenci**

Her biri bir duyguya yenilmiştir; izleri o duygunun bölümünde bulunur.

| Kayıp | Zaman | Yenildiği duygu | Oyundaki izi |
| --- | --- | --- | --- |
| 1 | 1998 | Özlem | Girişteki solmuş kayıp ilanı; odadaki boş 4 numaralı yatak onun; sonsuz koridorda bırakamadığı hatırasıyla kalıntıları |
| 2 | 2013 | Yalnızlık | Defne’nin bulduğu kural notları onun el yazısı; Defne’nin kapandığı oda onun eşyalarıyla dolu |
| 3 | 2025 (geçen sene) | Stres | Girişteki “geçen sene biri kaybolmuş” sohbeti; etüt salonunda bir sıranın altındaki, fotoğrafı silinmiş öğrenci kartı |

Kemik ve kalıntılar yalnızca ima edilir: kıyafetler, öğrenci kartları, yarım kalmış notlar ve mektuplar. Açık vahşet yoktur.

## Karakterler

**Ana karakter**

- Adı yoktur; gündelik bir isim oyunun büyüsünü bozar. Diyaloglarda arkadaşları “kanka”, annesi “oğlum” der.
- Bölümü, sınıfı ve yaşı önemli değildir; gerekirse ileride belirlenir.
- Düşünceleri iç sesle verilir. Yüksek sesle söylediği tek kelime, yoklamadaki “Buradayım.” cevabıdır. Defne’yle konuşmaz; atkıyı sarması cevabın kendisidir.
- Yıllar önce annesini kaybetmiştir ve onun saç telini cüzdanının şeffaf gözünde taşır.
- Taşıdığı üç yük: sınavlardan gelen stres, bir partnerin eksikliğinden gelen yalnızlık ve annesine duyduğu özlem.

**Defne**

- Karşıdaki Yüksektepe Kız Öğrenci Yurdu’nda kalır, memleketinden çok uzakta okur. Gerçek dünyada da vardır ama dönüş sonrası bu oyunda işlenmez.
- **Yükü görünmezliktir:** Oda arkadaşlarıyla bağ kuramamış, yemekhanede tek yer, eve telefonda hep “iyiyim” der.
- **Çocukluk travması:** Çocukken pazarda kaybolmuş, ailesi saatlerce fark etmemiştir. “Beni kimse aramaz” inancının kökü budur.
- Karakterle aynı gece düşmüştür ama öteki katmanda zaman farklı aktığı için içeride haftalardır vardır. Pes etmenin eşiğindedir ve bir sonraki kayıp olmak üzeredir.
- Halisünasyonlar görür: karanlık varlıklar, yüzü olmayan insanlar. Bunlar hiç var olmamıştır; oyuncu onları yalnızca Defne’nin çizimlerinden ve fısıltılarından bilir.
- Kırmızı atkısı babaannesinden kalmıştır. Yalnızlık soğuksa atkı sıcaklıktır.
- İsim notu: Mitolojide Daphne kaçmak için ağaca dönüşerek kaybolur; oyundaki Defne ise biri onu bulduğu için kurtulur. Oyunda açıkça söylenmez.

**Anne**

- Yüzü hiçbir zaman net görünmez: ışığa ters durur, kadraj dışında kalır ya da yalnızca silüettir.
- Öteki katmandaki anne, yurdun karakteri tuzağa çekmek için kullandığı bir yansımadır.

**Oda arkadaşları (2 kişi)**

- Girişte biri yatağında telefonla uğraşır, diğeri masada ders çalışır.
- Gerçekte hiçbir yere gitmemişlerdir. Finalde “Okuldan geldin, yattın, sabaha kadar uyudun” derler.

## Mekân

Oyun kurgusal Yüksektepe Erkek Öğrenci Yurdu’nda geçer. Mimari ve hissiyat Elazığ’daki gerçek bir KYK yurdundan alınır; adı, numaraları ve tanınabilir detayları değiştirilir. Bu hem anonimliği korur hem de izin sorununu ortadan kaldırır.

**Yurt binası**

- Giriş cephesine gömülü, tabanları yere basan üç kalın sütun vardır. Bunlar oyunun adı ve ilerleme göstergesidir.
- Bahçeye girişte mavi halının yanındaki küçük siyah cihaza parmak okutulur. Kayıp ilanı buradaki panodadır. Kart veya turnike yoktur.
- Bahçeye, aşağıda kasabanın göründüğü karlı bir yokuştan çıkılır.
- İki blok girişindeki cam kapılar yaklaşınca iki yana kayar, uzaklaşınca kapanır. Girişlerin bağlandığı koridor dış uçlara doğru kısa, diğer girişe doğru uzundur.
- Zemin 1. kattır. Bodrum ve 1–10. katlar merdivenle ve asansör panelinden erişilebilir. İki kanat birbirinin aynasıdır. Sol girişte soldaki merdiven bodrumdaki mescit ve lavabolara iner, sağdaki yukarı çıkar. Sağ girişte sağdaki merdiven çamaşırhaneye iner, soldaki yukarı çıkar.
- Her iki girişin karşısında yukarı çıkan merdivenin iç tarafında yangın merdiveni kapısı, ona dik duvarda asansörler vardır. Yan yana odalar birbirinin ayna görüntüsüdür.
- Dört kişilik oda. Bir duvar boyunca dört tek kişilik baza, karşılarında bölmeli çalışma masaları vardır. Girişte ahşap dolaplar, odanın sonunda pencere ve petek bulunur. Yataklar kapıdan pencereye doğru 1, 2, 3, 4 olarak numaralanır. Pencere kenarındaki 4 numaralı yatak yalnızca oyuncunun odasında yıllardır boştur. Diğer öğrenci odalarında dört yatağın da nevresimi vardır.
- Oda koridoru giriş holünün üst katındadır. Hole merdivenle veya asansörle bağlanır. Odaların çoğu kilitlidir, her bölümde yalnızca içinde bir şey olan birkaç kapı açılır. Kilitli kapılar zorlandıkça içeriden cevap gelir: bir vuruş, kendiliğinden inen bir kol, sönen bir ışık. Her kapı bir şey vaat etmez, ama boş da değildir.
- Normal merdiven ve yangın merdiveninde her ara sahanlıkta tek pencere bulunur. Soldaki cam sabittir, sağ kanat açılır. Pencerelerden dışarısı görünür.
- Bodrumun iki tarafı arasında geçiş yoktur. Solda yalnızca mescit, lavabolar ve depo, sağda yalnızca çamaşırhane ve personel odası bulunur. Kapılı çamaşırhanenin sol, sağ ve karşı duvarlarında her çamaşır makinesinin üstünde bir kurutma makinesi vardır.
- Ortak alanlar: koridorlar, etüt salonu, TV salonu, çamaşırhane, yemekhane, merdivenler, asansörler, bodrum.

**Öteki katmanın kuralları**

- Yurdun aynısıdır ama bozulmuştur: koridorlar fazla uzundur, kapılar yanlış yerlere açılır, eşyalar oyuncu bakmadığında yer değiştirir.
- Zaman dışarıdakinden farklı akar. Bir gece, içeride haftalara denk gelebilir.
- Mekânlar birbirine sızar: okulun sınav salonu, karşıdaki Yüksektepe Kız Öğrenci Yurdu’nun koridorları ve annenin evinin parçaları yurdun içinde belirir.
- Koridorlarda kimse yoktur, ama sesler vardır. Her katın kendi hatırası vardır, bir kapının ardından gelir ve o kapıya varınca bir daha dönmemek üzere kesilir.
- Bütün mekânlar tek bir dünyadır. Bir kapı başka bir yere açılıyorsa orası kapıdan görünür ve yürüyerek geçilir, ekran kararmaz. Yalnızca oyunun sonundaki ışık ekranı kaplar.
- Aynalar yansıtır. Bazıları orada olmayan karanlık birini gösterir. O yalnızca aynadadır ve hiçbir şey yapmaz. Sekiz ayrı şekli vardır ve üç türlü görünür: hemen arkada, sabit bir köşede ya da geçerken. Aynı şekil art arda gelmez. “Hiçbir varlık görünmez” kuralının iki istisnası aynalar ve sınavdaki gözetmenin bacaklarıdır.

**Fotoğraf referansı kuralları**

- Karede insan, yüz, isim levhası ya da oda numarası olmaz.
- Güvenlik noktaları, kameralar ve giriş sistemleri çekilmez.
- Fotoğraflar yalnızca referanstır; modeller sıfırdan yapılır.

## Giriş

Giriş yokuşun başından uykuya kadar kesintisiz akar. “Yeni Oyun”dan uykuya kadar her şey kendiliğinden oynar; oyuncu yalnızca fareyle etrafa bakar. Fare bırakılınca baş yavaşça yola döner. Kontrol, karakterin arkadaşlarına ulaşamadığı anda yeniden oyuncuya geçer.

1. **Yokuş, akşamüstü.** Karakter okuldan yorgun döner. 10-15 saniyelik karlı bir yokuş, aşağıda kasaba, çevrede yerleşke. Yanından geçen iki öğrenci: “Geçen sene biri kaybolmuş.” “Yurttan kaçmıştır.” (kayıp 3).
2. **Bahçe.** Panoda güneşten solmuş bir kayıp ilanı (kayıp 1). Karakter parmağını okutur. Bahçe ve hol öğrencilerle doludur: sigara içenler, vampir-köylü oynayanlar, top sektirenler. Bu canlılık uyanıştan sonraki boşluğu büyütür. Üç sütun görünür. Asansörle 2. kata çıkılır.
3. **Oda.** Bir arkadaş yatağında telefonla uğraşıyor, diğeri masada ders çalışıyor. Selamlaşırlar. 4 numaralı yatakta çıplak bir şilte var.
4. **Saç teli.** Karakter cüzdanını komodine bırakırken şeffaf gözünde annesinin saç teli kısa bir an görünür. Ayrı bir kese yoktur.
5. **Uyku.** Çalışma masasındaki dijital saat 19:47’yi gösterir. Karakter uzanır, göz kapakları birkaç kez kapanıp açılır, uykuya yenilir.
6. **Uyanış.** Saat 03:33, oda karanlık, karakter yalnız. İki arkadaşını da arar; ekranda adları (Bişare Çeto, Musti Kusti) ve oyundaki modellerinden çizilmiş resimleri görünür; ikisinde de “Aradığınız kişiye şu an ulaşılamıyor” anonsu çıkar.
7. **Kontrol oyuncuya geçer.** Karakter telefonunu ve komodindeki cüzdanını yanına alır; saç teli artık onunladır. Arkadaşlarının nerede olduğuna bakmak için kalktığında hiçbir şeyin uyumadan önceki gibi olmadığını fark eder.

**İkinci oynayış ipucu:** Uyanıştaki saat 03:33’te durmuştur, iki noktası yanıp sönmez. Arkadaşlar gerçekte hep odadaydı; yani geçiş anı uykuya dalıştır ve karakter zaten öteki katmanda uyanır.

## Bölümler arası geçiş

Karakterin odası bölümler arasındaki duraktır. Her bölümün sonunda açılan kapı bu odaya çıkar, sütunun yıkılışı buradaki pencereden görülür ve sonraki bölüm normal koridordan başlar. Oyuncu içeri girince kapı arkasından kapanır ve yıkılışı görene kadar açılmaz; pencereden gelen taş iniltisi yönü gösterir.

| An | Oda | Sonraki bölüme çağrı |
| --- | --- | --- |
| Uyanış | Saat 03:33’te durmuş; 4 numaralı yatağın çarşafları serili | Kapalı kapılar, akan takvim |
| Bölüm 1 sonu | Birinci sütun çöker; saatin iki noktası bir kez yanıp söner; 4 numaralı yastıkta bir baş izi | Merdiven boşluğundan gelen çamaşır makinesi sesi |
| Bölüm 2 sonu | İkinci sütun çöker; iki nokta bir kez daha yanar; 4 numaralı yatağın yorganı kenarından açılmış | Bir kapının altından sızan ekran ışığı ve bir mırıldanma |
| Bölüm 3 sonu | 4 numaralı yatak, oyuncu dokunana kadar koridorda belli aralıklarla geri gelir. Odaya dönülmez. Üçüncü sütun koridorun sonundaki camlı kapıdan görülür; kapıdan geçen karakter sabah yatağında uyanır | Saat yeniden işler |

4 numaralı yatağın adım adım hazırlanması, yurdun karakteri dördüncü kayıp yapmak istediğini yazı göstermeden anlatır.

## Bölüm 1 · Stres

Stres bölümü bitirilmesi imkânsız bir sınavla oyuncunun iradesini sınar. Tek çıkış, hiçbir soruya dokunmadan sürenin dolmasını sakince beklemektir.

**Akış**

1. **Bozulmuş yurt.** Oda neredeyse aynıdır ama 4 numaralı yatağın çarşafları serilmiştir. Koridor biraz fazla uzundur, bütün kapılar kapalıdır.
2. **Akan takvim.** Kat panosundaki sınav takvimi oyuncu her baktığında bir gün ilerler; telefondaki tarih sürekli atlar. İç ses: “Yarın sınav vardı... Bugün müydü?” Karakter sınav haftasının tamamını içeride kaçırdığını hisseder.
3. **Bulmacalar.** Masadaki ders notunda bir formül vardır ama n’nin yazdığı köşe yırtıktır, yanında daire içinde 306 yazar. 3. kattaki 306, kayıp 3’ün odasıdır: her yer aynı formülün denemeleriyle doludur, duvardaki uykusuz gece çentiklerinin sayısı n’dir. Formülün sonucu sınavın günüdür. 4. kattaki etüt salonunda sıralar her girişte yer değiştirir; doğru oturma düzeni sınav salonuna açılan kapıyı açar. Kat panosundaki takvimde doğru gün bulununca takvim bir an durur ve kapalı yol açılır.
4. **İz.** Etüt salonunda bir sıranın altında kayıp 3’ün, fotoğrafı silinmiş öğrenci kartı bulunur.
5. **Sınav salonu.** Okulun sınav salonu katmana sızar ve sınav döngüsü başlar. Kürsü boştur. Gözetmen sıraların arasında dolaşır: yerde insana ait olmayan ayak izleri belirir, adım sesi izlerin olduğu yerden gelir ve oyuncu onun içinden geçemez. Oyuncu kâğıda eğildiğinde yalnızca kıllı bacakları görünür, baş kalkınca kaybolur, her seferinde başka yerde durur.

**Sınav mekaniği**

- Kâğıtta 5 soru vardır: oyuncunun gerçekten çözebileceği basit örüntü ve matematik soruları (örnek: 2, 6, 12, 20, ?).
- Süre 1 dakikadır ve yalnızca duvardaki analog saatte görünür: uzakta ve hafif bulanık. Dijital sayaç yoktur.
- Çözülen her soru süreden 10 ile 20 saniye arası rastgele bir miktar keser. Kesinti sıçrama olarak değil, saatin daha hızlı tıklaması olarak hissedilir.
- **Yanlış umut:** İlk turda ilk doğru cevap görünür şekilde +10 saniye kazandırır. Sonraki turlarda tersi gizlice olur.
- Sorular giderek zorlaşır. Oyuncu “biraz daha hızlı olsam yetişirdim” der ve yetişememeyi kendi hatası sanır.
- **Kâğıt bozulur:** İlk tur tertemiz ve okunaklıdır. Sonraki her turda yazı silikleşir, mürekkep yayılır, kâğıt yırtılır; yedinci turda çözülecek soru kalmaz. Sınavı bitirmek hiçbir şekilde mümkün değildir.

**Döngü**

- Süre bitince salon kararır, zil çalar ve sınav baştan başlar. Sorular her turda değişir, ezberlenemez.
- Salon baştan loştur: iki lamba ölüdür, üçü kendi kendine sönüp yanar. Oyuncu kâğıda dokunmadan bekleyince arızalı lambalar da durulur.
- Her tur daha bunaltıcıdır: ışık azalır, takvim yaprakları daha hızlı dökülür, iç ses sertleşir.
- 3-4. turda patlama gelir: “Neden hep benim başıma geliyor?”

**Çözüm: irade**

1. Oyuncu hiçbir soruya dokunmadan 1 dakikanın dolmasını bekler. Etrafa bakmak serbesttir, kâğıda dokunmak yoktur. Doğru yolda olduğunu birkaç saniye sonra hisseder: saat susar, ışık geri gelir, diğer sıraların kâğıtları yere süzülür.
2. Süre dolunca gözetmenin anonsu gelir: “30 saniye ek süre verilmiştir.” Asıl sınav budur.
3. Oyuncu ek sürede de dokunmazsa iç ses gelir: “Bazı şeyler benim elimde değil.” Ek sürede tek bir soru bile çözerse döngü yeniden başlar.
4. **Birinci sütun yıkılır.** Salonun kapısı karakterin kendi odasına açılır; odanın penceresinden bakınca dışarıdaki sütunlardan biri çöker (bkz. Bölümler arası geçiş).

**Takılan oyuncu için ipuçları** (yalnızca gerçekten takılanlara)

- 4\. turdan sonra: Sıraya kazınmış bir yazı, “Bitirmeye çalışma.”
- 5\. turdan sonra: İç ses, “Belki de mesele çözmek değil.”
- 7\. turdan sonra: Ayak sesi yanında durur, kâğıt kendiliğinden yavaşça karakterin önünden kayar. Çeken kimse görünmez.

## Bölüm 2 · Yalnızlık

Yalnızlık bölümü, oyuncunun Defne’yi izlerinden bulup kurtardığı serbest bir keşif bölümüdür. Oyun doğrusal yönlendirmez; oyuncu ne yapması gerektiğini ipuçlarından kendisi anlar. Birinci ve üçüncü bölüm “bırakmak” üzerine kurulu olduğu için bu bölümün temposu bilerek yüksek tutulur.

**Yapı: kademeli açılan yurt**

- Bodrumdaki çamaşırhanenin arka kapısı normalde orada olmayan bir koridora açılır. Koridor Yüksektepe Kız Öğrenci Yurdu’nun tabelalarıyla doludur.
- Katlar ve kız yurduna bağlanan koridor oyuncu iz buldukça erişilebilir olur. Kapalı yol bir demir kapı ya da asansörde sönük bir düğmedir, hiçbir zaman bir mesaj değildir.
- Belirli bir sıra yoktur. Oyun bir sonraki adımı “kaç iz bulundu” ile açar, “hangi sırayla bulundu” ile değil. Toplam 15 iz vardır (5 atkı parçası, 6 defter sayfası, 4 duvar yazısı): başta 1-2. katlar, bahçe ve bodrum, sonra 6. kata kadar, en son bütün katlar açılır (eşikler `data/trace_config.tres` içinde); oda, 6 defter sayfasının hepsi bulununca belirir.
- Her katta Defne’yi anlatan bir an vardır: bahçede karlı bir bank, 4’te karanlıkta parlayan yazı, 5’te çalan telefon ve annesine “iyiyim” diyen Defne, 6’da buğulanan ayna, 7 ve 8’de hep başka kattan gelen adımlar.
- **Bahçedeki bank:** Giriş koridorunda küçük, çıplak ayak izleri belirir ve oyuncunun birkaç adım önünden karların içindeki banka gider. Geri dönen iz yoktur.
- **Yemekhane:** Sandalyeler masaların üstündedir, yalnız bir kişilik yer hazırdır ve çorba hâlâ sıcaktır. Defter sayfası alındıktan sonra, oyuncu bakmazken bütün salon kurulmuş olur.
- **Katlarda kalanlar:** Gece 2’den 10’a her katta, o katın sesinin geldiği kapının yanında ışık altında dokunulabilen tek bir eşya durur (radyo, çay, saz, terlik, top, okey masası, yatak, bavul, kuş tüyü). Dokununca ses verir ve karakter tek bir cümle düşünür. İtilen top, bakılmadığı bir anda yerine döner. Bunlar iz sayılmaz.
- Karakterle Defne arasında telefon görüşmesi yoktur. Defne ile ilk birebir temas bölümün sonunda, odada gerçekleşir.

**Üç tür iz** (bina geneline dağınık, her sırayla bulunabilir)

1. **Kırmızı atkının parçaları.** Çamaşır makinesinin kapağına sıkışmış uç (etiketinde “Defne”), kapı kollarına takılmış iplikler, merdiven korkuluğunda bir parça. Soluk ve karanlık ortamda kırmızı, oyuncunun gözünün kendiliğinden takıldığı tek renktir.
2. **Defne’nin not defterinin sayfaları.**
   - Gördüğü şeylerin çizimleri: uzun, karanlık figürler, yüzü olmayan insanlar.
   - Kayıp 2’nin notlarından kopyaladığı kurallar: “Aynaya uzun bakma”, “Anonsu takip etme”, “Yoklamada adın okununca cevap ver”, “Sütunları ancak kendi yükünü bırakınca yıkabilirsin.” Bildikleri yarım kalır.
   - Çocukluk anısı: pazarda kaybolan küçük bir kız çizimi, altında “Kimse aramadı.”
3. **Duvar yazıları ve çizimleri.** “Burası neresi?”, “12. gün”, “Biri bunu okuyorsa lütfen...”; el yazısı giderek bozulur. Gülen bir çöp kız çizimi her seferinde biraz daha silinir, en sonunda yalnızca kalem izi kalır.

**Fısıltılar ve halüsinasyonlar**

- Koridorlarda çok kısık sesle Defne duyulur: “Ne olur peşimi bırak”, “Gitti mi?”, “Kimse yok mu?”
- Oyuncu yalnızca Defne’nin tepkisini duyar, kaçtığı şeyi asla görmez. O şeyler hiç var olmamıştır.
- Fısıltılar Defne’ye yaklaştıkça çok hafif netleşir: fark edilmeyen bir yön göstergesi.
- Bir koridor kalabalık bir pazar sesiyle dolar; kimse yoktur ama ses vardır. Defne’nin fısıltısı: “Yine kimse aramayacak.”
- Ses tasarımı belirsizliği destekler: uzaktan gelen adım sesi gibi duyulan bir su borusu.

**Kuralların karşılığı**

Defterdeki her kuralın oyunda kısa bir anı vardır. Bunlar isteğe bağlıdır, iz sayısını ve alanların açılmasını etkilemez.

| Kural | An |
| --- | --- |
| “Aynaya uzun bakma” | Lavabo aynasında mekân görünür, karakter görünmez. Uzun bakılırsa yalnızca aynadaki ışıklar birer birer söner; göz çevrilince düzelir. Defne’nin görünmezliği oyuncuya yaşatılır. |
| “Anonsu takip etme” | Pazar koridorunda bir hoparlör tekrarlar: “Kayıp bir kız çocuğu bulunmuştur. Ailesinin danışmaya gelmesi rica olunur.” Ses hep bir sonraki dönemeçten gelir; takip eden oyuncu başladığı yere döner. |
| “Yoklamada adın okununca cevap ver” | Dört ad okunur, dördü de cızırtıdır. İlk üçünün ardından sessizlik olur (üç kayıp). Dördüncüde oyuncu etkileşimle cevap verir: “Buradayım.” Defne ilk kez korkmadan fısıldar: “Kim o?” Cevap verilmezse yoklama bir süre sonra tekrarlanır. |
| “Sütunları ancak kendi yükünü bırakınca yıkabilirsin” | Birinci sütunun neden çöktüğünü açıklar, üçüncü bölümün çözümünü hazırlar. |

**Son ipucu: oda nerede?**

6 defter sayfasının hepsi toplandığında defterin son sayfası tamamlanır: üzerinde numarası çizilmiş bir kapı. Atkının son iplikleri de oraya çıkar. Bu kapı, oyuncunun daha önce geçtiği bir koridorda belirir; oyuncu yeterince iz toplamadan orada değildi. Atkının beşinci ve son parçası bu kapının kolundadır. Alınınca atkı tamamlanır; oyuncunun kaçırdığı parça varsa o da burada birleşir, böylece kurtarma sahnesi her durumda oynanabilir.

**Kurtarma**

1. Oda kayıp 2’nin eşyalarıyla doludur; masadaki iki bardaktan biri hiç kullanılmamıştır. Defne köşede, neredeyse saydamdır; bir sonraki kayıp olmak üzeredir.
2. Karakter kırmızı atkıyı onun boynuna sarar ve Defne’nin rengi geri gelir.
3. Defne kalemle karakterin eline bir kalp çizer: “Beni gördüğün için.” Kalp, onu kurtarmanın ödülüdür.
4. Defne yalnızlığını yendiği için gülümser ve yavaşça kaybolur.
5. **İkinci sütun yıkılır.**

**Görsel ayrım:** Bölüm boyunca Defne’nin silinmesi gri ve renksizdir. Finaldeki kayboluş ise sıcak bir ışıkla olur ve atkının kırmızısı en son söner. Oyuncu Defne’nin öldüğünü değil, kurtulup çıktığını anlar.

## Bölüm 3 · Özlem

Özlem bölümü oyunun duygusal zirvesidir. Karakter annesinin silüetini sonu olmayan bir koridorda takip eder ve kurtuluşun tek yolu saç telini orada bırakmaktır.

**Akış**

1. **Annenin izleri.** Okul katmana sızar: Oyuncunun girdiği her salonda ve sınıfta annesinden izler vardır. Akıllı tahtalarda annesiyle bebeklik ve çocukluk anıları oynar. Anılar ev videosu estetiğindedir (titrek görüntü, cızırtı) ve motor içinde çekilmiş low-poly sahnelerdir; annenin yüzü hiç net görünmez. Mutfak sesi, çocukluk odasının halısı ve uzaktan bir mırıldanma yurdun koridorlarına karışır.
2. **Çağrı.** Oyuncunun keşfetmesi gereken bir mekânda annenin silüeti belirir ve onu bodrum katında buluşmaya çağırır: “Saçımı hâlâ taşıyor musun oğlum? Bodrumda bekliyorum.”
3. **Sonsuz koridor.** Bodrumda oyuncu sonu olmayan bir koridor bulur ve bundan habersiz ilerler.
   - İlerledikçe karanlık artar, çevredeki detaylar ve dekorlar azalır.
   - Yolun sonunda sürekli annenin silüeti görünür ama ona ulaşmak imkânsızdır.
   - Belli bir ilerlemeden sonra geri dönüş yoktur: arkadaki kapı sessizce kapanır ve oyuncu bunu ancak geri dönmeye çalışınca fark eder.
4. **Sır.** Koridorda kaybolan öğrencilerin izleri en yoğun hâlini alır: kıyafetler, kartlar, yarım kalmış mektuplar. Yıllar farklıdır, hikâye aynıdır: hepsi bir yükün içinde kalmıştır. Karakter yurdun kötü duygularla beslenip insanları hapsettiğini anlar. Koridorun derinlerinde kayıp 1’in kalıntıları vardır: elinde sımsıkı tuttuğu, bırakamadığı kendi hatırası. Bu, oyuncuya çözümü hiçbir yazı göstermeden fısıldar.
5. **4 numaralı yatak.** Koridorun en karanlık noktasında tek başına bir baza belirir; başlığında belirgin bir “4” vardır. Odadaki boş yatağın, yani kayıp 1’in yatağının aynısıdır.
6. **Çözüm.** Kurtuluşun tek yolu saç telini bu çıkmaz koridorda, 4 numaralı yatağa bırakmaktır. Karakter en eski kaybın yapamadığını yapar. Annenin silüeti ilk kez yaklaşılabilir olur ama dokunmadan söner; ışık geri gelir ve koridorun sonunda bir kapı belirir.
7. **Üçüncü sütun yıkılır.** Öteki katman çöker.

**Kesinleşen ayrıntılar**

- **Üç anı:** Akıllı tahtalarda sırayla oynar, annenin yüzü hiçbirinde seçilmez.
  - *Bebeklik:* Beşiğin içinden yukarı bakış. Anne ışığa ters eğilir, saçları kadraja dökülür. Mırıldandığı ninni, koridorlarda duyulan mırıldanmadır.
  - *Mutfak masası:* Çocuk ödevine eğilmiştir, annenin yalnızca elleri görünür. Kalemi yavaşça alır: “Bitmese de olur oğlum. Hadi, sofraya.” Bölüm 1’in çözümüyle yankılanır.
  - *Pencere önü:* Anne sırtı dönük saçını tarar, çocuk taraktaki teli alır: “Ne yapacaksın onu? Al bunu, sende kalsın.” Saç telinin nereden geldiği böylece öğrenilir.
- **Çağrının yeri:** Üçüncü anının oynadığı son sınıf. Tahta kararır, silüet önünde belirir. Gerçek anne teli vermiştir; yansıma onu geri ister.
- **Koridorun girişi:** Bodrumda, çamaşırhanenin karşı kanadındaki deponun kapısı.
- **Kayıp 1’in hatırası:** Bir fotoğraf. Yüz, yıllarca parmakların altında kalmaktan silinmiştir; kim olduğu anlaşılmaz.
- **Son kapı:** Camlıdır; üçüncü sütunun yıkılışı bu camdan görülür.

**Mekân notu:** Bu koridor ilerledikçe daha az asset gerektirir. Oyunun en uzun hissettiren bölümü, üretimi en ucuz bölümüdür.

## Final

Final önce her şeyin bir rüya olduğunu düşündürür, sonra yaşananların gerçek olduğunu dört kanıtla tescil eder.

1. **Sabah.** Uyanıştan sona kadar oyun giriş gibi kendi oynar, yalnız baş serbesttir. Saat 07:40, oda aydınlık. İki arkadaş da odadadır ve hiçbir yere gitmediklerini söylerler: “Ne oldu sana? Okuldan geldin, yattın, sabaha kadar uyudun.”
2. **Rahatlama.** Karakter ve oyuncu her şeyin bir rüyadan ibaret olduğunu sanar.
3. **Kanıtlar.**
   - Cüzdan akşam bırakıldığı gibi komodindedir ama saç telinin durduğu şeffaf gözü boştur.
   - Saç teli 4 numaralı yatağın çıplak şiltesinin üzerindedir. Karakter onu oraya gerçekte hiç koymamıştır; öteki katmanda bıraktığı hatıra ona ödül olarak geri verilmiştir.
   - Elinde Defne’nin çizdiği mürekkep kalp vardır.
4. **Son kare.** Pencereden yurdun girişi görünür. Üç sütun ayaktadır ama birinde ince bir çatlak vardır.

**Anlam:** Saç telinin geri verilmesi “anneden vazgeçilmez” fikrini yumuşatır. Karakter kaybı kabullenmiştir ama hatırayı taşımaya devam eder.

## Atmosfer, gerilim ve ses

Gerilimin tamamı ortamdan, sesten ve oyuncunun kendi hayal gücünden gelir; ekranda hiçbir varlık görünmez. İki istisna aynalar ve yalnızca kâğıda bakarken görünen gözetmen bacaklarıdır.

**Oyuncunun elleri**

- Bulunan her şey saklanır. **Tab** buluntuları sırayla ele alır, **G** eli boşaltır. Pencere, liste ya da bildirim yoktur, yalnızca kol görünür.
- İç ses her buluntuyu yorumlar ve bir sonraki adım için küçük bir ipucu verir.
- Biri telefonda konuşurken ya da karakter bir buluntu üzerine düşünürken uzaktan gelen sesler susar, sonra yavaşça döner.
- Altyazılar altta yarı saydam koyu bir kutudadır: üstte sarı harflerle konuşan ([İç Ses] gibi), altında tırnak içinde söz.
- Üç el yazısı birbirinden farklıdır: ders notları, Defne, 2025’te kaybolan öğrenci. Defne’nin çizimleri bastırarak karalanmış ve rahatsız edicidir.

**Gerilim araçları**

- Uzun bir yürüyüşten sonra durunca arkadan gelen fazladan bir adım.
- Oyuncu bakmadığında değişen ortam: kapılar, eşyalar, yazılar yer değiştirir.
- Sonsuz ya da tekrar eden koridorlar, yanlış kattaki aynı oda.
- Uzaktan gelen sesler: su, adım, yoklama anonsu, kalabalık bir pazar.
- Karakterle birlikte sönen ışıklar.
- Başkasının korkusu: Defne’nin fısıltıları ve çizimleri, oyuncunun görmediği şeyleri anlatır.
- Durmuş saatler, atlayan tarihler, akıp giden takvim.

**Seslendirme**

- Hedef tam seslendirmedir. Maliyet, girişteki 5-10 replik yerel ve açık kaynak bir Türkçe TTS ile seslendirilerek test edilecek.
- Maliyet yüksek çıkarsa: iç ses altyazı olarak verilir, altında karakterin mırıldanma sesi olur.
- Teknik karar: Bütün diyaloglar tek bir dosyadan okunur. Böylece sesler ileride kodu bozmadan eklenebilir.
- Durum (2026-12-23): Defne, anne, telefon, pazar ve sınav anonsları ile yoldan geçen iki öğrenci yerel ve ücretsiz bir Türkçe modelle seslendirildi. Ana karakterin gerçek bir sesi olmayacak; altyazısına anlaşılmaz bir fısıltı eşlik eder (Erdem). Oda arkadaşları için erkek sesi aranıyor.

**Müzik**

Müzik ve sesler gerilimi taşıyan ana araçlardır ve sıfır bütçeyle üç kaynaktan gelir: CC0 / telifsiz kütüphaneler (Freesound, OpenGameArt; lisansı her dosyada kontrol edilir), ücretsiz bir DAW ile kendi üretilen ambient ve drone parçalar, ve ajanlarla kullanılabilen yerel müzik üretim modelleri. Bu sonuncusu için aday \[ACE-Step 1.5\](https://github.com/ACE-Music/ACE-Step-1.5): MIT lisanslı, yerelde 4 GB’tan az VRAM ile çalışabiliyor, CLI ve REST API’si var. Proje sayfası telif riskine karşı üretilen parçaların özgünlüğünün kontrol edilmesini istiyor.

## Görsel stil, teknik ve geliştirme

Oyun Godot ile, sıfır bütçeyle ve kodun büyük kısmını Claude Code ile Codex’in yazdığı bir süreçle geliştirilir.

**Görsel stil**

- PS1/retro low-poly. Sis, düşük çözünürlük ve dithering, ajanların ürettiği kusurlu modelleri saklar ve tekinsizliği artırır. Sıfır bütçeyle gerçekçi grafik bu atmosferi tutturmakta zorlanır.
- Annenin yüzü ve Defne’nin halüsinasyonları gibi detaylar zaten gösterilmediği için karakter modelleme yükü düşüktür.

**Araçlar**

| Araç | Kullanım | Not |
| --- | --- | --- |
| Godot | Oyun motoru | Sahne ve kod dosyaları düz metin; ajanların okuyup yazması kolay |
| [Sculta](https://github.com/wrong-nebula/sculta) | Basit, sert yüzeyli modeller: ranza, dolap, masa, koridor, kapı, sütun | Rust ile yazılmış headless 3D modelleme motoru; MCP sunucusu var, .glb ve .obj çıktı veriyor; GPL-3.0 lisanslı |
| Blender | Detay isteyen ve organik modeller: silüetler, kıyafetler, kalıntılar | Ajanlara bağlanarak kullanılacak |

**Platform ve yayın**

- Yalnızca PC. İlk yayın itch.io (ücretsiz).
- Steam’in oyun başına yaklaşık 100 $ yayın ücreti var; sıfır bütçeyle sonraya kalır.
- Anonimlik: Platformlar kimlik ve vergi bilgisi ister ama mağazada görünen geliştirici adı takma ad olabilir.

**Ajanlarla geliştirme**

- İş bölümü yeteneğe göredir: Codex mekân, model, ışık ve animasyonu; Claude Code oyun mantığı, diyalog, ses mantığı ve kaydı üstlenir. Ortak kararları Claude Code verir.
- Çakışmayı önlemek için:
  - Tüm proje Git ile yönetilir; her ajan ayrı dalda, ayrı görevde çalışır.
  - Ortak bir kural dosyası (AGENTS.md / CLAUDE.md) iki ajanın da uyduğu kod ve klasör kurallarını tutar.
  - Bu belge, ajanların hikâye ve dünya kuralları için tek kaynağıdır.
- Diyaloglar tek bir veri dosyasından okunur (seslendirme için de gerekli).

## Açık konular

- [ ] Seslendirme: TTS testinin sonucuna göre tam seslendirme ya da altyazı + mırıldanma kararı.
- [ ] Instagram serisi: kullanıcı talep ettiğinde ele alınacak.
