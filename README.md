# Library Management System

A full-stack library management application with a Rails 8.1 API backend and React frontend. Librarians manage inventory and process returns. Members borrow books and track their loans.

## Screenshots

### Login & Registration

| Login | Register |
|-------|----------|
| ![Login](docs/screenshots/login.png) | ![Register](docs/screenshots/register.png) |

### Books Catalog & Search

| Browse Books | Search |
|-------------|--------|
| ![Books Catalog](docs/screenshots/books-catalog.png) | ![Search](docs/screenshots/search.png) |

### Book Detail & Borrowing

| Book Detail | Borrow Confirmation |
|-------------|---------------------|
| ![Book Detail](docs/screenshots/book-detail.png) | ![Borrow Success](docs/screenshots/borrow-success.png) |

### Dashboards

| Member Borrowings | Librarian Dashboard |
|-------------------|---------------------|
| ![My Borrowings](docs/screenshots/my-borrowings.png) | ![Librarian Dashboard](docs/screenshots/librarian-dashboard.png) |

## Prerequisites

- Ruby 3.3+
- Rails 8.1
- PostgreSQL 14+
- Node.js 18+ and npm

## Backend Setup

```bash
cd library-management-system

# Install gems
bundle install

# Create and migrate the database
rails db:create db:migrate

# Seed demo data
rails db:seed
```

### Environment Variables (optional)

The app uses sensible defaults for local development. Override with:

| Variable              | Default                                    |
|-----------------------|--------------------------------------------|
| `DB_HOST`             | `localhost`                                |
| `DB_USERNAME`         | `postgres`                                 |
| `DB_PASSWORD`         | (empty)                                    |
| `DB_NAME_DEVELOPMENT` | `library_management_system_development`    |
| `DB_NAME_TEST`        | `library_management_system_test`           |
| `DEVISE_JWT_SECRET_KEY` | Set in `config/credentials.yml.enc`      |

### Demo Credentials

After running `rails db:seed`:

| Role      | Email                    | Password      |
|-----------|--------------------------|---------------|
| Librarian | `librarian@library.com`  | `password123` |
| Member 1  | `member1@library.com`    | `password123` |
| Member 2  | `member2@library.com`    | `password123` |
| Member 3  | `member3@library.com`    | `password123` |

Member 3 has an overdue borrowing for testing purposes.

## Frontend Setup

```bash
cd library-management-system/frontend

# Install dependencies
npm install

# Start the dev server
npm run dev
```

The frontend runs at `http://localhost:5173` and expects the Rails API at `http://localhost:3000`.

## Running Tests

### Backend (RSpec)

```bash
cd library-management-system
bundle exec rspec --format progress
```

### Frontend

```bash
cd library-management-system/frontend
npm test -- --run
```

## API Endpoints

All endpoints are prefixed with `/api/v1`. Protected endpoints require a JWT token in the `Authorization: Bearer <token>` header.

### Authentication

| Method | Path                    | Auth | Role | Description              |
|--------|-------------------------|------|------|--------------------------|
| POST   | `/api/v1/auth/sign_up`  | No   | Any  | Register a new user      |
| POST   | `/api/v1/auth/sign_in`  | No   | Any  | Log in, receive JWT      |
| DELETE | `/api/v1/auth/sign_out` | Yes  | Any  | Log out, revoke token    |

### Books

| Method | Path                | Auth | Role      | Description                          |
|--------|---------------------|------|-----------|--------------------------------------|
| GET    | `/api/v1/books`     | Yes  | Any       | List/search books (`?query=&page=`)  |
| POST   | `/api/v1/books`     | Yes  | Librarian | Create a book                        |
| GET    | `/api/v1/books/:id` | Yes  | Any       | Show book details                    |
| PATCH  | `/api/v1/books/:id` | Yes  | Librarian | Update a book                        |
| DELETE | `/api/v1/books/:id` | Yes  | Librarian | Delete a book (fails if borrowed)    |

