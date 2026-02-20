# FishTrack Backend (Node.js + Express + Prisma + Postgres)

Minimalne REST API pod aplikację FishTrack: auth (JWT), użytkownik, łowiska + statystyki.

## Wymagania

- Node.js 20+
- Docker (dla PostgreSQL)

## Start (dev)

1) Postgres:

```bash
docker compose up -d db
```

2) Backend:

```bash
cd backend
cp .env.example .env
npm install
npm run prisma:migrate
npm run seed
npm run dev
```

API będzie na `http://localhost:3001`.

Jeśli chcesz tryb watch: `npm run dev:watch` (w niektórych środowiskach może być blokowany przez uprawnienia systemowe).

## Endpointy (na start)

- `GET /api/health`
- `POST /api/auth/register`
- `POST /api/auth/login`
- `POST /api/auth/refresh`
- `POST /api/auth/logout`
- `GET /api/me` (Bearer access token)
- `GET /api/spots`
- `GET /api/spots/:id` (z top fish/baits + zdjęcia z 2 dni)
- `POST /api/spots` (Bearer access token)
- `GET /api/waters` (bbox lub limit)
- `GET /api/waters/near?lat=..&lng=..&radiusKm=..`

## Demo użytkownik (seed)

- email: `demo@fishtrack.app`
- hasło: `password123`

## Import “wszystkich wód” (bez rzek)

To importuje z OpenStreetMap tylko `lake/pond/reservoir` i zapisuje do tabeli `WaterBody`.

```bash
cd backend
npm run prisma:migrate
npm run import:waters -- --bbox 49.0,14.0,54.9,24.2 --step 0.6 --delayMs 1500 --namedOnly true
```

Uwagi:
- To jest ciężka operacja i zależy od limitów Overpass (OSM). Lepiej odpalać partiami (`--maxCells`, mniejszy bbox).
