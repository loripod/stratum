# Registro delle prove · Stratum 1.7.0

Rilevazioni del 24 dicembre 2026 UTC. Le impronte indicate sono SHA-256 esadecimali. Le verifiche sui file pubblici e sul backport sono ripetibili senza dispositivo. I dati del telefono sono osservazioni storiche, con il dettaglio delle fonti nel [rapporto di prova](TEST_REPORT.md).

## 1. Materiali verificati

La revisione si basa sul rapporto tecnico originario, sulle osservazioni A/B anonimizzate e sugli artefatti pubblici. I log grezzi e gli allegati privati sono esclusi da questo ramo. Il [riproduttore](experiment/reproduce.sh) rigenera il diff della classe esterna e verifica il digest. Il controllo indipendente ha incluso anche le cinque classi annidate.

| Materiale riproducibile | SHA-256 |
|---|---|
| [Patch sperimentale](experiment/stratum-1.7.0-backport.patch) | `43b1f6dfdb85ccc5fdb84c8369bf4324e51e6ca96ae77ad143bcc827aaac62e8` |
| Diff `javap` rigenerato | `5704dade3d8a734c679e4daeb3049020e4bdc60207b0309bb7973462037b1e82` |

## 2. Confronto delle release pubbliche

Verificati gli asset standard `com.stratumauth.app.apk` tramite digest pubblicato su GitHub, `apksigner`, `aapt2`, marcatori `META-INF/androidx.*.version` e `dexdump -d`. Nessun APK è stato avviato.

