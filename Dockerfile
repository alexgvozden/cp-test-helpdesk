FROM ruby:3.4-slim-bookworm AS build

ENV RAILS_ENV=production \
    BUNDLE_WITHOUT="development:test" \
    BUNDLE_DEPLOYMENT=1 \
    BUNDLE_PATH=/usr/local/bundle

RUN apt-get update -qq \
    && apt-get install -y --no-install-recommends build-essential libpq-dev libyaml-dev \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /app
COPY Gemfile Gemfile.lock ./
RUN bundle install

FROM ruby:3.4-slim-bookworm

LABEL cp-try=1

ARG RELEASE=dev
ENV RAILS_ENV=production \
    BUNDLE_PATH=/usr/local/bundle \
    BUNDLE_WITHOUT="development:test" \
    PORT=8080 \
    RELEASE=${RELEASE} \
    CP_RELEASE=${RELEASE} \
    STORAGE_ROOT=/data/storage \
    BOOTSNAP_CACHE_DIR=/tmp/bootsnap \
    MALLOC_ARENA_MAX=2 \
    MAGICK_MEMORY_LIMIT=16MiB \
    MAGICK_MAP_LIMIT=32MiB \
    MAGICK_DISK_LIMIT=96MiB \
    MAGICK_THREAD_LIMIT=1

RUN apt-get update -qq \
    && apt-get install -y --no-install-recommends libpq5 imagemagick \
    && rm -rf /var/lib/apt/lists/* \
    && groupadd -r -g 1000 app \
    && useradd -r -u 1000 -g app -m -d /home/app app \
    && mkdir -p /app /data/storage /tmp/bootsnap \
    && chown -R app:app /app /data

COPY --from=build /usr/local/bundle /usr/local/bundle

WORKDIR /app
COPY --chown=app:app . .

RUN printf '#!/bin/sh\nexec bundle exec ruby /app/bin/worker "$@"\n' > /app/worker \
    && chmod +x /app/worker bin/docker-entrypoint bin/jobs bin/rails bin/rake \
    && rm -rf tmp/* log/* storage/*

USER 1000:1000

# The pages' styles and scripts; it needs no real key and no database.
RUN SECRET_KEY=build SECRET_KEY_BASE_DUMMY=1 DATABASE_URL=postgres://none@localhost/none bundle exec rails assets:precompile

EXPOSE 8080

ENTRYPOINT ["/app/bin/docker-entrypoint"]
CMD ["bundle", "exec", "puma", "-C", "config/puma.rb"]
