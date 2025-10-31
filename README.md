# CSV Manager - Full-Stack Application

Complete CSV management system with upload, asynchronous processing, and product visualization with automatic currency conversion.

## 🌐 Live Demo

> **Note:** Free tier services may take ~30 seconds to wake up on first access.

- **Frontend (Vercel):** `https://your-project.vercel.app` _(update after deployment)_
- **Backend (Render):** `https://your-api.onrender.com` _(update after deployment)_

## 🚀 Tech Stack

### Backend
- **NestJS** (TypeScript) - Structured and scalable Node.js framework
- **SQLite** - Lightweight and efficient database (zero configuration)
- **TypeORM** - Database ORM
- **CSV Parser** - CSV file streaming
- **In-memory Cache** - For exchange rates (24h)
- **Multer** - File upload

### Frontend
- **Flutter Web** - Cross-platform framework (mobile-ready)
- **Provider** - State management
- **HTTP** - REST requests
- **Data Table 2** - Responsive tables

### Why SQLite?
To facilitate **initial setup** and **demonstration**, I chose SQLite:
- ✅ **Zero configuration** - works immediately
- ✅ **Portable** - single file, easy backup
- ✅ **Performance** - excellent for 200k+ rows
- ✅ **Pragmatic** - focus on functionality
- ✅ **Simplicity** - clean and straightforward project

## 📁 Project Structure (Monorepo)

```
csv_manager/
├── backend/              # NestJS API
│   ├── src/
│   │   ├── modules/
│   │   │   ├── products/     # Products CRUD
│   │   │   ├── uploads/      # Upload and CSV processing
│   │   │   └── exchange-rates/  # Exchange API integration
│   │   └── config/       # Database configuration
│   └── uploads/          # Temporary CSV files
├── frontend/             # Flutter App
│   └── lib/
│       ├── models/       # Product, Upload
│       ├── services/     # ApiService
│       ├── providers/    # State management
│       ├── screens/      # Upload and Products
│       └── config/       # API config
├── data.csv             # Sample CSV file
└── README.md
```

## ⚡ Quick Setup

### Prerequisites
- Node.js 18+ and npm
- Flutter 3.7+
- Git

### 🚀 Automated Setup & Launch (Recommended)

**macOS / Linux:**
```bash
./setup.sh
```

**Windows:**
```bash
setup.bat
```

That's it! The script will:
- ✅ Verify all requirements (Node.js, Flutter)
- ✅ Install all dependencies (backend + frontend)
- ✅ Start both services automatically
- ✅ Open the application in your browser

**Access:**
- 📱 Frontend: http://localhost:8080
- 🔧 Backend API: http://localhost:3000

---

### 🛠️ Manual Setup (Alternative)

If you prefer manual control:

**1. Backend (NestJS)**
```bash
cd backend
npm install
npm run start:dev
```

**2. Frontend (Flutter) - In another terminal**
```bash
cd frontend
flutter pub get
flutter run -d chrome --web-port=8080
```

### 📝 Managing Services

**View Logs:**
```bash
# Backend logs
tail -f backend.log

# Frontend logs
tail -f frontend.log
```

**Stop Services:**
- Press `Ctrl+C` in the terminal where setup script is running
- Or manually: `pkill -f "npm run start:dev"` and `pkill -f "flutter run"`

## 🎯 Implemented Features

### Backend

✅ **CSV Upload & Processing**
- Format and size validation (max 50MB)
- Support for files with 200k+ rows
- Non-blocking asynchronous processing
- Line-by-line streaming (low memory consumption)
- Robust data validation with XSS/SQL injection sanitization
- Batch insert of 1000 records
- Progress tracking

✅ **Products API (Full CRUD)**
- **GET** /api/products - List with pagination, filters, and sorting
- **GET** /api/products/:id - Get single product
- **PATCH** /api/products/:id - Update product
- **DELETE** /api/products/:id - Delete product
- **GET** /api/products/export/csv - Export to CSV
- **GET** /api/products/analytics/dashboard - Dashboard metrics
- Filters: name, price (min/max), expiration date
- Sorting: name, price, expiration_date (ASC/DESC)
- Automatic conversion to 6 currencies (USD, EUR, GBP, JPY, BRL, CAD)

