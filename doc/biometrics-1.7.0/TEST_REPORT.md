# Rapporto di collaudo · Stratum 1.7.0

## A/B storico sul Sony

Il rapporto tecnico identifica un Xperia XZ Premium con Android 9 stock, un'app di laboratorio separata, una password impostata e dati sintetici. Descrive A come controllo e B come aggiornamento della stessa app con la medesima diagnostica e il backport. Sono stati esaminati entrambi i log e il rapporto. La revisione non ha utilizzato il telefono.

| Fase | Eventi dei log esaminati, senza metadati personali | Osservazione del rapporto originario |
|---|---|---|
| A · Impostazioni | Due letture ravvicinate nello stesso processo, entrambe con `strong=-1` e protezione attiva. | Interruttore disabilitato. |
| B · Impostazioni e attivazione | Una lettura `strong=0` con protezione attiva. Una inizializzazione del cifrario e un completamento della cifratura autenticata. | Attivazione riuscita. |
| B · Primo gruppo di sblocco | In un processo diverso, `strong=0`, una inizializzazione del cifrario e un completamento della decifratura autenticata. | Dopo arresto e riapertura, sblocco con impronta e voce sintetica presente. |
| B · Secondo gruppo di sblocco | In un ulteriore processo, `strong=0`, due inizializzazioni del cifrario e un solo completamento della decifratura autenticata. | Il rapporto descrive anche annullamento senza apertura, password errata respinta e password corretta accettata. Non è possibile associare questi eventi manuali a righe precise. |

**Lettura prudente.** Due righe in A non equivalgono a due prove indipendenti. I dieci eventi in B documentano tre risposte di disponibilità positive, una cifratura completata e due decifrature completate su tre inizializzazioni. Una inizializzazione rimane senza esito esplicito. Non la si classifica come annullamento, insuccesso o terzo sblocco. Né il codice 0 né il completamento crittografico provano da soli l'apertura del database. I file non includono identificatori verificabili degli APK.

## Verifiche indipendenti eseguite

Ambiente Linux x64, .NET SDK 11.0.101, workload Android 37.2.31, SDK 37.0, Build Tools 37.0.0, R8 9.5.26, Temurin 21.0.13.1, CPython 3.12.14 e zlib 1.3.2. Copie di lavoro separate. Nessuna installazione di app.

| Verifica | Esito e significato |
|---|---|
| Ripristino v1.6.2 e v1.7.0, confronto con gli APK GitHub firmati | Il cambio di Core 1.17.0 → 1.19.1 con Biometric 1.1.0 invariato trova riscontro sia nel grafo sia negli artefatti. DEX coerente con −1 su API 28. |
| `dotnet test Stratum.Test/Stratum.Test.csproj -c Release -p:NuGetAudit=false` | 350 superati, 0 falliti, 0 saltati. Suite .NET della base Stratum. Non esercita il sensore o il Keystore Android. L'audit NuGet generalizzato non fa parte di questa prova. |
| `git apply --check --whitespace=error` e generazione ripetuta | Patch applicabile al commit v1.7.0. AAR identico al digest del rapporto. Il diff `javap -p -c` rigenerato coincide integralmente. Sostituire ciascun ingresso con 1.19.0 causa un rifiuto prima della scrittura. |
| Confronto indipendente delle classi | 6/6 corrispondono alla release 1.20.0 e alla ricompilazione del commit. Altri contenuti invariati, vedi [registro](EVIDENCE.md). |
| Controllo MSBuild isolato | Il target sostituisce un solo AAR per Stratum.Droid, in import normale e design-time. Nessun intervento su Stratum.Droid.Shared o in assenza del parametro. Zero o due corrispondenze causano errore. Verificato anche il JAR effettivamente importato nella build sperimentale. |
| Nuova [prova JVM](experiment/check-jvm.sh) | 34 asserzioni sulla base inerte, 39 sul backport e 39 sulla 1.20.0, tutte soddisfatte. La base supera le aspettative di controllo proprio perché manifesta il difetto. |
| Sola dipendenza ufficiale 1.20.0 | Ripristino bloccato da NU1102. Vedi [valutazione NuGet](UPSTREAM_REPORT.md). |

La nuova prova JVM simula 16 combinazioni di feature, servizio, hardware e registrazione. Verifica le due sonde, la mancata chiamata senza servizio e la presenza o assenza della delega attesa. Per i due JAR funzionanti verifica anche identità del cifrario, segnale di cancellazione, handler, flag e inoltro di aiuto, fallimento ed errore senza alcun successo. I servizi simulati restano nella directory del test host. Il cifrario è solo un riferimento, senza chiave né operazioni reali. Con il classpath minimo `javac` segnala due avvisi sull'annotazione `RestrictTo.Scope`. Il rapporto originario menziona 20 controlli JVM diversi, di cui non è stato fornito il programma.

