class ForwardedHeaders
  def initialize(app)
    @app = app
  end

  def call(env)
    proto = env["HTTP_X_FORWARDED_PROTO"].to_s.split(",").first&.strip&.downcase
    env["rack.url_scheme"] = proto if %w[http https].include?(proto)

    host = env["HTTP_X_FORWARDED_HOST"].to_s.split(",").first&.strip
    env["HTTP_HOST"] = host if host.present?

    @app.call(env)
  end
end
