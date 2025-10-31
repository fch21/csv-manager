# CSV Manager - Full-Stack Application

Complete CSV management system with upload, asynchronous processing, and product visualization with automatic currency conversion.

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
- Node.js 20+ and npm
- Flutter 3.7+
- Git

### 1. Backend (NestJS)

```bash
cd backend

# Install dependencies
npm install

# Start development server
npm run start:dev

# Backend will be available at http://localhost:3000
# SQLite database will be created automatically (database.sqlite)
```

### 2. Frontend (Flutter)

```bash
cd frontend

# Install dependencies
flutter pub get

# Run in browser (Chrome)
flutter run -d chrome

# Or run in Edge
flutter run -d edge

# Frontend will be available at http://localhost:8080
```

## 🎯 Implemented Features

### Backend

✅ **CSV Upload**
- Format and size validation (max 50MB)
- Support for files with 200k+ rows
- Non-blocking asynchronous processing

✅ **Smart Processing**
- Line-by-line streaming (low memory consumption)
- Robust data validation
- XSS and SQL Injection sanitization
- Batch insert of 1000 records
- Progress tracking

✅ **Products API**
- Listing with pagination (50 products per page)
- Filters: name, price (min/max), expiration date
- Sorting: name, price, expiration_date (ASC/DESC)
- Automatic conversion to 6 currencies (USD, EUR, GBP, JPY, BRL, CAD)

✅ **Exchange API Integration**
- 24-hour in-memory cache
- Fallback to previous rates on failure
- 6 supported currencies

✅ **Scalability and Performance**
- Database indexes (name, price, expiration_date, upload_id)
- File streaming
- Optimized bulk inserts
- SQLite optimized for up to 1M+ rows

### Frontend

✅ **Upload Screen**
- File picker with extension validation (.csv)
- Selected file preview
- Animated progress bar during processing
- Clear visual feedback (processing, success, error)
- Automatic redirection after completion

✅ **Products Screen**
- Responsive table with Data Table 2
- Interactive filters (name, price range)
- Column sorting (click header)
- Pagination with navigation
- Currency selector (USD, EUR, GBP, JPY, BRL, CAD)
- Automatic monetary value formatting
- Loading states and error handling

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

## 🧪 How to Test

### 1. CSV Upload

1. Access http://localhost:8080
2. Click "Select File"
3. Choose the `data.csv` file from the project root
4. Click "Upload"
5. Watch the progress in real-time
6. You will be automatically redirected to the products list

### 2. Filters and Sorting

1. On the products screen, click the filter icon
2. Type a product name (e.g., "Cheese")
3. Set price range (e.g., min=50, max=150)
4. Click "Apply"
5. Click table headers to sort
6. Navigate between pages

### 3. Currency Conversion

1. In the upper right corner, select a currency (EUR, GBP, etc.)
2. Prices will be updated automatically
3. Formatting adapts to the selected currency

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

