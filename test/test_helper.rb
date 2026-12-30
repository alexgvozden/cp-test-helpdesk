ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"
require "zlib"

BCrypt::Engine.cost = BCrypt::Engine::MIN_COST

module ActiveSupport
  class TestCase
    parallelize(workers: 1)

    def create_company(name: "Bramble & Co")
      Company.create!(name: name, phone: "01632 960101")
    end

    def create_team_member(name: "Sam Okafor", email: "sam@fernway.example")
      User.create!(
        name: name, email: email, role: "team",
        password: "test-password-123", password_confirmation: "test-password-123"
      )
    end

    def create_customer(company:, name: "Hannah Patel", email: "hannah@brambleco.example")
      User.create!(
        name: name, email: email, role: "customer", company: company,
        password: "test-password-123", password_confirmation: "test-password-123"
      )
    end

    def create_machine(company:, kind: "printer", model: "Canon i-SENSYS X C1530", serial: "FW-0001-UK", location: "Print room")
      Machine.create!(company: company, kind: kind, model: model, serial: serial, location: location)
    end

    def create_request(company:, machine:, user:, subject: "Paper jam on tray 2", body: "It jams every time.", assignee: nil,
                       status: "open", awaiting_since: Time.current, answered_at: nil, late_at: nil, created_at: Time.current)
      request = Request.create!(
        company: company, machine: machine, user: user, assignee: assignee,
        subject: subject, body: body, created_at: created_at, updated_at: created_at
      )
      request.update_columns(
        status: status, awaiting_since: awaiting_since, answered_at: answered_at, late_at: late_at
      )
      request
    end

    def png_bytes(width: 40, height: 30)
      raw = String.new(encoding: Encoding::BINARY)
      height.times { raw << "\x00".b << ("\xC8\xE0\xD4".b * width) }
      chunk = ->(type, data) { [ data.bytesize ].pack("N") + type + data + [ Zlib.crc32(type + data) ].pack("N") }
      "\x89PNG\r\n\x1a\n".b +
        chunk.call("IHDR".b, [ width, height, 8, 2, 0, 0, 0 ].pack("NNCCCCC")) +
        chunk.call("IDAT".b, Zlib::Deflate.deflate(raw)) +
        chunk.call("IEND".b, "".b)
    end

    def upload_png(filename: "photo.png")
      file = Tempfile.new([ "upload", ".png" ])
      file.binmode
      file.write(png_bytes)
      file.rewind
      @tempfiles ||= []
      @tempfiles << file
      Rack::Test::UploadedFile.new(file.path, "image/png", true, original_filename: filename)
    end

    def upload_text(filename: "notes.txt")
      file = Tempfile.new([ "upload", ".txt" ])
      file.write("just some notes")
      file.rewind
      @tempfiles ||= []
      @tempfiles << file
      Rack::Test::UploadedFile.new(file.path, "text/plain", true, original_filename: filename)
    end
  end
end

class ActionDispatch::IntegrationTest
  def sign_in_as(user, password: "test-password-123")
    post sign_in_path, params: { email: user.email, password: password }
    assert_response :redirect
  end
end
