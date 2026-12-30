# Chi controlla il controllore: due difetti nel controllo automatico di una dimostrazione

30 dicembre 2026 · [English summary](README.md)

Alcune dimostrazioni matematiche sono ormai così lunghe che nessuno riesce a rileggerle, e le controlla il computer. Ho guardato da vicino i programmi che ne controllano una, pubblicata da Anthropic nell’agosto 2026, e ho trovato due difetti:

1. uno dei controllori è una versione vecchia, che approva anche dimostrazioni sbagliate;
2. lo script per ripetere il controllo sul proprio computer si blocca.

La dimostrazione, per quanto ho visto, resta valida. Il problema sta negli strumenti che la controllano.

## Perché far controllare una dimostrazione al computer

Una dimostrazione è una catena di passaggi, e ogni passaggio deve seguire da quelli prima. Di solito la rileggono altri matematici. Funziona con una quantità di pagine modesta; con centomila righe ragionevolmente no.

Per questi casi esiste Lean, un linguaggio in cui i passaggi si scrivono in modo così preciso che un programma può verificarli uno per uno. Questa è una dimostrazione completa:

```
theorem esempio : 2 + 2 = 4 := rfl
```

La parte prima di `:=` è l’affermazione, quella dopo è la prova (`rfl` vuol dire «fai il conto, i due lati sono uguali»). Se al posto di 4 scrivo 5, Lean la rifiuta.

