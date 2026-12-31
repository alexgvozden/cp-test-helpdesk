# Changelog

## [Unreleased]

### Added

- Preferred visit time on new requests, shown on the customer and team request pages.
- Similar open requests badge on the team request queue.
- Assignee names on the customer page's recent requests list.
- Copy summary button on the team request page.
- Machine and empty-state illustrations moved to `public/illustrations`, with a refreshed printer drawing.

### Fixed

- Copy summary on requests with no assignee now copies the details and shows confirmation.
- Customer pages no longer error when a recent request has no one assigned yet.

## [0.1.0] - 2026-12-31

### Added

- Customer sign-in, request list, new request with up to four pictures or PDFs, conversation, reply and reopen.
- Team overview, request queue with filters and full-text search, request page with internal notes, assignment, status, saved answers, customer pages and outbox.
- Public searchable help articles.
- Solid Queue worker: picture previews, answer mails recorded in the outbox, hourly late marking after two working days.
- Docker image, start-up migrations and seeding, GitHub Actions workflow and sample data.
