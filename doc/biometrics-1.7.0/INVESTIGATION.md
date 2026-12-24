# Stratum 1.7.0 · Indagine sulla disponibilità biometrica

Revisione del 24 dicembre 2026 · [Esito finale](FINAL_REPORT.md) · [Registro delle prove](EVIDENCE.md)

## Domanda e conclusione

Perché su un Sony Xperia XZ Premium con Android 9 stock, impronta registrata e database protetto, Stratum non offre più lo sblocco biometrico? Il problema si manifesta **prima del prompt**. Il controllo di disponibilità usa una combinazione incompatibile di AndroidX Biometric 1.1.0 e Core 1.19.1. Il percorso è riproducibile nel codice e nel DEX della release GitHub. I log del dispositivo riportano esattamente il cambio di stato previsto dal ripristino delle classi Core.

## Come si arriva a −1 su API 28

1. [SettingsActivity](https://github.com/stratumauth/app/blob/86c4e7c520ce30a21fa2887f1ae484442f06225d/Stratum.Droid/src/Activity/SettingsActivity.cs#L244-L255) richiede una password impostata e il successo di `CanUseBiometrics()` (righe 291–295). [UnlockBottomSheet](https://github.com/stratumauth/app/blob/86c4e7c520ce30a21fa2887f1ae484442f06225d/Stratum.Droid/src/Interface/Fragment/UnlockBottomSheet.cs#L89-L115) esegue lo stesso controllo se la preferenza è attiva. Entrambi chiedono solo `BIOMETRIC_STRONG` e accettano solo `BIOMETRIC_SUCCESS` (0).
2. In [Biometric 1.1.0](https://dl.google.com/dl/android/maven2/androidx/biometric/biometric/1.1.0/biometric-1.1.0-sources.jar), `BiometricManager.java` 359–400 e 472–504, API 28 con feature impronta passa da `canAuthenticateWithFingerprintOrUnknownBiometric()`. Con blocco sicuro, il controllo dell'impronta deve riuscire per poter confermare la disponibilità.
3. Il [cambiamento introdotto in Core 1.18.0](https://github.com/androidx/androidx/commit/3b9b92b8ed713c1a76e8366ee416d3048147db03) ha reso inerte la classe deprecata `androidx.core.hardware.fingerprint.FingerprintManagerCompat`. Nella 1.19.1 `isHardwareDetected()` e `hasEnrolledFingerprints()` restituiscono sempre falso. I due overload di `authenticate()` terminano senza delegare. Biometric 1.1.0 usa ancora questa classe.
4. Nel caso in esame il primo falso interrompe il controllo prima della verifica delle impronte registrate. Il risultato interno è `BIOMETRIC_ERROR_NO_HARDWARE` (12). Il ramo con blocco sicuro lo converte in `BIOMETRIC_STATUS_UNKNOWN` (−1) perché su API 28 non può escludere altri sensori. Senza la feature impronta si può ottenere direttamente 12. Il log A contiene **−1**.
5. Stratum rifiuta lo stato incerto. L'interruttore rimane disabilitato e allo sblocco viene proposta la password. Se la preferenza era attiva, [aprire le impostazioni](https://github.com/stratumauth/app/blob/86c4e7c520ce30a21fa2887f1ae484442f06225d/Stratum.Droid/src/Activity/SettingsActivity.cs#L114-L120) può anche cancellare chiave, IV e copia cifrata del percorso biometrico e disattivare la preferenza. Dopo una correzione potrebbe servire riattivarla. Questo effetto potenziale è dedotto dal codice.

## Riscontro e ipotesi alternative

| Ipotesi | Riscontro |
|---|---|
| Manca la password | In A e B il log delle impostazioni indica protezione attiva. |
| Stratum ha cambiato il requisito di forza | Confrontando [v1.6.2 e v1.7.0](https://github.com/stratumauth/app/compare/v1.6.2...v1.7.0), le guardie e l'uso del cifrario nei prompt restano equivalenti. Cambia anche la gestione dell'invalidazione della chiave, a valle del controllo. |
| Guasto del sensore o del Keystore | Il ramo difettoso è sufficiente a spiegare il sintomo prima dell'accesso al cifrario. In B il rapporto e i log descrivono il completamento delle operazioni. Non si può escludere ogni condizione specifica del dispositivo. |
| R8 ha introdotto da solo il difetto di disponibilità | Gli stub sono già nel sorgente e nel JAR pubblicato prima di R8. Nel DEX ottimizzato la logica negativa rimane. Il rischio R8 per i callback legacy è distinto e discusso nel [collaudo](TEST_REPORT.md). |
| Tutte le segnalazioni simili hanno la stessa causa | La versione e il sintomo da soli sono insufficienti. Occorrono livello API e percorso effettivamente seguito. |

## Cosa cambia nella prova

Il [commit AndroidX](https://github.com/androidx/androidx/commit/6c7fe2c599c86cf1fe5bb451d7358c4873dcd322) cita il [bug 543076354](https://issuetracker.google.com/issues/543076354) e ripristina la delega a `FingerprintManager`. La patch ricevuta trapianta le sei classi compilate di Core 1.20.0 nella base 1.19.1. La disponibilità dipende di nuovo dalla feature, dal servizio, dal sensore e dalle impronte registrate. In B il risultato è 0. L'ammissione al prompt resta distinta dal riconoscimento e dall'uso autorizzato della chiave.

Per API 28 con feature presente, `BiometricFragment.java` 995–1029, `DeviceUtils.java` 43–52 e le risorse di Biometric 1.1.0 fanno prevedere sul Sony il prompt di sistema. La lista di compatibilità per operazioni crittografiche contiene Samsung e nessun prefisso modello. L'A/B Sony corrobora il ripristino della verifica preliminare. Non dimostra che `FingerprintManagerCompat.authenticate()` sia stato eseguito. Su API 24–27 il ramo legacy è centrale. API 29 ha un percorso condizionale e API 30+ usa le API più recenti del framework.