## Prova Release e limite di R8

Il primo tentativo con `dotnet build` e override globale di `RuntimeIdentifiers` si è fermato con MSB3030 in Stratum.Core. La build è riuscita usando `dotnet publish -c Release -r android-arm64 -p:AndroidPackageFormats=apk -p:NuGetAudit=false` in copie isolate. Il parametro del backport è stato fornito solo alla copia con la patch originale. Sono state completate tre build locali, tutte con minSdk 24, target 37 e librerie arm64-v8a e x86_64. Per ciascuna, `apksigner` conferma la firma locale v3 sul profilo API 28. Il DEX estratto coincide con l'uscita R8. Sono build di revisione prive della strumentazione storica, distinte dagli APK usati sul Sony e dai pacchetti distribuiti.

- Il controllo senza patch conserva la risposta interna 12 nel ramo esaminato. SHA-256 del DEX locale `4caed9d260bf8b30b948067b44255527a2af0fae25c4816fbb41d5ced6375e8a`.
- Nel DEX della copia con la patch originale si ritrovano le invocazioni di `isHardwareDetected`, `hasEnrolledFingerprints` e `authenticate`. Nella classe **`androidx.core.hardware.fingerprint.FingerprintManagerCompat$Api23Impl$1`** resta il solo costruttore. Mancano `onAuthenticationError`, `onAuthenticationHelp`, `onAuthenticationFailed` e `onAuthenticationSucceeded`. La mappa conferma l'assenza degli override. Controllare soltanto la classe `$AuthenticationCallback` o la chiamata `authenticate` sarebbe insufficiente.
- Una ricostruzione distinta, con gli stessi contenuti Java, aggancio MSBuild separato e la direttiva `-dontwarn android.hardware.fingerprint.FingerprintManager**` della 1.20.0, genera lo stesso DEX. SHA-256 locale comune `0d0b3d5ffa742efe3c6d8d0010cbe983862b34ae16c7abeb60fadfe5e136eb27`. La direttiva sopprime avvisi, senza mantenere i metodi. L'SDK 37 usato da R8 non espone più `FingerprintManager` in android.jar.
- Due prove R8 ridotte con i bytecode originali di Core 1.20.0 hanno dato 0/4 metodi conservati con le regole del pacchetto e 4/4 aggiungendo la sola regola diagnostica seguente.

```proguard
-keepclassmembers class androidx.core.hardware.fingerprint.FingerprintManagerCompat$Api23Impl$1 { <methods>; }
```

La controprova sul progetto completo ha riutilizzato gli input R8 della build con la patch, aggiungendo questa regola e separando le uscite. Il DEX ottenuto (SHA-256 `d619de4fac094a297a1ddcec9c80ec0b49fa31c374e27dabfe3b64ad1e98ee66`) e la relativa mappa conservano tutti e quattro i metodi. La regola non è stata inserita nel progetto né nella patch ricevuta. Il problema è distinto dal controllo di disponibilità su Sony e riguarda il ritorno degli eventi sul percorso legacy, usato soprattutto su API 24–27. La perdita degli override non produce un riconoscimento artificiale. L'impatto su hardware reale rimane da misurare.

## Verifiche residue per i manutentori

| Ambito | Criterio di accettazione |
|---|---|
| Binding ufficiale | Ripristino senza downgrade, AAR corretto, build Release e DEX con deleghe e callback funzionanti su tutte le varianti distribuite. |
| API 24–27, 28, 29 e 30+ in laboratorio | Verificare attivazione, riapertura dopo arresto, apertura effettiva del database e presenza di un dato sintetico. Coprire percorso legacy, prompt di sistema e rami specifici di API 29. |
| Casi negativi | Servizio o sensore assente, nessuna impronta, impronta non riconosciuta, blocco temporaneo, annullamento e password errata non devono aprire il database. Confermare il recupero con la password corretta. |
| Keystore e persistenza | Verificare invalidazione dopo variazione dell'enrollment, gestione della chiave assente, nuova attivazione ed esiti SQLCipher. Controllare l'aggiornamento con preferenza già attiva e dopo la sua eventuale cancellazione. |
| Provenienza | Ripetere la verifica di revoca dei certificati in un ambiente con accesso ai relativi servizi. Per future prove conservare identificativi delle build e degli strumenti senza dati personali. |

Gli APK Play e di laboratorio originali, le loro firme e la strumentazione identica tra A e B sono descritti nel rapporto precedente. Non sono stati verificati direttamente in questa revisione. Le attività residue riguardano il laboratorio di rilascio, senza richieste al proprietario del Sony.