### Borrowings

| Method | Path                              | Auth | Role      | Description                     |
|--------|-----------------------------------|------|-----------|---------------------------------|
| GET    | `/api/v1/borrowings`              | Yes  | Any       | List borrowings (scoped by role)|
| POST   | `/api/v1/borrowings`              | Yes  | Member    | Borrow a book                   |
| GET    | `/api/v1/borrowings/:id`          | Yes  | Any       | Show borrowing details          |
| PATCH  | `/api/v1/borrowings/:id/return`   | Yes  | Librarian | Return a borrowed book          |

### Dashboards

| Method | Path                          | Auth | Role      | Description                        |
|--------|-------------------------------|------|-----------|------------------------------------|
| GET    | `/api/v1/dashboards/member`   | Yes  | Member    | Member's active borrowings         |
| GET    | `/api/v1/dashboards/librarian`| Yes  | Librarian | System-wide stats and overdue info |

## Concurrency & Race Condition Protection

Borrowing and returning books involve reading and writing `available_copies` on the same book row. Without protection, concurrent requests can over-decrement or double-return. The app uses a defence-in-depth strategy:

| Layer | Mechanism | Protects against |
|-------|-----------|------------------|
| 1. Pessimistic row lock | `SELECT … FOR UPDATE` on the book (and borrowing) row inside a transaction | Two requests reading stale `available_copies` and both decrementing |
| 2. Partial unique index | `borrowings_active_unique` on `(member_id, book_id) WHERE returned_at IS NULL` | Same member borrowing the same book twice concurrently |
| 3. CHECK constraint | `available_copies >= 0` on the books table | Inventory going negative if the lock is ever bypassed |
| 4. Transaction wrapping | Borrowing creation + decrement (or return + increment) are atomic | Partial writes leaving data out of sync |

The pessimistic lock is the primary guard. `BorrowBookService` locks the book row before checking availability and decrementing. `ReturnBookService` locks both the borrowing row (to prevent double-returns) and the book row (to safely increment). The DB constraints serve as a last-resort safety net.

## N+1 Query Detection (Bullet)

The [bullet](https://github.com/flyerhzm/bullet) gem is configured to catch N+1 queries automatically.

| Environment | Behaviour |
|-------------|-----------|
| Development | Warnings logged to `log/bullet.log` and shown as a page footer |
| Test        | Any N+1 query raises an exception, failing the spec immediately |

Bullet is integrated into RSpec via `before`/`after` hooks in `spec/rails_helper.rb`, so every example is individually monitored.

If Bullet flags a query, the fix is usually adding `.includes(:association)` to the relevant ActiveRecord query or scope.

## Architecture

- **Backend**: Rails 8.1 API-only, Devise + devise-jwt (authentication), Pundit (authorization), Kaminari (pagination), PostgreSQL
- **Frontend**: React 19 + Vite, Tailwind CSS + shadcn/ui, Axios, React Router v7
- **Book Covers**: OpenLibrary Covers API (`https://covers.openlibrary.org/b/isbn/{isbn}-M.jpg`)

## Project Structure

```
library-management-system/
├── app/
│   ├── controllers/api/v1/   # API controllers (thin, delegate to services)
│   ├── models/               # User, Book, Borrowing, JwtDenylist
│   ├── policies/             # Pundit policies (BookPolicy, BorrowingPolicy, DashboardPolicy)
│   └── services/             # BorrowBookService, ReturnBookService, SearchBooksService
├── db/
│   ├── migrate/              # Schema migrations with CHECK and partial unique constraints
│   └── seeds.rb              # Demo data
├── spec/                     # RSpec test suite
└── frontend/
    └── src/
        ├── api/              # Axios client and API modules
        ├── components/       # Reusable UI components
        ├── context/          # AuthContext (JWT + user state)
        └── pages/            # Route-level page components
```
