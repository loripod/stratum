# Raccomandazione upstream · Stratum 1.7.0

Il commento tecnico è stato pubblicato manualmente il 24 dicembre 2026. [Commento nella issue #1453](https://github.com/stratumauth/app/issues/1453#issuecomment-8031427246).

L'indagine è conclusa. L'integrazione della correzione ufficiale è in attesa di upstream. Il backport è riservato alle prove di laboratorio ed è escluso dall'uso in produzione.

## Ricerca di duplicati

Ricerca su GitHub in `stratumauth/app`, incluse issue aperte e chiuse. Le ricerche distinte hanno coperto `biometric`, `biometrics`, `fingerprint`, `Xperia`, `"Android 9"`, `"1.7.0"`, `"FingerprintManagerCompat"` e `"543076354"`. Controllati anche i commenti per `"biometric unlock"` e le PR relative a biometria, fingerprint e classe compat.

| Segnalazione | Valutazione |
|---|---|
| [#1453 · Biometric unlock not available](https://github.com/stratumauth/app/issues/1453) | Aperta, Stratum 1.7.0 F-Droid, opzione disabilitata su Huawei. Stesso sintomo e versione. Livello API e causa di quel caso da confermare. |
| [#1150 · Biometric unlock broken](https://github.com/stratumauth/app/issues/1150) | Aperta, release precedente. Il prompt appare e il salvataggio fallisce. Fase diversa. |
| [#254 · App won't unlock with fingerprint when opened](https://github.com/stratumauth/app/issues/254) | Chiusa, episodio precedente con prompt visibile che si chiude subito. |

Nessuna PR equivalente è emersa dalle ricerche. La ricerca si limita ai contenuti indicizzati e visibili alla data della revisione.

## Disponibilità e compatibilità del binding

| Controllo eseguito | Esito |
|---|---|
| [Google Maven](https://dl.google.com/dl/android/maven2/androidx/core/core/maven-metadata.xml) e AAR 1.20.0 | Versione stabile presente. Il bytecode contiene la correzione [6c7fe2c5](https://github.com/androidx/androidx/commit/6c7fe2c599c86cf1fe5bb451d7358c4873dcd322) per [543076354](https://issuetracker.google.com/issues/543076354). |
| [Indice NuGet](https://api.nuget.org/v3-flatcontainer/xamarin.androidx.core/index.json) e [ricerca con prerelease](https://azuresearch-usnc.nuget.org/query?q=packageid:Xamarin.AndroidX.Core&prerelease=true&semVerLevel=2.0.0) | 67 versioni nell'indice. Massimo 1.19.1, pacchetto verificato Microsoft/Xamarin. L'AAR del binding più recente contiene ancora gli stub. L'URL diretto del pacchetto 1.20.0 restituisce HTTP 404. |
| Ripristino su copie separate di v1.7.0 | Release originale ripristinata. Con la sola aggiunta di `<PackageReference Include="Xamarin.AndroidX.Core" Version="1.20.0" />` nel progetto Android, NuGet.org risponde `NU1102`, versione più vicina 1.19.1. Nessuna modifica applicata alla soluzione consegnata. |
| Compatibilità preliminare | MinSdk 24 e minCompileSdk 37 dell'AAR 1.20.0 sono coerenti con Stratum 1.7.0, `net11.0-android37.0`. La compatibilità del futuro binding .NET, delle dipendenze e della build ottimizzata resta aperta. |

**Blocco concreto.** Non risulta disponibile sul feed pubblico un binding ufficiale contenente il ripristino. La correzione mediante solo aggiornamento NuGet non è oggi compilabile. Non si può dichiarare sufficiente un futuro aggiornamento in base al solo numero di versione.

## Percorso consigliato ai manutentori

1. Appena disponibile, selezionare un binding ufficiale con l'AAR corretto e provare il solo aggiornamento del grafo NuGet, senza sostituire classi. Verificare in `project.assets.json` Core, Core.Core.Ktx, le dipendenze transitive e l'assenza di downgrade. Confrontare l'AAR effettivamente incluso con Google Maven.
2. Compilare la variante Release distribuita con R8 attivo. Verificare la delega al framework e i quattro callback di `androidx.core.hardware.fingerprint.FingerprintManagerCompat$Api23Impl$1` nel DEX, tenendo conto della mappa di ottimizzazione. Una direttiva `-dontwarn` da sola non conserva i metodi. Il [precedente AndroidX per SDK 37](https://github.com/androidx/androidx/commit/320b625464b69c1c67581657427f0fc717729a9b) riguarda **androidx.biometric.internal**, una classe diversa. Se il problema persiste, documentarlo ai manutentori con una riproduzione separata.
3. Ripetere la [matrice di collaudo](TEST_REPORT.md) su infrastruttura di laboratorio, incluse API 24–27 e 28, casi negativi e invalidazione della chiave. Mantenere `BIOMETRIC_STRONG`, il confronto con successo, `CryptoObject` e la chiave per operazione. Evitare di accettare `UNKNOWN` come successo.

Il passaggio alla produzione richiede riscontri sul pacchetto ufficiale e sull'artefatto finale. L'esperimento dimostra la causa e consente di ripetere il confronto. Non viene proposto come dipendenza permanente.
