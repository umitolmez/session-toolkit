# session-toolkit

*[English](README.md)*

Claude Code session'ları için bir eklenti. İlk skill'i `harvest`, biten bir çalışma session'ını gözden geçirip hangi skill, agent, hook veya kuralın ekleneceğini, güncelleneceğini ya da silineceğini önerir. Numaraları sen seçersin. Seçmeden hiçbir şey yazılmaz.

## Neden?

Bir session'ın en değerli kısmı çoğu zaman ters giden şeylerdir: sessizce kaybolan bir parametre, yeşil görünen ama hiçbir şeyi test etmeyen bir kontrol, iki kez anlatmak zorunda kaldığın bir adım. Biri yazmazsa bu bilgi session kapanınca kaybolur. Bu skill bulma ve yazma işini yapar, kararı sana bırakır.

## Nasıl çalışıyor?

```mermaid
flowchart TD
    A[Claude Code'da çalışırsın] --> B["/session-toolkit:harvest yazarsın"]
    B --> C{Hangi session?}
    C -->|Bu session| D[Claude konuşmayı inceler]
    C -->|past| E[En fazla üç tane seçersin, Claude her birinin kısa özetini okur]
    D --> F[Kanıtlı, numaralı öneriler]
    E --> F
    F --> G[Numaraları seçersin]
    G --> H[Yalnızca onlar yazılır]
    G --> I[Kararlar kaydedilir, reddettiklerin tekrar önerilmez]
```

Hiçbir şey kendiliğinden çalışmaz: hook yoktur, ayarlarına bir şey eklenmez. Session'ı kapatmadan önce çalıştır, böylece Claude konuşmanın tamamını görür.

### Neler önerilir?

- Her ekleme veya güncelleme önerisinin session'dan bir kanıtı olmalıdır.
- Tekrar yaşanma ihtimali yüksek olmalı ve zaten belgelenmemiş olmalıdır.
- Prosedür ve düzeltmelerde işe yaradığını gösteren kontrol yazılır, yoksa "unverified" diye işaretlenir. Denenip işe yaramayan yollar da saklanır.
- Bir kez görülen, maliyeti düşük şeyler izleme listesine alınır. Tekrarlanırsa öneriye dönüşür.
- Silmenin şartları ayrıdır. Yanlış, tekrar eden, çelişen veya bir hook'un zaten uyguladığı satırlar için önerilebilir. Yerini başkası almış ya da artık çalışmayan bir skill, agent, hook veya komut için de önerilebilir. Kanıt session'dan ya da dosyalardan gelir. Silmeden önce diğer kopyanın yerinde olduğu veya hook'un gerçekten engellediği kontrol edilir.
- Bütün bir dosya kalıcı olarak silinmez: güncel hali git'te yoksa `~/.claude/session-harvest/removed/` altına taşınır.
- Tabloda en fazla 5 öneri olur. Şartları geçen diğerleri "Also passed" altında listelenir. "Kayda değer bir şey yok" da geçerli bir sonuçtur.
- Güvenlik kuralı gevşeten veya bütün bir dosyayı silen öneriler ⚠ ile işaretlenir ve "hepsi" onayına girmez. Numarasını ayrıca yazman gerekir.

### Nereye yazılır?

Sırayla ilk uyan yere: kaynağı düzelt, var olanı güncelle, hook, CLAUDE.md satırı, yeni skill, yeni agent. Güncelleme yeni dosyadan önce gelir, çünkü benzer durumlarda tetiklenen skill'ler birbiriyle çakışır.

## Kurulum

Python 3.9 veya üstü ve git gerekir. Başka bağımlılığı yoktur.

Terminalde:

```
claude plugin marketplace add umitolmez/session-toolkit
claude plugin install session-toolkit@umitolmez
```

Kaldırmak için (karar kaydı, sen silene kadar `~/.claude/session-harvest/` içinde kalır):

```
claude plugin uninstall session-toolkit@umitolmez
claude plugin marketplace remove umitolmez
```

## Güncelleme

Bu marketplace için otomatik güncelleme varsayılan olarak kapalıdır. Açmak için Claude Code'da `/plugin` yaz, **Marketplaces** bölümünden `umitolmez` seç ve otomatik güncellemeyi aç.

Elle güncellemek için:

```
claude plugin marketplace update umitolmez
claude plugin update session-toolkit@umitolmez
```

Sonra `/reload-plugins` yaz ya da yeni bir session aç. Önemli değişikliklerden haberdar olmak için GitHub'da bu repo'da Watch menüsünden **Releases** seç.

## Kullanım

| Komut | Ne yapar? |
|---|---|
| `/session-toolkit:harvest` | Açık olan session'ı inceler |
| `/session-toolkit:harvest past` | Projedeki son session'ları listeler, seçtiklerini inceler |

## skill-creator ile birlikte

Anthropic'in `skill-creator` skill'i kullanılabiliyorsa yeni skill'ler ve büyük yeniden yazımlar onunla yapılır. Neyin saklanacağına ve nereye yazılacağına `harvest` karar verir. `skill-creator` testleri iznin olmadan çalıştırılmaz, çünkü token harcar ve gerçek işler başlatabilirler.

## Gizlilik

- Script yerelde çalışır, ağa bağlanmaz ve model çağırmaz.
- Kararlar `~/.claude/session-harvest/ledger.jsonl` dosyasında tutulur.
- `past`, Claude Code'un bilgisayarında tuttuğu session kayıtlarını okur. Liste ve özetler açık olan session'da Claude'a verilir. Yaygın parola ve token kalıpları önce silinir. Bu garanti değildir, sırlar için buna güvenme.

## Durum

Yeni. Script örnek kayıtlarla test edildi (`bash tests/test.sh`). Önerilerin sonraki session'ları ne kadar iyileştirdiğine dair henüz veri yok. Issue açabilirsin.

## Lisans

MIT
