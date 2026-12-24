# Stratum 1.7.0 · Chiusura dell'indagine biometrica

24 dicembre 2026 · Sony Xperia XZ Premium · Android 9 stock, API 28

**Indagine conclusa. Causa confermata per il percorso esaminato. Rilascio della correzione ancora aperto.** Il backport è una prova riproducibile. **Il backport è destinato soltanto a prove di laboratorio ed è escluso dall'uso in produzione.** La revisione ha individuato una perdita di callback nelle build Release ottimizzate e ha accertato che NuGet non offre ancora il binding richiesto.

## Problema e causa primaria

Con impronta registrata e database protetto, Stratum 1.7.0 può disabilitare lo sblocco biometrico prima di mostrare il prompt. Le release GitHub 1.6.2 e 1.7.0 incorporano entrambe AndroidX Biometric 1.1.0. Core passa da 1.17.0 a 1.19.1. A partire da 1.18.0, Core ha reso inerte `FingerprintManagerCompat`, ancora usata da quella versione di Biometric.

Su API 28, con feature impronta presente e blocco sicuro, il falso negativo sul sensore produce internamente 12 e poi `BIOMETRIC_STATUS_UNKNOWN` (−1). Stratum accetta solo 0 per `BIOMETRIC_STRONG`. Questa spiegazione è confermata dal sorgente, dal bytecode e dal DEX pubblico 1.7.0. Se la biometria era già attiva, aprire le impostazioni può anche cancellarne la configurazione. Il codice non dimostra che ciò sia accaduto sul dispositivo in esame.

## Prove e revisione indipendente

| Riscontro | Conclusione consentita |
|---|---|
| A/B sul Sony, già eseguito | A registra due letture −1. B registra tre letture 0, una cifratura autenticata completata e due decifrature autenticate completate. Una delle tre inizializzazioni di decifratura non ha esito esplicito. |
| Osservazioni manuali del rapporto originale | Attivazione, riapertura con dato sintetico, annullamento senza apertura, password errata respinta e password corretta accettata. Queste osservazioni non sono state ripetute qui. |
| Tre revisioni indipendenti in parallelo | Esame del flusso di sicurezza, della provenienza e compatibilità dei pacchetti, del sorgente AndroidX e dei bytecode. Ricontrollati anche la patch ricevuta, i due log, il rapporto e il diff. |
| Release pubbliche e sorgenti | Verificate entrambe le firme per API 28. Corretto il minSdk del precedente rapporto, 23 per la 1.6.2 e 24 per la 1.7.0 su GitHub. I file Play e gli APK storici di laboratorio non sono stati riesaminati. |
| Ricostruzione e prove locali | 350 test .NET superati. Nuova prova JVM con 112 asserzioni su tre JAR. Le sei classi del backport coincidono byte per byte con la 1.20.0 e con la ricompilazione del commit. |
| Sicurezza | Nel perimetro esaminato rimangono il requisito forte, il cifrario del risultato e l'autorizzazione Keystore per operazione. Nessun successo simulato o fallback debole aggiunto. La protezione della chiave biometrica non si estende automaticamente a tutte le copie della password. |

I rapporti consolidano le evidenze tecniche e gli esiti A/B anonimizzati.

## Correzione sperimentale e criticità

