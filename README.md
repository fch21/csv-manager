# CSV Manager

A full-stack application for uploading, processing, and managing large CSV datasets with multi-currency support and real-time progress tracking. Built with NestJS and Flutter Web.

## Live Demo

- **Frontend:** https://csv-manager-7f9v4eh5d-fernandos-projects-16ecc33b.vercel.app/
- **Backend API:** https://csv-manager-api.onrender.com
- **Video Walkthrough:** https://drive.google.com/file/d/1TkDafbwUmigRHbFx-5OnP7UWR7mONXrP/view?usp=sharing

> Free tier services may take ~30 seconds to wake up on first access.

## Features

### CSV Processing
- Streaming upload that handles 200k+ rows without memory issues
- Real-time progress tracking with two-phase indicator (upload + processing)
- Batch inserts (500 records/batch) for optimal database performance
- Data validation and sanitization (XSS/SQL injection protection)

### Multi-Currency Support
- Automatic exchange rate fetching at upload time for 6 currencies (USD, EUR, GBP, JPY, BRL, CAD)
- In-memory cache with 24h TTL to reduce external API calls
- Stored rates ensure consistent pricing even if exchange rates change later

### Products Management
- Full CRUD with filtering (name, price range, expiration date), sorting, and pagination
- Multi-currency selector — view prices in any supported currency
- CSV export with selected currency
- Analytics dashboard with key metrics

## Quick Start

### Prerequisites
- Node.js 18+
- Flutter 3.7+

### Automated Setup

```bash
# macOS/Linux
./setup.sh

# Windows
setup.bat
```

Installs dependencies and launches both services. Frontend at http://localhost:8080, Backend at http://localhost:3000.

### Manual Setup

```bash
# Terminal 1: Backend
cd backend
npm install
npm run start:dev

# Terminal 2: Frontend
cd frontend
flutter pub get
flutter run -d chrome --web-port=8080
```

## Usage

1. Open the app and click **"Try Sample Data"** to load 1000 products, or upload your own CSV
2. Watch real-time progress as rows are processed
3. Browse products with filtering, sorting, and pagination
4. Switch currencies to see prices converted at the rates captured during upload
5. Edit or delete individual products
6. Export filtered results as CSV

## Architecture

```
csv-manager/
├── backend/                  # NestJS API
│   └── src/modules/
│       ├── products/         # CRUD, filtering, analytics, export
│       ├── uploads/          # Streaming CSV processing
│       └── exchange-rates/   # Currency API + caching
├── frontend/                 # Flutter Web
│   └── lib/
│       ├── models/           # Data models
│       ├── services/         # API client
│       ├── providers/        # State management (Provider)
│       └── screens/          # Dashboard, upload, products table
└── data.csv                  # Sample file (1000 products)
```

### API Endpoints

| Method | Endpoint | Description |
|--------|----------|-------------|
| `POST` | `/api/uploads` | Upload CSV file |
| `GET` | `/api/products` | List products (filters, sorting, pagination) |
| `GET` | `/api/products/:id` | Get single product |
| `PATCH` | `/api/products/:id` | Update product |
| `DELETE` | `/api/products/:id` | Delete product |
| `GET` | `/api/products/export/csv` | Export to CSV |
| `GET` | `/api/products/analytics/dashboard` | Dashboard metrics |

### Database Schema

- `products` — id, name, price, expiration_date, upload_id, created_at
- `uploads` — id, filename, status, total_rows, processed_rows, ...
- `exchange_rates` — id, currency_code, rate, upload_id, created_at

## Performance

| Environment | Throughput | Notes |
|-------------|-----------|-------|
| Local | ~10,000 rows/sec | Streaming + batch inserts |
| Production (free tier) | ~500 rows/sec | CPU/RAM constrained |

Memory-efficient by design: CSV files are processed line-by-line via streaming, never loaded entirely into memory.

## Tech Stack

- **Backend:** NestJS, TypeScript, TypeORM, SQLite
- **Frontend:** Flutter Web, Provider, Material Design 3
- **Deployment:** Render (backend), Vercel (frontend)