✅ **Exchange API Integration**
- 24-hour in-memory cache
- Fallback to previous rates on failure
- 6 supported currencies

✅ **Scalability and Performance**
- Database indexes (name, price, expiration_date, upload_id)
- File streaming for large files
- Optimized bulk inserts
- SQLite optimized for up to 1M+ rows

### Frontend

✅ **Dashboard**
- Clean, modern design with 3 metric cards
- Total Products, Total Uploads, Average Price
- Quick Actions (Upload CSV, View Products)
- Dark mode toggle
- Sample data loader
- Clear all data option
- Loading skeletons

✅ **Upload Screen**
- File picker with validation (.csv files)
- Selected file preview
- Animated progress bar during processing
- Clear visual feedback (processing, success, error)
- Automatic navigation after completion

✅ **Products Screen (CRUD Complete)**
- Responsive table with Data Table 2
- Interactive filters (name, price range)
- Column sorting (click header)
- Pagination with navigation
- Currency selector (USD, EUR, GBP, JPY, BRL, CAD)
- **Edit button** - Modal dialog to edit product details
- **Delete button** - Confirmation dialog before deletion
- **Export button** - Export filtered products to CSV in any currency
- Automatic monetary value formatting
- Loading states and error handling
- Real-time updates after edit/delete

## 📊 Architecture and Technical Decisions

### Backend

**1. NestJS + TypeScript**
- Modular and scalable architecture
- Type safety throughout the code
- Decorators for validation and documentation
- Native dependency injection

**2. Asynchronous Processing**
- Upload doesn't block the application
- Background processing
- Progress tracking
- Robust error handling

**3. CSV Streaming**
- Processes line by line without loading everything into memory
- Supports files of any size
- Optimized performance

**4. Validation and Sanitization**
- Required field validation
- HTML tag sanitization
- SQL injection protection
- Robust date and price parsing

**5. In-memory Cache**
- Exchange rates valid for 24h
- Reduces external API calls
- Automatic fallback
- Zero external dependencies

**6. SQLite Database**
- Zero configuration, works immediately
- Indexes for fast queries
- TypeORM with automatic migrations
- Perfect for demonstration and development

### Frontend

**1. Flutter Web**
- Single codebase for web and mobile
- Native performance
- Material Design 3
- Hot reload for rapid development

**2. Provider for State**
- Logic and UI separation
- Automatic reactivity
- Easy maintenance

**3. Clean Architecture**
- Models, Services, Providers, Screens
- Separation of concerns
- Testable code

## 🔌 API Endpoints

### Uploads

**POST** `/api/uploads`
- CSV file upload
- Body: `multipart/form-data` with `file` field
- Response: `{ uploadId, status, filename, totalRows }`

**GET** `/api/uploads/:id`
- Processing status
- Response: `{ id, filename, status, totalRows, processedRows, failedRows, ... }`

**GET** `/api/uploads`
- List all uploads
- Response: `[{ id, filename, status, ... }]`

### Products

**GET** `/api/products`
- List products with filters
- Query params:
  - `name` (string)
  - `minPrice`, `maxPrice` (number)
  - `expirationFrom`, `expirationTo` (date)
  - `sortBy` (name|price|expiration_date)
  - `sortOrder` (asc|desc)
  - `page`, `limit` (number)
- Response: `{ data: [products], meta: { total, page, limit, totalPages } }`

**GET** `/api/products/:id`
- Product details
- Response: `{ id, name, price, expiration_date, conversions: {...} }`

**PATCH** `/api/products/:id`
- Update product
- Body: `{ name?, price?, expiration_date? }`
- Response: Updated product object

**DELETE** `/api/products/:id`
- Delete product
- Response: `{ success: true, message: 'Product deleted successfully' }`

**GET** `/api/products/export/csv`
- Export products to CSV
- Query params: same as list + `currency` (USD|EUR|GBP|JPY|BRL|CAD)
- Response: CSV file download

**GET** `/api/products/analytics/dashboard`
- Dashboard analytics
- Response: `{ totalProducts, totalUploads, averagePrice, productsExpiringSoon, uploadHistory, priceDistribution }`