Il [bug AndroidX 543076354](https://issuetracker.google.com/issues/543076354) è citato dal [commit correttivo 6c7fe2c5](https://github.com/androidx/androidx/commit/6c7fe2c599c86cf1fe5bb451d7358c4873dcd322). La [patch originale](experiment/stratum-1.7.0-backport.patch) mantiene Core 1.19.1, sostituisce quattro classi e ne aggiunge due da Core 1.20.0. Il risultato ripetuto ha SHA-256 `c104f170fc9611687354d6243e5a54acb49803da0d9270a6b8417db277a4f862`. L'applicazione ordinaria del repository resta invariata.

**Rischio Release confermato nel DEX locale.** Con SDK 37 e R8 9.5.26 la delega al sensore rimane, ma vengono rimossi tutti e quattro i metodi di callback del wrapper legacy. Una regola mirata, sperimentata separatamente sugli input completi di Stratum, li conserva tutti. Il Sony su API 28 può usare il prompt di sistema. Il suo A/B positivo non copre il ramo legacy tipico delle API 24–27. Nessun risultato su quei dispositivi è dichiarato.

## Decisione upstream e attività residue

Il 24 dicembre 2026 l'[indice NuGet](https://api.nuget.org/v3-flatcontainer/xamarin.androidx.core/index.json) arriva a `Xamarin.AndroidX.Core 1.19.1`. Il tentativo con la sola dipendenza 1.20.0 fallisce con `NU1102`. Quando sarà disponibile un binding ufficiale contenente il ripristino, verificare prima l'aggiornamento della sola dipendenza e l'allineamento del grafo. Controllare DEX e callback prima della distribuzione. Restano le prove di laboratorio su API 24–27, 28, 29 e 30+, i casi negativi, l'invalidazione della chiave, la verifica SQLCipher e la revoca dei certificati NuGet.

La [issue #1453](https://github.com/stratumauth/app/issues/1453) riporta lo stesso sintomo in 1.7.0 su Huawei. La causa su quel dispositivo rimane da stabilire. L'autore ha pubblicato manualmente il commento tecnico il 24 dicembre 2026. [Commento nella issue #1453](https://github.com/stratumauth/app/issues/1453#issuecomment-8031427246).

## Riproduzione senza telefono

In Linux usare Bash, Git, curl, tar, unzip, GNU coreutils e diffutils, Python 3 con zlib e un JDK con `javac` e `javap`. Per confrontare le impronte del contenitore e del diff usare le [versioni provate](TEST_REPORT.md). Lo script di riproduzione scarica pacchetti pubblici da NuGet e Google Maven. Il checkout fornito deve contenere il commit `86c4e7c520ce30a21fa2887f1ae484442f06225d`. Il secondo percorso deve essere nuovo e fuori da ogni repository.

Eseguire dalla directory contenente questo documento, impostando i due percorsi assoluti.

```bash
repo=/percorso/assoluto/stratum
out=/percorso/assoluto/prova-nuova
bash experiment/reproduce.sh "$repo" "$out"
bash experiment/check-jvm.sh "$out"
```

Il primo comando estrae solo i progetti necessari, controlla e applica la patch nella copia, convalida i pacchetti, genera due AAR e confronta tutte le voci e il diff. Il secondo esegue le prove JVM con servizi simulati in una directory esterna ai progetti. Nessuno dei due crea APK. La riproducibilità byte per byte riguarda l'AAR e il diff nell'ambiente indicato. Non è stata stabilita per gli APK A/B.

### Verifica Release facoltativa di laboratorio

Con .NET 11, workload Android, SDK 37, Build Tools e JDK configurati, utilizzare solo la copia generata. Il parametro MSBuild accetta un file esterno e la patch conserva l'identificativo applicativo originale. Non installare il risultato sul dispositivo personale.

```bash
(
  set -e
  cd "$out"
  printf '%s  %s\n' c104f170fc9611687354d6243e5a54acb49803da0d9270a6b8417db277a4f862 core-backport.aar | sha256sum --check -
  dotnet publish source/Stratum.Droid/Stratum.Droid.csproj -c Release -r android-arm64 \
    -p:AndroidPackageFormats=apk -p:BiometricLabCoreAar="$PWD/core-backport.aar"
  release=source/Stratum.Droid/bin/Release/net11.0-android37.0/android-arm64
  unzip -p "$release/publish/com.stratumauth.app-Signed.apk" classes.dex > candidate.dex
  dexdump candidate.dex | awk '/^  Class descriptor/{show=($0~/FingerprintManagerCompat[$]Api23Impl[$]1;/)} show && /name|descriptor/'
)
```

Nella prova corrente il file contiene un solo DEX e il wrapper espone solo il costruttore. Confrontare anche `mapping.txt` e, in caso di multidex, tutti i DEX. Per la controprova si può ripetere la build in una seconda copia aggiungendo a `Stratum.Droid/proguard.cfg` la regola del [rapporto di collaudo](TEST_REPORT.md). La revisione ha ripetuto direttamente lo stadio R8 per questa variante.

## Fascicolo

[Indagine e alternative](INVESTIGATION.md) · [Fonti e digest](EVIDENCE.md) · [Collaudo e controlli residui](TEST_REPORT.md) · [Revisione di sicurezza](SECURITY_REVIEW.md) · [Valutazione upstream](UPSTREAM_REPORT.md) · [Commento GitHub](GITHUB_COMMENT.md)

Branch pubblico `biometric-review-1.7.0` · Tag `stratum-biometric-review-1.7.0-final`.
