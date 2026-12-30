class AnswerMailJob < ApplicationJob
  queue_as :default

  def perform(message)
    request = message.request
    customer = request.user
    base_url = ENV["PUBLIC_URL"].to_s.chomp("/")
    link = base_url.present? ? "#{base_url}/requests/#{request.id}" : "/requests/#{request.id}"

    email = OutboundEmail.create!(
      request: request,
      message: message,
      to: customer.email,
      subject: "New answer on request ##{request.id}: #{request.subject}",
      body: <<~BODY,
        Hi #{customer.first_name},

        The Fernway support team has answered your request "#{request.subject}":

        #{message.body}

        Read the full conversation and reply at #{link}

        Fernway Support
      BODY
      status: "sent"
    )

    Rails.logger.info("Outbox mail ##{email.id} to #{email.to}: #{email.subject}")
  end
end
