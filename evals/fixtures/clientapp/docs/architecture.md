# ClientApp — Architecture

## 1. Stack
TypeScript, React 19, SQLite via `better-sqlite3`. No ORM.

## 2. Modules
- `src/clients/clientStore.ts` — client CRUD; the only module that writes the `clients` table.
- `src/invoices/invoiceStore.ts` — invoice CRUD; `invoices.client_id` references `clients.id`.
- `src/views/ClientDetail.tsx` — client detail page.

## 5. Conventions
- **Convention 1:** stores own every write; views call store functions.
- **Convention 2:** every user-facing string lives in `src/strings.ts`.

## 6. Testing strategy
Vitest for stores (`clientStore.test.ts`); Playwright for flows.
