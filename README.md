# FishTrack

Flutter + Node/Express + Prisma + Postgres (Docker).

## Uruchomienie
1. Baza: `docker compose up -d`
2. Backend: `cd backend && npm install && npm run prisma:migrate && npm run dev` (domyślnie \\\\\\\\\\\\\\\\\\\\\\\`http://localhost:3001`)
3. Front: `flutter pub get` i `flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3001` (Android) lub `http://localhost:3001` (iOS/macOS).

## Uruchomienie na telefonie (lokalnie)
Telefon nie widzi Twojego `localhost`, więc **API musi wskazywać IP Twojego Maca w sieci Wi‑Fi**.

1) Sprawdź IP Maca w tej samej sieci co telefon (np. `192.168.0.X`).
2) Upewnij się, że backend działa na porcie `3001` i słucha na `0.0.0.0` (domyślnie jest OK).
3) Odpal Fluttera z `API_BASE_URL`:
- Android (fizyczny): `flutter run --dart-define=API_BASE_URL=http://192.168.0.X:3001`
- iOS (fizyczny): `flutter run --dart-define=API_BASE_URL=http://192.168.0.X:3001`

### iOS: build do instalacji
- Podłącz iPhone kablem, odblokuj ekran, zaakceptuj „Trust this computer”.
- Otwórz `ios/Runner.xcworkspace` w Xcode → ustaw `Team` i `Bundle Identifier`.
- Build/run z Xcode lub z CLI: `flutter run -d <deviceId> --dart-define=API_BASE_URL=http://192.168.0.X:3001`

## Konfiguracja
- Backend: `backend/src/appConfig.ts` – XP, limity lajków/raportów, page size feedu, max gatunków/dzień.
- Front: `lib/utils/app_config.dart` – te same progi dla logiki UI.
- API URL: zmieniaj przez `--dart-define=API_BASE_URL=...`.

## Funkcje MVP (obecnie)
- Mapa OSM + kontury wód (BDOT/OSM) tylko dla „Twoich miejscówek” dodanych przez wyszukiwarkę (+ na mapie).
- Połów: start wg GPS, dodawanie ryb (foto wymagane), share do feedu/statystyk, bonusy XP z configu.
- Historia połowów, FishDex (kontury vs odblokowane).
- Feed reels (krajowy/lokalny 50 km) z paginacją, like/komentarze/raporty, ukrywanie po progu zgłoszeń.
- Home: pogoda (mock), warunki tygodniowe, top posty + sekcja „Twoje miejscówki” (prognoza per miejscówka).

## BDOT10k (GUGiK) – kontury wód
Mapa ma warstwę „Kontury” (polygony/linie) ładowaną dynamicznie (`/api/waters/geom`) + wyszukiwarkę nazw (`/api/waters/names`). Dane importujesz do tabeli `HydroFeature`.

1. Migracje: `cd backend && npm run prisma:migrate`
2. Import Mazowieckie (pliki są już w repo): `cd backend && npm run import:bdot:mazowieckie`
   - Jeśli robiłeś `prisma migrate reset`, to musisz odpalić import ponownie (bo `HydroFeature` się wyczyści).

Opcje importu:
- `--idProp` / `--nameProp` – lista nazw pól właściwości, z których ma być brany identyfikator/nazwa (np. `--idProp GML_ID,IDENTYFIKATOR`).
- `--lowEpsilon` / `--highEpsilon` – siła uproszczenia geometrii (domyślnie ~200m i ~40m).

## TODO (skrót)
- Paging w UI dla sesji/spot photos, miniatury vs full-size, lepsze empty/error states, rate-limit komunikaty.
