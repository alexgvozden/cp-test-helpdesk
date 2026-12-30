require "active_support/core_ext/integer/time"

Rails.application.configure do
  # Code is not reloaded between requests.
  config.enable_reloading = false

  # Eager load code on boot for better performance and memory savings.
  config.eager_load = true

  # Full error reports are disabled.
  config.consider_all_requests_local = false

  # Turn on fragment caching in view templates.
  config.action_controller.perform_caching = true
  config.cache_store = :memory_store

  # Serve assets and public files from the app itself.
  config.public_file_server.enabled = true
  config.public_file_server.headers = { "cache-control" => "public, max-age=#{1.year.to_i}" }

  # Store uploaded files on the local disk volume.
  config.active_storage.service = :local

  # The app runs behind an https proxy, but also answers plain http health checks.
  # Forwarded scheme and host are handled by ForwardedHeaders.
  config.assume_ssl = false
  config.force_ssl = false

  # Log to STDOUT with the current request id as a default log tag.
  config.log_tags = [ :request_id ]
  config.logger   = ActiveSupport::TaggedLogging.logger(STDOUT)

  config.log_level = ENV.fetch("RAILS_LOG_LEVEL", "info")

  # Prevent health checks from clogging up the logs.
  config.silence_healthcheck_path = "/up"

  # Don't log any deprecations.
  config.active_support.report_deprecations = false

  # Background jobs run through Solid Queue on the same database.
  config.active_job.queue_adapter = :solid_queue

  config.action_mailer.raise_delivery_errors = false
  config.action_mailer.default_url_options = { host: "localhost" }

  config.i18n.fallbacks = true

  # Do not dump schema after migrations.
  config.active_record.dump_schema_after_migration = false

  # Only use :id for inspections in production.
  config.active_record.attributes_for_inspect = [ :id ]

  # Any host name is accepted; the app sits behind the proxy.
  config.hosts.clear
end
