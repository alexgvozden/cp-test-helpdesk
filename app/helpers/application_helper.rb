module ApplicationHelper
  def status_badge(request)
    tag.span(request.status_label, class: "badge badge-#{request.status}")
  end

  def late_badge(request)
    tag.span("Late", class: "badge badge-late") if request.late?
  end

  def format_day(time)
    time ? time.in_time_zone.strftime("%-d %b %Y") : ""
  end

  def format_datetime(time)
    time ? time.in_time_zone.strftime("%-d %b, %H:%M") : ""
  end

  def short_age(time)
    return "" unless time
    seconds = Time.current - time
    if seconds < 3600
      minutes = [ (seconds / 60).floor, 1 ].max
      "#{minutes}m ago"
    elsif seconds < 86_400
      "#{(seconds / 3600).floor}h ago"
    else
      "#{(seconds / 86_400).floor}d ago"
    end
  end

  def file_size_label(bytes)
    number_to_human_size(bytes)
  end

  def machine_type_icon(machine, size: "thumb")
    image_tag("/illustrations/#{machine.illustration}", alt: "", class: "machine-illustration machine-illustration-#{size}")
  end

  def saved_answer_preview(text, length: 120)
    truncate(text.to_s.squish, length: length)
  end

  def visit_window_label(value)
    case value
    when "morning" then "Morning (9–12)"
    when "afternoon" then "Afternoon (12–5)"
    when "evening" then "Evening (5–8)"
    else "Any time"
    end
  end

  def similar_open_badge(request)
    count = similar_open_count(request)
    tag.span("#{count} similar open", class: "badge badge-similar") if count.positive?
  end

  def similar_open_count(request)
    keywords = request.subject.to_s.downcase.scan(/[a-z]{5,}/)
    return 0 if keywords.empty?

    Request.open.where.not(id: request.id).count do |other|
      keywords.any? { |keyword| other.messages.where("body ILIKE ?", "%#{keyword}%").exists? }
    end
  end

  def nav_home_path
    if team_user?
      team_root_path
    elsif customer_user?
      requests_path
    else
      root_path
    end
  end
end
