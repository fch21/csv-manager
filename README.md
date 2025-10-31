# CSV Manager - Full-Stack Application

A complete CSV management system with upload processing, multi-currency support, and real-time progress tracking.

## Live Demo & Video

**Live Application:**
- Frontend: https://csv-manager-7f9v4eh5d-fernandos-projects-16ecc33b.vercel.app/
- Backend API: https://csv-manager-api.onrender.com

**Video Walkthrough:** https://drive.google.com/file/d/1TkDafbwUmigRHbFx-5OnP7UWR7mONXrP/view?usp=sharing

> Note: Free tier services may take ~30 seconds to wake up on first access.

---

## Tech Stack

**Backend:** NestJS (TypeScript), SQLite, TypeORM  
**Frontend:** Flutter Web, Provider  
**Deployment:** Render (backend), Vercel (frontend)

---

## Quick Setup

### Prerequisites
- Node.js 18+
- Flutter 3.7+

### Automated Setup (Recommended)

**macOS/Linux:**
```bash
./setup.sh
```

**Windows:**
```bash
setup.bat
```

The script installs dependencies and launches both services automatically.

**Access:** Frontend at http://localhost:8080, Backend at http://localhost:3000

### Manual Setup

**Backend:**
```bash
cd backend
npm install
npm run start:dev
```

**Frontend (separate terminal):**
```bash
cd frontend
flutter pub get
flutter run -d chrome --web-port=8080
```

---

## Features Implemented

### Backend

**CSV Processing**
- Streaming upload (supports 200k+ rows)
- Real-time progress tracking
- Data validation and sanitization (XSS/SQL injection protection)
- Batch inserts for performance
- Non-blocking asynchronous processing

**Multi-Currency Support**
- Fetches exchange rates at upload time
- Stores rates for 6 currencies (USD, EUR, GBP, JPY, BRL, CAD)
- 24-hour in-memory cache with fallback

**Products API**
- Full CRUD operations
- Filtering (name, price range, expiration date)
- Sorting (name, price, expiration)
- Pagination
- CSV export with currency selection

**Key Endpoints:**
- `POST /api/uploads` - Upload CSV file
- `GET /api/products` - List products with filters/sorting
- `GET /api/products/:id` - Get single product
- `PATCH /api/products/:id` - Update product
- `DELETE /api/products/:id` - Delete product
- `GET /api/products/export/csv` - Export to CSV
- `GET /api/products/analytics/dashboard` - Dashboard metrics

### Frontend

**Dashboard**
- Key metrics (total products, uploads, average price)
- Sample data loader
- Quick actions

**Upload Experience**
- Two-phase progress indicator (upload + processing)
- Real-time progress updates via polling
- File validation

**Products Table**
- Interactive filtering and sorting
- Multi-currency selector
- Pagination
- Edit/delete with confirmation
- CSV export

---

## Technical Decisions

### Why NestJS?
Modular architecture with TypeScript provides type safety, dependency injection, and decorator-based validation - perfect for scalable APIs.

### Why SQLite?
Zero configuration, portable, and excellent performance for up to 1M+ rows. Perfect for demonstration and initial deployment. Would migrate to PostgreSQL for production.

### Why Streaming?
Processing CSV files line-by-line keeps memory usage low and supports files of any size. Combined with batch inserts for optimal performance.

### Why Flutter Web?
Single codebase ready for web and mobile. Material Design 3, hot reload for fast development, and Provider for clean state management.

### Exchange Rates Storage
Storing rates at upload time ensures consistent pricing even if exchange rates change later. In-memory cache (24h TTL) reduces external API calls.

---

## How to Test

### Quick Test with Sample Data
1. Open the application
2. Click "Try Sample Data" (loads 1000 products)
3. Watch real-time progress
4. Explore the dashboard and products table

### Manual CSV Upload
1. Click "Upload CSV File"
2. Select the `data.csv` file (or your own)
3. Monitor the two-phase progress bar
4. Browse products after completion

### Test Features
- **Filtering:** Search by name, set price ranges
- **Sorting:** Click column headers
- **Currency:** Switch between USD, EUR, GBP, JPY, BRL, CAD
- **CRUD:** Edit or delete any product
- **Export:** Download filtered products as CSV

---

## Architecture Overview

```
csv_manager/
├── backend/                  # NestJS API
│   ├── src/modules/
│   │   ├── products/         # CRUD, filtering, export
│   │   ├── uploads/          # CSV processing
│   │   └── exchange-rates/   # Currency API integration
│   └── uploads/              # Temporary CSV storage
├── frontend/                 # Flutter Web
│   └── lib/
│       ├── models/           # Data models
│       ├── services/         # API client
│       ├── providers/        # State management
│       └── screens/          # UI screens
└── data.csv                  # Sample file (1000 products)
```

**Database Schema:**
- `products` (id, name, price, expiration_date, upload_id, created_at)
- `uploads` (id, filename, status, total_rows, processed_rows, ...)
- `exchange_rates` (id, currency_code, rate, upload_id, created_at)

---

## Performance

**Local Environment:**
- ~10,000 rows/second
- Memory efficient (streaming)
- Batch inserts (500 records at a time)

**Production (Free Tier):**
- ~500 rows/second (CPU/RAM limited)
- Would improve significantly on paid tier

**Scalability:**
- Database indexes on key fields
- Optimized queries with TypeORM query builder
- Ready to scale to millions of rows with PostgreSQL

---

## Future Improvements

**Infrastructure:**
- Migrate to PostgreSQL for better concurrency
- Redis for distributed caching
- Bull Queue for job processing
- WebSocket for true real-time updates (no polling)

**Features:**
- JWT authentication and RBAC
- Bulk operations (delete/edit multiple products)
- Advanced analytics
- Email notifications
- Duplicate detection

**DevOps:**
- CI/CD pipeline
- Automated tests (unit, integration, E2E)
- Monitoring and logging
- Performance profiling

---

## Error Handling

The application handles:
- Invalid CSV format
- File size limits (50MB max)
- Missing or malformed data
- Network failures (with retry logic)
- Database errors
- XSS and SQL injection attempts

---

## Notes

- No external dependencies for exchange rates (uses public API)
- SQLite file is portable (can be copied/backed up)
- Ready for mobile deployment (Flutter codebase)

---

**Developed by Fernando Chalita**  
Flatirons Development - Technical Assessment  
Stack: NestJS + Flutter + SQLite
