# Revisione di sicurezza · Stratum 1.7.0

**Esito circoscritto.** Nel codice esaminato e nella patch originale non emergono abbassamenti del requisito biometrico, esiti positivi sintetici o percorsi di sblocco aggiunti. L'identità delle sei classi è verificata prima di R8. La valutazione non certifica l'intera app, l'hardware del Sony o gli eseguibili storici di laboratorio.

## Catena dei controlli

Riferimenti al [sorgente v1.7.0](https://github.com/stratumauth/app/tree/86c4e7c520ce30a21fa2887f1ae484442f06225d/Stratum.Droid/src), con percorsi relativi a `Stratum.Droid/src`.

| Controllo | Verifica statica | Limite |
|---|---|---|
| Disponibilità e forza | `Activity/SettingsActivity.cs` 251–253, 291–295, 352–373 e `Interface/Fragment/UnlockBottomSheet.cs` 89–115, 187–206 richiedono `BiometricStrong` sia nel controllo sia nel prompt. Nessuna aggiunta di `BIOMETRIC_WEAK`, `DEVICE_CREDENTIAL` o accettazione di −1. | La risposta 0 autorizza a tentare il prompt. Non certifica la forza fisica del sensore. `SetConfirmationRequired(false)` è una preferenza di conferma dell'interfaccia. |
| Operazione crittografica | L'attivazione passa `CryptoObject(cipher)` per cifrare, lo sblocco per decifrare. I gestori `Succeeded` usano `result.CryptoObject.Cipher` con `Store` o `Fetch`. Si esegue `DoFinal` in entrambi i percorsi. | Le eccezioni nell'uso del risultato interrompono il percorso. I log non attestano l'identità di un oggetto a runtime. |
| Android Keystore | `Storage/BiometricStorage.cs` 34–65, 78–137, 161–165 e 189–192. AES/CBC/PKCS7, autenticazione obbligatoria per operazione, durata −1 su API 28, timeout 0 e tipo forte da API 30. Invalidazione al cambio di impronte richiesta da API 24. | Configurazione del codice verificata. Mancano attestazione hardware, verifica della chiave reale e prova del cambio di impronte. CBC non fornisce autenticità del messaggio come un modo AEAD. |
| Risultati e password | `Callback/AuthenticationCallback.cs` 17–34 inoltra errore, fallimento e successo separatamente. La password dell'app segue il flusso ordinario. `Activity/MainActivity.cs` 655–677, `DatabaseSession.cs` 23–35 e `Database.cs` 66–89, 154–161 acquisiscono la sessione e verificano la password per un database esistente e bloccato. | L'annullamento e le password errata/corretta sono riferiti nel rapporto originario. I log non documentano gli esiti SQLCipher. |

## Controllo delle classi e dei confini di fiducia

- `Api23Impl` verifica la feature e richiede il servizio di sistema. Con servizio assente i controlli sono negativi e il metodo di autenticazione può terminare senza callback. Nessun successo è prodotto in quel ramo.
- Gli overload trasferiscono il segnale di cancellazione e delegano ad Android. Il wrapper mantiene il cifrario o l'oggetto crittografico passato, poi usa quello restituito dal sistema. In `Api23Impl$1` solo il callback nativo di successo genera il corrispondente risultato AndroidX. Errore, aiuto e mancata corrispondenza seguono metodi distinti. Verifica sui bytecode originali e sostitutivi, con il limite di ottimizzazione descritto nel [rapporto di prova](TEST_REPORT.md).
- Il codice AndroidX che crea un oggetto di prova per la sonda di disponibilità di API 29 non sostituisce il cifrario fornito da Stratum su API 28. I due prompt esaminati passano un oggetto esplicito.
- La garanzia per operazione riguarda la chiave di `BiometricStorage`. Esiste già un'altra copia cifrata della password gestita da `SecureStorageWrapper.cs` 31–39, `Interface/Fragment/PasswordSetupBottomSheet.cs` 112–117 e `Storage/SecureStorage.cs` 154–186, con una chiave separata senza lo stesso vincolo biometrico. Il backport non cambia questo disegno. Non si deduce un vincolo biometrico esclusivo su tutte le copie.
- La patch verifica gli hash dei due AAR di ingresso. La destinazione MSBuild conta un solo AAR per nome e accetta un percorso esterno. **Verificare il digest dell'output prima della build** e lavorare in una directory privata e separata. Il [riproduttore](experiment/reproduce.sh) verifica anche gli altri contenuti. Le firme NuGet hanno dato avvisi di revoca non determinabile, riportati nel [registro](EVIDENCE.md).

## Riservatezza

Questo ramo pubblica la documentazione tecnica, i risultati aggregati, la patch e gli script di riproduzione. APK, AAR compilati, chiavi, credenziali, valori OTP, log grezzi e impronte degli allegati privati restano esclusi dal materiale aggiunto.
