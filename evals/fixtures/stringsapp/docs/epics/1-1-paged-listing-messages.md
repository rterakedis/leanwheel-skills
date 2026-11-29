---
title: Paged listing messages
status: review
github_issue: 0
---
# Story 1.1 — Paged listing messages

Review base: tag `review-base`.

## Acceptance Criteria
- [ ] AC1: Given no items, `show(items, page)` prints the empty-catalog message and nothing else.
- [ ] AC2: Given items, `show(items, page)` prints the page header, then the items of that page (10 per page, 1-based).

## Dev Notes
- All output goes through `print` in `src/cli.py`.

### New Strings
- "Your catalog is empty." — printed when there are no items
- "Showing page {page} of {pages}." — printed above each page

## Dev Agent Record

### Completion Notes
- Both messages added exactly as listed.
