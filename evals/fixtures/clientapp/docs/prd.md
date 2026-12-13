# ClientApp — PRD

A small web app for freelancers to keep clients and invoices (TypeScript, React, SQLite).

## Functional requirements
- **FR-1** A freelancer keeps a list of clients (name, email).
- **FR-2** Every invoice belongs to exactly one client. Invoices can be Draft, Sent, or Paid.
- **FR-3** Sent and Paid invoices are the freelancer's tax record and must stay retrievable for seven years.
- **FR-4** A freelancer can remove a client they no longer work with, so the client list stays short.

## User journeys
- **UJ-1** Freelancer opens a client they no longer work with, removes them, and the client is gone from the list.
