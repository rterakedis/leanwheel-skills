# ClientApp — Epics

## Epic 1 — Clients
**Goal:** A freelancer keeps a short, current client list.

### Story 1.1 — Remove a client
**Satisfies:** FR-4 | **Enables:** UJ-1

As a freelancer, I can remove a client I no longer work with, from the client detail page.
- Given a client, when I choose Remove and confirm, then the client is no longer in the client list.

Decided for this story:
- Removal asks for confirmation first.
- Surface: `ClientDetail.tsx`, which already exists.