## 🧪 How to Test

### 1. Quick Start with Sample Data

1. Access http://localhost:8080 (Dashboard)
2. If no data exists, click **"Use Sample Data"**
3. Wait ~3 seconds for processing
4. Dashboard will show metrics automatically

### 2. CSV Upload

1. Click **"Upload CSV File"** on Dashboard
2. Select a CSV file from your device
3. Watch the progress bar in real-time
4. View success message
5. Navigate to Products screen

### 3. View & Filter Products

1. On Products screen, click filter icon
2. Type a product name (e.g., "Cheese")
3. Set price range (min/max)
4. Click "Apply"
5. Click column headers to sort
6. Navigate between pages with pagination

### 4. Currency Conversion

1. Select currency dropdown (USD, EUR, GBP, JPY, BRL, CAD)
2. Prices update automatically
3. Formatting adapts to selected currency

### 5. Edit Product

1. In Products table, click **Edit** icon (pencil)
2. Modify name, price, or expiration date
3. Click "Save"
4. See updated product in table

### 6. Delete Product

1. Click **Delete** icon (trash) on any product
2. Confirm deletion in dialog
3. Product is removed from list

### 7. Export to CSV

1. Apply any filters you want
2. Click **Export** icon in header
3. Select currency for export
4. Click "Export"
5. CSV file downloads automatically

### 8. Clear All Data

1. In Dashboard, click menu (⋮)
2. Select "Clear All Data"
3. Confirm action
4. All data is removed

## 🐛 Error Handling

The system handles various error scenarios:

### CSV
- ✅ File is not CSV
- ✅ File too large (> 50MB)
- ✅ Rows with missing fields
- ✅ Invalid prices
- ✅ Malformed dates
- ✅ XSS/SQL injection attempts

### API
- ✅ Exchange API failure (uses fallback)
- ✅ Request timeouts
- ✅ Invalid data (validation with class-validator)
- ✅ Database errors

### Frontend
- ✅ Backend connection failure
- ✅ Invalid file
- ✅ Loading and error states
- ✅ User-friendly messages

## 🚀 Future Improvements

### Infrastructure
- [ ] **PostgreSQL** for production database (more robust than SQLite)
- [ ] **Redis** for distributed cache
- [ ] **Bull Queue** for distributed processing
- [ ] WebSocket for real-time progress (instead of polling)
- [ ] HTTP response compression

### Performance
- [ ] Frontend product cache
- [ ] Lazy loading with table virtualization

### Features
- [ ] Authentication and authorization (JWT)
- [ ] Multi-tenancy (multiple companies)
- [ ] Complete upload history
- [ ] Report download (CSV/Excel export)
- [ ] Email notifications
- [ ] Webhooks for integration
- [ ] Analytics dashboard
- [ ] Custom business validations
- [ ] Duplicate detection
- [ ] Frontend dark mode

### DevOps
- [ ] CI/CD with GitHub Actions
- [ ] Automated deployment (AWS/GCP/Azure)
- [ ] Monitoring and logging (Datadog, Sentry)
- [ ] Automatic migrations
- [ ] Automated E2E tests
- [ ] Load testing

### Mobile
- [ ] Android and iOS builds
- [ ] Push notifications
- [ ] Offline-first with sync

## 🏗️ Data Structures

### Product
```typescript
{
  id: UUID
  name: string
  price: decimal(10,2)
  expiration_date: date
  upload_id: UUID
  created_at: timestamp
}
```

### Upload
```typescript
{
  id: UUID
  filename: string
  status: 'processing' | 'completed' | 'failed'
  total_rows: int
  processed_rows: int
  failed_rows: int
  error_message: string?
  created_at: timestamp
  updated_at: timestamp
}
```

### ExchangeRate
```typescript
{
  id: UUID
  currency_code: string(3)
  rate: decimal(10,6)
  upload_id: UUID
  created_at: timestamp
}
```

## 📝 Developed by

Fernando Chalita - Technical test for Flatirons Development

**Stack:** NestJS + Flutter Web + SQLite + In-memory Cache
**Development time:** ~20 hours
**Lines of code:** ~3000+

---

## 📄 License

This project was developed exclusively for the Flatirons Development selection process.