| Dato | [v1.6.2](https://github.com/stratumauth/app/releases/tag/v1.6.2) | [v1.7.0](https://github.com/stratumauth/app/releases/tag/v1.7.0) |
|---|---|---|
| Commit | `2306d75ad15badd220e5a1ce9b93a8e64e76318c` | `86c4e7c520ce30a21fa2887f1ae484442f06225d` |
| SHA-256 APK | `e088893cfcf4787434f271715c2f9855cba82eb5a1f2e5e7b15958614c12a57c` | `2e267c91cb020ec87b41ab8f4c7a192b0a89f6192291511341cf083316e10bf9` |
| Version code · minSdk · compile/target | 16 · **23** · 36 | 17 · **24** · 37 |
| NuGet Core · Biometric risolti in Release | 1.17.0.2 · 1.1.0.32 | 1.19.1 · 1.1.0.33 |
| AndroidX Core · Biometric negli APK | 1.17.0 · 1.1.0 | 1.19.1 · 1.1.0 |
| Schemi verificati | v1, v2, v3 | v2, v3 |

Entrambe le release hanno un firmatario con impronta `b975b325e4f39465df1034d6bc2c11a3926f60cc07b820c51fbe1c757555f28a`, corrispondente al [README](https://github.com/stratumauth/app/blob/86c4e7c520ce30a21fa2887f1ae484442f06225d/README.md#signature). Nella verifica generale di 1.6.2 compaiono avvisi sulla copertura di voci META-INF da parte del solo schema JAR v1. Con `apksigner verify --verbose --print-certs --min-sdk-version 28 --max-sdk-version 28` entrambe verificano con v3. Entrambe dichiarano i permessi USE_FINGERPRINT e USE_BIOMETRIC.

**Correzione del rapporto storico.** Il minSdk 24 si applica al solo APK GitHub 1.7.0 tra i due confrontati. L'installazione Play con base e tre split, minSdk 28 e certificato corrispondente è descritta nel rapporto. Questi file non sono stati riesaminati. Il minSdk dichiarato non identifica la versione del sistema operativo in esecuzione.

### Riscontri nel DEX

- Nella 1.6.2 il controllo usa le due sonde e `Api23Impl` delega ad Android. In `classes.dex` si vedono `hasEnrolledFingerprints` a `0x3739b0`, `isHardwareDetected` a `0x3739d0` e `authenticate` a `0x373a10`.
- Nella 1.7.0 ottimizzata restano costruttore e `from` nella classe esterna. `BiometricManager.a()` produce 12 a `0x1a5f5c` con il compat presente. `canAuthenticate(int)` prepara −1 a `0x1a5de2`. Nel ramo API 28 con feature e blocco sicuro chiama `a()` a `0x1a5ef6` e restituisce −1 a `0x1a5f04` se la risposta è diversa da zero. Gli offset valgono solo per questi file.

## 3. Provenienza delle dipendenze

Il [progetto Android](https://github.com/stratumauth/app/blob/86c4e7c520ce30a21fa2887f1ae484442f06225d/Stratum.Droid/Stratum.Droid.csproj) dichiara Biometric. Nel grafo Release ripristinato, Core 1.19.1 arriva transitivamente anche tramite Work.Runtime 2.12.0 e Core.Core.Ktx 1.19.1. Il solo requisito minimo di Biometric non fissa la versione risolta.

| Artefatto verificato | SHA-256 |
|---|---|
| [NuGet Xamarin.AndroidX.Core 1.19.1](https://www.nuget.org/packages/Xamarin.AndroidX.Core/1.19.1) | `26d9382a0860c6cb29015037e18d511c668c2cb37d1956c3e79a2bd07932c128` |
| [NuGet Xamarin.AndroidX.Biometric 1.1.0.33](https://www.nuget.org/packages/Xamarin.AndroidX.Biometric/1.1.0.33) | `87930c8b59b772e9c66039217a1e4a9280a2fd800e5b57942876533b4b2a332d` |
| [Google Maven Core 1.19.1](https://dl.google.com/dl/android/maven2/androidx/core/core/1.19.1/core-1.19.1.aar) | `08108ea780205bd54603088a62a6dd5378f63bd25542674be24cd4cdb8191a09` |
| [Google Maven Core 1.20.0](https://dl.google.com/dl/android/maven2/androidx/core/core/1.20.0/core-1.20.0.aar) | `b1444c654bc768db71461ec5a9e7665911cf17e3c6818ca4a225057a497f27a7` |
| [Google Maven Biometric 1.1.0](https://dl.google.com/dl/android/maven2/androidx/biometric/biometric/1.1.0/biometric-1.1.0.aar) | `270c7b7d99942d5ec1dd88594e4648feb33d8e31d8c3c2ab2321d49d9abdfc1f` |

I due pacchetti NuGet scaricati coincidono con la cache e gli AAR incorporati coincidono byte per byte con Google Maven. Gli AAR e JAR dei sorgenti delle tre coordinate Maven concordano con i digest dei rispettivi file Gradle `.module`, pubblicati dalla stessa fonte. `dotnet nuget verify --all` identifica Microsoft come autore e NuGet.org come controfirmatario. Per pacchetto, zero errori e otto avvisi relativi alla revoca (NU3018, NU3028). La revoca non è stata accertata. Le verifiche riguardano le dipendenze biometriche in esame, senza estendersi a ogni pacchetto transitivo.

## 4. Dal commit alle classi del candidato

Il [commit correttivo](https://github.com/androidx/androidx/commit/6c7fe2c599c86cf1fe5bb451d7358c4873dcd322) cita [543076354](https://issuetracker.google.com/issues/543076354). Il riferimento è verificato nel messaggio del commit. Non si presume lo stato corrente del ticket.

Il diff Java applicato senza tolleranza al sorgente 1.19.1 cambia il digest di `FingerprintManagerCompat.java` da `a47b6be35b1c9661826eabc2d06a393346357f9df487ca6a436f218c9043614c` a `870d8fcb43a6e6678a59082d2560f28a3e93b2486b4967cadfb1a13bddd097d3`. Il risultato coincide con il file al commit e con i sorgenti della 1.20.0. Lo stesso sorgente inerte della 1.19.1 è presente nella 1.18.0.

Ricompilazione separata con `javac --release 11 -g -proc:none` (Temurin 21.0.13.1), android.jar 37, Core 1.19.1, annotation-jvm 1.10.0, Kotlin stdlib 2.1.20, jspecify 1.0.0 e [stub del framework](https://github.com/androidx/androidx/blob/6c7fe2c599c86cf1fe5bb451d7358c4873dcd322/biometric/biometric-stubs/src/main/java/android/hardware/fingerprint/FingerprintManager.java) solo nel classpath di compilazione. Nessuna classe stub della piattaforma è stata aggiunta all'AAR. Le sei classi ricompilate sono identiche alle corrispondenti classi Maven e a quelle della patch. Le firme pubbliche delle quattro classi preesistenti coincidono secondo `javap -public -s`.

| Classe sotto androidx/core/hardware/fingerprint | Operazione | SHA-256 finale |
|---|---|---|
| FingerprintManagerCompat | sostituita | `e4e40cfd149a41d0b7cc9071b926f63e16ba6aefa8acff996b7f31504cc3ba51` |
| $AuthenticationCallback | sostituita | `4e8a7d6df93e1ad117b761d08bf97ef8472730dfd55df173848ced1e6c2fd43e` |
| $AuthenticationResult | sostituita | `34399a5caaadd11390e778925249da1752a5101dee6524cf9ae125b13db7516c` |
| $CryptoObject | sostituita | `b8ec82b0e79ab4c1cf82618f6c308589a025dab5cbcb6c4b2fc1ed47db8ac6ce` |
| $Api23Impl | aggiunta | `2c0e793d548524059e1c6f7856a85f5a7fa2e2b06d124e149a919fdfa24c465d` |
| $Api23Impl$1 | aggiunta | `5a3d280a89d27529354fa8ff5cc455ed82cb7018760962c050c2009b3517affa` |

Nell'AAR varia solo `classes.jar`. Le altre 235 voci mantengono lo stesso contenuto decompresso. Nel JAR si passa da 1.099 a 1.101 voci, con 1.095 contenuti invariati, nessuna eliminazione, nessun duplicato e CRC validi. L'AAR conserva anche `proguard.txt` di 1.19.1. La corrispondenza delle classi non comprende tutte le regole del pacchetto 1.20.0.

| Uscita rigenerata | SHA-256 |
|---|---|
| classes.jar interno | `291d8e235b5090820ce234a48193b2acdd557a4f3d00b75d4fb2a1edff058099` |
| core-backport.aar | `c104f170fc9611687354d6243e5a54acb49803da0d9270a6b8417db277a4f862` |

La ricostruzione dell'AAR coincide con l'impronta dichiarata nel rapporto. La patch non contiene la diagnostica né l'identificativo separato delle build A/B. Non è possibile associare crittograficamente il file ottenuto ai log o agli APK storici.
