# session-harvest

*[English](README.md)*

Biten bir çalışma session'ını gözden geçirip hangi skill, agent, hook veya kuralın ekleneceğini ya da güncelleneceğini öneren bir Claude Code skill'i. Numaraları sen seçersin. Seçmeden hiçbir şey yazılmaz.

## Neden?

Bir session'ın en değerli kısmı çoğu zaman ters giden şeylerdir: sessizce kaybolan bir parametre, yeşil görünen ama hiçbir şeyi test etmeyen bir kontrol, iki kez anlatmak zorunda kaldığın bir adım. Biri yazmazsa bu bilgi session kapanınca kaybolur. Bu skill bulma ve yazma işini yapar, kararı sana bırakır.

## Nasıl çalışıyor?

```mermaid
flowchart TD
    A[Claude Code'da çalışırsın] --> B{Session nasıl bitiyor?}
    B -->|/session-harvest yazarsın| E[Claude tüm konuşmayı inceler]
    B -->|Doğrudan kapatırsın| C[SessionEnd hook'u session'ı kuyruğa alır]
    C --> D[Aynı projede sonraki session: tek satırlık hatırlatma]
    D -->|Kabul edersin| F[Claude kısa bir özeti inceler]
    E --> G[Kanıtlı, numaralı öneriler]
    F --> G
    G --> H[Numaraları seçersin]
    H --> I[Yalnızca onlar yazılır]
    H --> J[Kararlar kaydedilir, reddettiklerin tekrar önerilmez]
```

`SessionEnd` hook'u session'ı açık tutamaz ve sana soru soramaz. Soru bu yüzden bir sonraki session'ın başında gelir. `Stop` hook'u da uygun değildir, çünkü her cevaptan sonra çalışır.

En iyi sonuç için kapatmadan önce `/session-harvest` yaz. Claude o zaman özeti değil, konuşmanın tamamını görür.

### Neler önerilir?

- Her önerinin session'dan bir kanıtı olmalıdır.
- Tekrar yaşanma ihtimali yüksek olmalı ve zaten belgelenmemiş olmalıdır.
- Bir kez görülen, maliyeti düşük şeyler izleme listesine alınır. Tekrarlanırsa öneriye dönüşür.
- En fazla 5 öneri gelir. "Kayda değer bir şey yok" da geçerli bir sonuçtur.
- Güvenlik kuralı gevşeten öneriler ⚠ ile işaretlenir ve "hepsi" onayına girmez. Numarasını ayrıca yazman gerekir.

### Nereye yazılır?

Sırayla ilk uyan yere: kaynağı düzelt, var olanı güncelle, hook, CLAUDE.md satırı, yeni skill, yeni agent. Güncelleme yeni dosyadan önce gelir, çünkü benzer durumlarda tetiklenen skill'ler birbiriyle çakışır.

## Kurulum

Python 3.9 veya üstü gerekir. Başka bağımlılığı yoktur.

```
git clone https://github.com/umitolmez/session-harvest ~/.claude/skills/session-harvest
python3 ~/.claude/skills/session-harvest/scripts/harvest.py install
```

İkinci komut, yedek aldıktan sonra `~/.claude/settings.json` dosyasına iki hook ekler. İsteğe bağlıdır: çalıştırmazsan `/session-harvest` yine çalışır, yalnızca hatırlatma gelmez.

Kaldırmak için:

```
python3 ~/.claude/skills/session-harvest/scripts/harvest.py uninstall
rm -r ~/.claude/skills/session-harvest ~/.claude/session-harvest
```

## Kullanım

| Komut | Ne yapar? |
|---|---|
| `/session-harvest` | Açık olan session'ı inceler |
| `/session-harvest queue` | İncelemeden kapattığın session'ları inceler |

Bir session, senden en az 3 mesaj ve en az 10 araç çağrısı içeriyorsa kuyruğa alınır. Bunu `scripts/harvest.py` içindeki `MIN_PROMPTS` ve `MIN_TOOLS` ile değiştirebilirsin.

## skill-creator ile birlikte

Anthropic'in `skill-creator` skill'i yüklüyse yeni skill'ler onunla yazılır. Neyin saklanacağına ve nereye yazılacağına `session-harvest` karar verir, skill'i `skill-creator` yazar. Testleri iznin olmadan çalıştırılmaz, çünkü token harcar ve gerçek işler başlatabilirler.

## Gizlilik

- Script yerelde çalışır, ağa bağlanmaz ve model çağırmaz.
- Kuyruk ve karar kaydı `~/.claude/session-harvest/` içinde durur. Kuyrukta konuşma metni değil, dosya yolları ve sayılar bulunur.
- Kuyruk incelemesini kabul edersen session'ın özeti, açık olan session'da Claude'a verilir. Yaygın parola ve token kalıpları önce silinir. Bu garanti değildir, sırlar için buna güvenme.

## Durum

Yeni. Hook'lar ve script örnek kayıtlarla test edildi (`bash tests/test.sh`). Önerilerin sonraki session'ları ne kadar iyileştirdiğine dair henüz veri yok. Issue açabilirsin.

## Lisans

MIT
