<div align="center">
<a href="https://www.patreon.com/checkout/patientx?rid=30204682">
  <img src="https://shields.io/badge/Patreon-Support%20My%20Work-F96854?style=for-the-badge&logo=patreon&logoColor=white" alt="Patreon'da destek ol" />
</a>
</div> 

# comfyui-rocm

[English](README.md) | **Türkçe**

AMD ekran kartlarında daha iyi performans için AMD'nin resmi ROCm ve PyTorch kütüphanelerini kullanan, yalnızca Windows'a özel ComfyUI sürümü.

[otomatik kurulum ile Triton, Sage Attention, Flash Attention ve bitsandbytes gibi popüler performans artırıcı paketleri içerir]

- Şu an desteklenen ekran kartları: GCN5 / Vega, RDNA1*, RDNA2, RDNA3 ve RDNA4.
  * not: bazı 5000 serisi kullanıcıları, mevcut rocm-pytorch paketleriyle ComfyUI'da düşük performans aldıklarını bildiriyor. Onlar için ne yazık ki tek diğer seçenek comfyui-zluda. İkisini aynı bilgisayara birbirini etkilemeden kurup kullanabilirsiniz; ikisini de deneyip karşılaştırmaktan çekinmeyin.

# YENİLİKLER #

* Yalnızca RDNA2'ye özel comfy-kitchen artık kurulum ve güncelleme dosyalarına entegre edildi. Aşağıdaki elle yöntem yerine lütfen bunları kullanın. Yakın zamanda güncelleme yaptıysanız RDNA2 kartlarda bu fork zaten otomatik olarak kullanılıyor olmalı.
* Artık yalnızca RDNA2 kartları hedefleyen bir comfy-kitchen forkum [burada](https://github.com/patientx/comfy-kitchen). Resmi paketi takip etmeye çalışacağım. Bir hafta kadar uzakta olacağım; bu forku senkronize etmeye devam edeceğim ama yerel çalışma yapamayacağım. RDNA2 kartlar için entegre edeceğim. Şimdilik denemek isteyen olursa (yalnızca RDNA2): https://github.com/patientx/comfy-kitchen/releases adresindeki en son paketi `python_env\python.exe -m pip install --force-reinstall --no-deps <sürümdeki wheel adresi>` komutuyla kurun ve int8-rocm node'unu kaldırın. comfyui-rocm güncelleme bat dosyası int8-rocm'u yeniden kurmaya çalışacaktır. Haftaya falan bunu sisteme ekleyene kadar, ana uygulama güncellenip node'lara geçtiğinde bat dosyasından çıkın VEYA güncelleme bat dosyasının bir kopyasını alıp int8-rocm'u listeden silin. Tekrar belirteyim, bu yalnızca bir hafta kadar beklemek istemeyenler için geçici bir çözüm.
* MiniMAXAI'nin yeni "MiniMax-H3-Image" modeliyle görsel üretme ve düzenleme için örnek iş akışı (workflow) eklendi. Modelleri https://huggingface.co/Comfy-Org/MiniMax-H3-Image adresinden indirip iş akışını kullanın. Varsayılan 4 MP ile 16 MP arasıdır. Varsayılan adım sayısı 6'dır; bu damıtılmış (distilled) bir model. Çoğu H3 LoRA'sı da çalışır.
* minimax-h3 modelini kullanan deneysel bir görsel düzenleme iş akışı eklendi; evet, video modeliyle görsel düzenleme. Şaşırtıcı derecede iyi ve hızlı çalışıyor; sürekli kullandığımız 1 MP altı yerine rahatlıkla 2-3 megapiksel yapabiliyor. Her şey iş akışının içinde açıklanıyor. İş akışını açın, gereken üç node'u kurun ve deneyin. [Buradan indirin](https://github.com/patientx-cfz/comfyui-rocm/blob/master/sample-workflows/-minimax-h3-image-edit.json).
* ROCm ve PyTorch adresleri yeni "rocm10" nightly deposuna güncellendi; kararlı sürümde şu an bazı sorunlar olduğu için bunu kullanıyoruz. Desteklenen tüm ekran kartları için güncel paketler mevcut olmalı.

<details>
<summary><strong> :: Eski haberler :: </strong></summary>

* Hibrit bir MiniMax H3 iş akışı eklendi. "sample-workflows" klasöründen alabilirsiniz. [H3 SLA Attention](https://github.com/patientx/comfyui-h3-sla-attention-rocm) forkumu kullanıyor; bu, [ethanfel'in forkundan](https://github.com/ethanfel/ComfyUI-PlagueKind-Nodes-only-sparse), o da PlagueKind'ın harika [node paketinin](https://github.com/PlagueKind/Comfyui-PlagueKind-Nodes) bir bölümünün forkundan geliyor. H3 ile kullanıldığında, en azından RDNA2'de sage-attention'dan çok daha hızlı; iş akışını daha yeni kartlarda da deneyip işe yarayıp yaramadığına bakabilirsiniz. RDNA3+ için SLA node'undan önce en azından ck-attention eklediğinizden emin olun; o RDNA2 ve altında çalışmaz ama yeni kartlar için şu an en iyi seçenek. Yardım etmek isteyenler, comfyui-rocm klasörü içinde komut satırında şu komutu çalıştırıp (kopyala-yapıştır, Enter) oluşan .json dosyasını sabitlenmiş issue üzerinden bana gönderebilir: `python_env\python.exe custom_nodes\comfyui-h3-sla-attention-rocm\sla_autotune_probe.py --full` (oluşan .json dosyası aynı klasörde olur: "custom_nodes\comfyui-h3-sla-attention-rocm\sla_probe_gfx1***.json")
* Pakete dahil [ComfyUI-INT8-Fast-ROCM](https://github.com/patientx/ComfyUI-INT8-Fast-ROCM) önemli bir güncelleme aldı. Artık tüm int8 işlemlerini node'un int8 çekirdeğine yönlendiren global bir "hijacker" var; böylece int8 modelleri ve VAE'leri ComfyUI'ın kendi yükleyicileriyle yükleyebiliyoruz. (node'un kendi yükleyicileri de kullanılmaya devam edebilir) Yalnızca RDNA3 altında otomatik devreye girer; yeni kartlar özel yükleyicileri kullanmadıkça bunu kullanmak zorunda kalmaz.
* `rocm-pytorch-package-updater.bat` eklendi. ROCm ve PyTorch paketlerini mevcut en son sürümlere kolayca günceller. Daha yeni bir rocm-pytorch bir sorunu çözebileceği veya ilk kurulumdakine göre iyileştirme/hızlanma getirebileceği zaman işe yarar. (Uygulamanın kendisi değil; o yine `comfyui-rocm-updater.bat` ile güncellenir)
* [ComfyUI-INT8-Fast-ROCM](https://github.com/patientx/ComfyUI-INT8-Fast-ROCM) ile int4 modelleri ve int8 clip modellerini kullanabilirsiniz (en son sürüme güncellemeniz gerekir). Ayrıntılar onun readme dosyasında.
* Pakete dahil [ComfyUI-INT8-Fast-ROCM](https://github.com/patientx/ComfyUI-INT8-Fast-ROCM) artık doğrudan ComfyUI'ın kendi yükleyicisiyle uyumlu int8-convrot formatına dönüştürüyor. Şu an yerleşik yükleyici AMD kartlarda ya yavaş ya da sorunlu; daha iyi hız ve AMD uyumluluğu için bu node'un yükleyicisini kullanın. Denediklerim arasında tek aykırı model qwen-image-edit oldu; çalışması için dtype'ı elle float32 seçmem gerekti. Denediğim her model yerleşik yükleyiciden daha hızlı (yerleşik yükleyici yamalarla vb. çalıştırılabiliyorsa). Özel yükleyiciyi deneyin.
  <img width="446" height="306" alt="image" src="https://github.com/user-attachments/assets/cf103398-404c-4ff7-8f92-96704e8f427d" />
* ROCm ve PyTorch derlemeleri çoklu mimari (multi-arch) derlemelerine güncellendi. Pek sorun çıkarmaması lazım; şimdilik yalnızca gfx942 ve gfx950 için Windows derlemesi yok gibi, onlar geçici olarak eski adresleri kullanıyor. Her ekran kartını test edemiyorum; kartınız bu yeni sistemde tanınmıyorsa lütfen issue açın.
* [ComfyUI-INT8-Fast](https://github.com/BobJohnson24/ComfyUI-INT8-Fast) forkum [ComfyUI-INT8-Fast-ROCM](https://github.com/patientx/ComfyUI-INT8-Fast-ROCM) eklendi; int8 quantize edilmiş modelleri Triton ile kullanmamızı sağlıyor. Quantize edilecek modelin bf16 sürümü gerekir veya huggingface ya da civitai'den hazır quantize modeller indirilebilir. Denediğim her model fp8 quantizasyonlarından en az yüzde 25-40 daha hızlıydı ve kalitesi daha iyi ya da aynıydı. Destekleyen modellerde ComfyUI'ı --use-sage-attention ile başlatarak veya kjnodes'un "patch sage attention" node'uyla Sage-attention eklenebilir. Üretim sürelerine ciddi katkısı olur.
* Hem kurulum hem başlatma bat dosyasına renk kodlaması eklendi.
* `install.bat` için log kaydı ve `--debug` seçeneği eklendi.
* [TheRock](https://github.com/ROCm/TheRock) tarafındaki son güncellemeler sayesinde artık GCN5/Vega'dan en yeni RDNA4 kartlara kadar tam ekran kartı desteğimiz var.
* Basit bir güncelleyici eklendi; comfyui-rocm kurulumunuzu güncel tutmak için çalıştırın.
* "sample-workflows" klasörüne test edilmiş iş akışları eklendi. Şu an Wan 2.2 i2v, ltxv2.3 yalnızca distill model ve distill LoRA kullanan 2 aşamalı dev model iş akışları var.
* kijai'nin hfremotevae node'ları eklendi. Şu model türlerinde daha hızlı ve bellek taşmasız (OOM) VAE decode (encode değil) için kullanabilirsiniz: SD 1.5, SDXL, Flux, HunyuanVideo ve türevleri (örneğin z-image gibi Flux VAE kullanan her model de bunu kullanabilir).

<img width="1171" height="478" alt="image" src="https://github.com/user-attachments/assets/4d6c19e4-a9c5-4671-8155-92ef08258000" />

* 9000 serisi (gfx120X) artık varsayılan olarak torch 2.12 kullanıyor (2.10'un bu yeni kartlarda Wan/LTXVideo vb. + FP8 ile sorunları var).
* Ekran kartı algılama yine düzeltildi.
* RDNA1 desteği eklendi.
* Windows 11 için ekran kartı algılama iyileştirildi.
* Daha iyi derleme için gömülü Python'a tam Python entegrasyonu eklendi (Sage Attention vb. bu dosyalara ihtiyaç duyuyor).
* `comfyui-rocm.bat` dosyasına gelişmiş ayarlar eklendi. Varsayılan halleriyle sorunsuz çalışır; ne yaptığınızı biliyorsanız değiştirebilirsiniz.
* Sürekli yalnızca NVIDIA olduğuna dair aynı hatayı veren comfy-aimdo kontrolü kapatıldı; şu an AMD için işe yaramıyor. aimdo hâlâ kurulu, bu sadece her seferinde çıkan bir uyarıydı.
* Flash Attention artık tüm RDNA kartlarda kullanılabiliyor.
</details>

### Önemli Not
Kullanıcı klasörünüze, Windows veya Program Files klasörlerinin içine **KURMAYIN**. İngilizce olmayan karakter içeren bir klasöre kurmayın. En iyisi istediğiniz sürücünün kök dizinine kurmaktır.

## Kurulum (Yalnızca Windows)

1) Git'i indirip kurun ([https://git-scm.com/download/win](https://git-scm.com/download/win)). Kurulum sırasında Git'i sistem PATH'ine eklemek için "Use Git from the Windows Command Line and also from 3rd-party software" seçeneğini işaretlemeyi unutmayın.
2) Visual C++ Runtime kütüphanesini indirip kurun: [https://aka.ms/vs/17/release/vc_redist.x64.exe](https://aka.ms/vs/17/release/vc_redist.x64.exe).
3) Visual Studio Build Tools'u indirip kurun: [https://aka.ms/vs/17/release/vs_BuildTools.exe](https://aka.ms/vs/17/release/vs_BuildTools.exe).
(aşağıdaki ekran görüntüsündeki gibi "Desktop development with C++" seçeneğini işaretleyin.)
<img width="1233" height="620" alt="image" src="https://github.com/user-attachments/assets/8bd483a3-9ffa-4329-8605-3d74cafd3c90" />
  
4) En son paketi `https://github.com/patientx-cfz/comfyui-rocm/releases` adresinden indirip istediğiniz bir klasöre açın (tercihen C veya D sürücüsünün kök dizini).
5) İşlemcinizde 5600G gibi tümleşik grafik birimi VARSA, bu forku kurmadan önce lütfen onu BIOS'tan kapatın.
6) Şunu çalıştırın:

```bash
install.bat
```
* Kurulum sırasında nelerin indirilip kurulduğunu ayrıntılı görmek isterseniz `install.bat --debug` kullanın.
* Bu dosya AMD ekran kartınızı (umarım) otomatik algılar ve doğru ROCm ile PyTorch paketlerini kurar. Elimde yalnızca bir RX 6800 var, diğer AMD kartları test edemiyorum.
* Kurulum kısmen taşınabilirdir ve sistemde Python kurulu olmasını gerektirmez. Örneğin mevcut `ComfyUI-Zluda` kurulumunuzu etkilemeden ayrıca deneyebilirsiniz. HIP kurulu olmasına da gerek yoktur; bu bileşenler artık ROCm paketleriyle birlikte venv içine kuruluyor.
* comfyui-rocm'u ilk kez çalıştırmadan önce `comfyui-rocm-updater.bat` dosyasını en az bir kez çalıştırmanız önerilir; böylece kurduğunuz andaki en son sürümü kullanırsınız. Uygulamayı güncel tutmak için de `comfyui-rocm-updater.bat` dosyasını düzenli olarak çalıştırın.
* Uygulamayı daha sonra çalıştırmak için `comfyui-user.bat` dosyasını veya masaüstündeki kısayolunu kullanabilirsiniz. Önerim, `comfyui-user.bat` dosyasını başka bir adla kopyalayıp o kopyayı düzenlemeniz; böylece güncellemede sorun yaşamazsınız. (`comfyui-rocm.bat` dosyasında değişiklik yapmayın; onun yerine `comfyui-user.bat` dosyasını kullanıp düzenleyin)
* Şu an bat dosyasında RX 6800'ümle kullandığım bazı başlatma seçenekleri var. Bunları düzenleyebilirsiniz; ileride daha fazla seçenek eklemeye çalışacağım.

## İlk Çalıştırma
* Önceki tüm adımları doğru yaptıysanız kurulum hatasız tamamlanır. Uygulamayı `comfyui-user.bat` ile başlatabilirsiniz. Elinizde checkpoint varsa ComfyUI'ın varsayılan iş akışlarıyla kullanabilmek için `models/checkpoints` klasörüne kopyalayın. Özel klasörler belirtmek için [ComfyUI'ın Extra Model Paths YAML dosyasını](https://docs.comfy.org/development/core-concepts/models) kullanabilirsiniz.

## Uygulamayı ve temel rocm-pytorch paketlerini güncel tutma
* Yeni sürümlerin yayınlanmasını beklemek her zaman mümkün, ama iki güncelleme bat dosyasını kullanmak daha iyi:
* `comfyui-rocm-updater.bat`: comfyui-rocm'u en son sürüme günceller ve gerekiyorsa gerekli paketleri de günceller.
* `rocm-pytorch-package-updater.bat`: ROCm ve PyTorch paketlerini mevcut en son sürümlere günceller. Daha yeni bir rocm-pytorch bir sorunu çözebileceği veya iyileştirme getirebileceği zaman işe yarar.
* comfyui-rocm'u güncel tutmak için birincisini kullanın; olası performans iyileştirmeleri için ikincisini haftada veya iki haftada bir çalıştırın. (bu tamamen isteğe bağlı)

## Sorun Giderme

## Birden Fazla Ekran Kartı (tümleşik + harici)

Windows'ta ComfyUI harici kart yerine tümleşik ekran kartını seçebilir.

1. `listgpus.bat` dosyasını çalıştırın ve harici kartınızın numarasını not edin (örn. `1 AMD Radeon RX 9060 XT`).
2. `comfyui-user.bat` dosyasını açın (`comfyui-rocm.bat` değil, güncellemeler onun üzerine yazar) ve
 - RDNA4 dışında bir kart kullanıyorsanız ve dosyada params satırı zaten varsa, params= satırının sonuna, " işaretinden önce şunu ekleyin:

   ```
    --cuda-device 1
   ```

VEYA RDNA4 kullanıcısıysanız, `set "DISPLAY_PARAMS=..."` satırının hemen öncesine şu satırı ekleyin:

   ```
   set "PARAMS=%PARAMS% --cuda-device 1"
   ```

   `1` yerine kendi numaranızı yazın.
3. ComfyUI'ı başlatın. Logda `Set cuda device to: 1` yazmalı ve harici kartınız `cuda:0` olarak görünmelidir. Bu beklenen bir durum: görünen tek kart seçtiğiniz kart olduğu için mantıksal cihaz 0 olur.

Alternatif: Aygıt Yöneticisi → Görüntü bağdaştırıcıları bölümünden tümleşik kartı devre dışı bırakın (Cihazı devre dışı bırak; Kaldır değil). Sonrasında kart numaraları değişebileceği için `listgpus.bat` dosyasını yeniden çalıştırın. Monitörünüz anakart çıkışına bağlıysa görüntü gider.

### Uyumsuzluklar
- comfyui-rocm yolundaki hiçbir klasör adında İngilizce olmayan karakter KULLANMAYIN.
- Sisteminizde eski NVIDIA ekran sürücüsü kalıntısı olmadığından emin olun.

## Teşekkürler

- [ComfyUI](https://github.com/comfyanonymous/ComfyUI)
- [AMD TheRock Ekibi](https://github.com/ROCm/TheRock)
- [0xDELUXA](https://github.com/0xDELUXA)
- [kijai](https://github.com/kijai)