La questione è diventata concreta con l’intelligenza artificiale, che produce dimostrazioni enormi. Quella dell’ipotesi di Riemann, annunciata il 20 novembre 2026 e trovata con Claude, occupa [circa 17 milioni di righe](https://www.math.uwaterloo.ca/~mrubinst/alpoge_claude_grh/). Se ci fidiamo di risultati così, ci stiamo fidando dei programmi che li controllano. Ed è qui che bisogna essere, più che mai, disposti ad un pensiero critico; la prima cosa che ho imparato dal corso di Software testing, senza scomodare Dijkstra, è che non ci sono certezze nell'ambito della correttezza dei software.

## Il caso: zeta23

zeta23 è il nome di una di queste dimostrazioni, circa 102.000 righe di Lean. Riguarda la funzione zeta di Riemann, una formula legata a come sono distribuiti i numeri primi. La funzione vale zero in infiniti punti, e l’ipotesi di Riemann dice che tutti quelli che contano stanno su una stessa retta. zeta23 dimostra una cosa più modesta: su quella retta ce ne stanno più di due terzi.

Per capire i due difetti la matematica non serve. Conta solo come viene controllata.

## Come funziona il controllo

È come un esame corretto da due professori che non si parlano: si passa solo se dicono di sì entrambi. Se uno si distrae, l’altro dovrebbe accorgersene.

![Schema: la dimostrazione passa dal coordinatore, dal passacarte e dai due controllori. I difetti stanno nel passacarte e nel secondo controllore](schema.png)

I due controllori fanno lo stesso lavoro, ma li hanno scritti persone diverse: è difficile che contengano lo stesso errore.

## Primo difetto: un controllore è vecchio

Il secondo controllore si chiama nanoda. Come ogni programma ha avuto errori, che i suoi autori hanno corretto con versioni nuove. zeta23 però usa ancora quella del 4 marzo 2026: è come un antivirus che nessuno aggiorna da mesi.

Per vedere se conta qualcosa ho fatto una prova semplice. Esiste una [raccolta pubblica di file](https://github.com/leanprover/lean-kernel-arena/tree/df9e3c72f95ce3c13b226d4839d717681f586987) creata per mettere in difficoltà questi programmi. Ne ho presi 19 che contengono errori: un buon controllore deve bocciarli tutti.

| Versione di nanoda | Bocciati | Approvati per errore |
| --- | --- | --- |
| 4 marzo 2026, usata da zeta23 | 15 | 4 |
| 7 novembre 2026 | 19 | 0 |

Tre dei 4 file approvati «dimostrano» la frase più sbagliata possibile, che in Lean si chiama `False` (falso). È il caso peggiore, perché dal falso si può ricavare qualsiasi cosa, anche che 2 + 2 fa 5. Questa è la risposta della versione vecchia a uno dei tre:

```
theorem inconsistent : False := _

Checked 4 declarations with no errors
```

Cioè: ho controllato la dimostrazione del falso e non ho trovato errori.

Gli errori di nanoda erano già noti e corretti (uno, per esempio, [il 24 agosto](https://github.com/ammkrn/nanoda_lib/commit/8a327a18c3a1401d6ccc1d64053b1397861136e8)). Io ho verificato che la copia vecchia è ancora in uso. Il repository di zeta23 contiene sei progetti: quattro usano la versione di marzo, compreso uno aggiunto a fine novembre, e due quella nuova. Per rimediare basta aggiornare la versione anche negli altri quattro.

## Secondo difetto: il controllo fatto a casa si blocca

Chiunque dovrebbe poter ripetere il controllo da solo, senza fidarsi di Anthropic. Le [istruzioni di zeta23](https://github.com/anthropics/formal-math/blob/main/zeta23/README.md) indicano uno script da lanciare, ma uno dei suoi pezzi non funziona più.

Nello schema c’è un passacarte: riceve i comandi dal coordinatore, ci aggiunge un segno di separazione (due trattini, `--`) e li inoltra. Il 30 luglio 2026 il coordinatore ha iniziato a [mettere quel segno da solo](https://github.com/leanprover/comparator/commit/9badaf4). Il passacarte non è stato avvisato: trova un segno che non si aspetta e respinge tutto.

```
error: unrecognized Landrun option --; update scripts/landrun-wrapper.sh
```

La parte che mi ha colpito di più è un’altra. Il passacarte ha un test automatico, scritto per accorgersi proprio di problemi come questo, e il test dice che va tutto bene. Il test usa come esempio i comandi vecchi, senza i due trattini. È come provare una serratura con la chiave di prima: si apre, ma le chiavi in circolazione sono cambiate.

C’è una conferma indipendente. Il passacarte è copiato da un [progetto modello](https://github.com/PalomarRegistry/PalomarTemplate), che aveva lo stesso difetto e l’ha [corretto il 21 settembre](https://github.com/PalomarRegistry/PalomarTemplate/commit/d06eea17a234d0936798a78fa23f8a69e80374a7). La copia in zeta23 è rimasta com’era, e per sistemarla basta riportarci la stessa modifica.

Il controllo ufficiale, quello che gira sui server di GitHub, non passa da questo file e quindi non ha il problema.

## Cosa significa e cosa no

- Il teorema non è in discussione. Non ho trovato errori nella dimostrazione, e il difetto riguarda solo uno dei due controllori.
- Non è un modo per imbrogliare il sistema. I 4 file sono costruiti a mano o aggirando Lean, e nel percorso normale non dovrebbero comparire. Il difetto toglie però una parte della protezione che il secondo controllore doveva dare.
- L’ipotesi di Riemann è un’altra dimostrazione. Uno dei controlli indipendenti ha usato [la versione nuova di nanoda](https://mrubinst.github.io/grh-lean-verification/), quindi questo difetto non la tocca.
- Ho provato i due pezzi separatamente. Il controllo completo di zeta23 richiede ore e molta memoria, e non l’ho eseguito.
- Il progetto è pubblicato come «non mantenuto»: gli autori lo lasciano online senza promettere aggiornamenti.

Quello che mi porto via vale anche fuori dalla matematica. Un controllo automatico invecchia come il programma che controlla, e un test verde dice poco se gli esempi che usa non corrispondono più alla realtà.

## Come rifare le prove

Servono Linux, git, un compilatore C e [Rust](https://rustup.rs); Lean non serve. Dalla cartella di questo repository:

```bash
bash run.sh
```

Lo script scarica le versioni esatte dei programmi, ripete le due prove e confronta i risultati con quelli nella cartella `expected/`. Occupa circa 100 MB, più circa 600 MB per Rust se non c'è già. Gli screenshot delle mie prove sono in `screenshots/`.


