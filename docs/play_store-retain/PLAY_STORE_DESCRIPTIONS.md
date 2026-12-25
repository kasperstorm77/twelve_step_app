# Store texts

The text of both store pages. Release notes are in [`release.md`](../../release.md), pictures and publishing in [deployment.md](../deployment.md#store-pages).

- A tool has the name the app shows, `app_*_name` in [localizations.dart](../../lib/shared/localizations.dart).
- The name is "12 Steps App" in English and "12 Trins App" in Danish, in both stores and in the text, with nothing added. No text names the fellowship ([ADR-0009](../decisions/ADR-0009-one-name-and-no-fellowship.md)).
- Both stores have the same description, the same tools in the same order and the same pictures. The short fields hold the words people search for, such as step work and "trinarbejde", and no word twice across Apple's name, subtitle and keywords.
- Limits in characters. Play: title 30, short description 80, full description 4000. App Store: name 30, subtitle 30, keywords 100 bytes (æ, ø and å take two), promotional text 170, description 4000.

[`store-listing.py`](../../scripts/lib/store-listing.py) reads the headings and code blocks for both publishing scripts; keep their form. The number in a heading is the text's length.

## Both stores

### Privacy policy address
```
https://storm-ish.dk/twelve-steps/privacy.html
```
Google Play has it in Play Console, Policy and programs, App content; no script can set it there.

## Google Play

### Title (en-GB) — 12
```
12 Steps App
```

### Short description (en-GB) — 73
```
Step work journal for sobriety: 4th step inventory, amends and gratitude.
```

### Full description (en-GB)
```
12 Steps App is a private journal for step work in twelve step recovery: 4th
step inventory, 8th step amends, morning and evening rituals, and a gratitude
journal. It is free, has no ads and works offline.

It is for anyone sober, or getting sober, who works the 12 steps with a
sponsor, whatever the addiction. One person in recovery wrote it for his own
step work and shares it in case it helps yours.

THE TOOLS
• 4th Step Inventory — a fearless moral inventory of resentments, fears, harms
  and sexual harms, using the familiar five-column structure and reusable
  "I Am" identities.
• 8th Step Amends — everyone harmed, sorted Yes / No / Maybe on a
  drag-and-drop board, with amends notes and a done flag.
• Morning Ritual — build your own morning of meditation and prayer from timers
  and readings, then run it step by step with an alarm at the end of each timer.
• Evening Ritual — a daily 10th step inventory with the usual questions, plus a
  self-versus-others focus slider.
• Gratitude — a gratitude journal for every day: towards whom, and for what.
• Agnosticism — surrender and correction: the barrier, the fear underneath
  it, and the corrective truth, on a paper you flip between the two sides.
• Notifications — daily or weekday reminders for any of it.

FREE AND PRIVATE
• Completely free. No ads, no subscriptions, no in-app purchases.
• Offline first. Your data lives on your device and the app works fully
  without an account.
• Optional Google Drive backup writes only to the app's own private folder —
  it cannot see the rest of your Drive. Nothing you write is sent there until
  you sign in with Google, which turns the backup on. You can turn it off
  again.
• No tracking, no analytics, no data sharing.
• Export and import your data as JSON whenever you like.
• English and Danish.

IMPORTANT
• This is an UNOFFICIAL, independent tool. It is not affiliated with,
  endorsed by, or approved by any twelve step fellowship or its service
  organisation.
• It was written by one person in recovery as a personal project.
• Follow your sponsor's guidance for step work. This supplements the
  traditional methods; it does not replace them.

I built this because pen and paper never stuck for me. If you prefer a
digital tool, it might help. It will stay free — recovery tools should be
available to everyone.

Your sponsor is your best guide. This is just a notebook. The real work
happens between you, your higher power and your sponsor.
```

### Title (da-DK) — 12
```
12 Trins App
```

### Short description (da-DK) — 75
```
Dagbog til trinarbejdet: 4. trins opgørelse, godtgørelse og taknemmelighed.
```

### Full description (da-DK)
```
12 Trins App er en privat dagbog til trinarbejdet i et tolvtrinsprogram: 4.
trins opgørelse, 8. trins godtgørelse, morgenritual, aftenritual og
taknemmelighedsdagbog. Den er gratis, har ingen reklamer og virker offline.

Den er til dig, der er ædru eller på vej til det og arbejder med de 12 trin
sammen med en sponsor, uanset hvilken afhængighed det gælder. Én person i
bedring har skrevet den til sit eget trinarbejde og deler den, hvis den kan
hjælpe dit.

VÆRKTØJERNE
• 4. trins liste — en frygtløs moralsk opgørelse over vrede, frygt, skade og
  seksuel skade med den velkendte femdelte struktur og genbrugelige "Jeg
  Er"-identiteter.
• 8. trins liste — alle vi har gjort fortræd, fordelt på Ja / Nej / Måske på
  en træk-og-slip-tavle med noter og et felt for udført godtgørelse.
• Morgenritual — sæt din egen morgenstund med meditation og bøn sammen af
  tidtagere og læsninger, og kør den trin for trin med en alarm, når hver
  tidtager slutter.
• Aftenritual — den daglige 10. trins opgørelse med de sædvanlige spørgsmål og
  en skala for fokus på dig selv kontra andre.
• Taknemmelighed — en taknemmelighedsdagbog til hver dag: over for hvem og for
  hvad.
• Agnosticisme — overgivelse og korrektion: barrieren, frygten under den og
  den korrigerende sandhed på et papir, du vender mellem de to sider.
• Notifikationer — påmindelser til det hele, hver dag eller på valgte
  ugedage.

GRATIS OG PRIVAT
• Helt gratis. Ingen reklamer, abonnementer eller køb i appen.
• Offline først. Dine data ligger på din enhed, og appen virker fuldt ud uden
  en konto.
• Du kan vælge en sikkerhedskopi i Google Drive. Den ligger i appens egen
  private mappe, og appen kan ikke se resten af dit Drive. Intet af det, du
  skriver, sendes dertil, medmindre du logger ind med Google, og når du logger
  ind, slås sikkerhedskopien til. Du kan slå den fra igen.
• Ingen sporing, ingen analyse, ingen deling af data.
• Eksportér og importér dine data som JSON, når du vil.
• Dansk og engelsk.

VIGTIGT
• Dette er et UOFFICIELT og uafhængigt værktøj. Det er ikke forbundet med
  eller godkendt af noget tolvtrinsfællesskab eller dets serviceorganisation.
• Det er skrevet af én person i bedring som et personligt projekt.
• Følg din sponsors vejledning i trinarbejdet. Dette supplerer de
  traditionelle metoder — det erstatter dem ikke.

Jeg lavede den, fordi papir og blyant aldrig fungerede for mig. Foretrækker du
et digitalt værktøj, kan den måske hjælpe. Den forbliver gratis — værktøjer
til bedring bør være tilgængelige for alle.

Din sponsor er din bedste vejleder. Dette er bare en notesbog. Det virkelige
arbejde sker mellem dig, din højere magt og din sponsor.
```

## App Store

The primary language is `da`; `en-GB` stands beside it.

### Name (en-GB) — 12
```
12 Steps App
```
### Name (da) — 12
```
12 Trins App
```

### Subtitle (en-GB) — 28
```
Step work & recovery journal
```
### Subtitle (da) — 26
```
Trinarbejde og ædruelighed
```

### Keywords (en-GB) — 100
```
sober,sobriety,sponsor,inventory,4th,fourth,8th,10th,amends,gratitude,prayer,meditation,twelve,daily
```
### Keywords (da) — 93
```
ædru,bedring,sponsor,trin,4.,tolv,opgørelse,godtgørelse,taknemmelighed,dagbog,bøn,afhængighed
```

### Description
The full description of Google Play in the same language.

### Promotional text (en-GB) — 151
```
Six private tools for twelve step recovery, plus reminders. No ads, no account
needed, fully offline, with an optional backup to your own Google Drive.
```
### Promotional text (da) — 152
```
Seks private værktøjer til trinarbejdet plus påmindelser. Ingen reklamer, ingen
konto, virker offline, valgfri sikkerhedskopi til dit eget Google Drive.
```
