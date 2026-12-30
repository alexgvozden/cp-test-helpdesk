# Fernway Support

The support desk for Fernway Office Services, a small company that rents office printers and coffee machines. Customers sign in to report faults, attach photos or PDFs, follow the conversation and reopen a request. The Fernway team filters and searches requests (Postgres full text), adds internal notes, assigns work, changes status, uses saved answers, views customer pages, an overview and the outbox of answer mails. Public help articles are searchable without signing in.

Built with Rails 8, Ruby 3.4, Hotwire, Propshaft and importmap, Active Storage on disk, and Solid Queue on the same Postgres 17 database.

## Run locally

```sh
docker run -d --name site-cp-test-helpdesk-db -e POSTGRES_PASSWORD=postgres -p 5432:5432 postgres:17
export DATABASE_URL=postgres://postgres:postgres@localhost:5432/fernway_support_production
export SECRET_KEY=dev-secret-key
bundle install
bin/rails db:prepare db:seed
bin/rails server          # http://localhost:3000
bin/jobs                  # Solid Queue worker (previews, answer mails, hourly late marking)
```

## Deploy

Build the image (`docker build --build-arg RELEASE=<commit> -t fernway-support .`) and run it with a Postgres 17 database, a writable `/data` volume for uploads, and the settings `DATABASE_URL`, `SECRET_KEY`, optional `PORT` (default 8080) and `PUBLIC_URL`. The container applies migrations and seeds an empty database on start. Run `/app/worker` from the same image for background work. Pushes to `main` publish the image to `ghcr.io/alexgvozden/cp-test-helpdesk`; pull requests run the tests in `.github/workflows/site.yml`.

## Sample sign-ins

Sample passwords come from `SEED_PASSWORD` (default `letmein-please`).

- Team: `sam.okafor@fernway.example`
- Customer: `hannah.patel@brambleco.example`
