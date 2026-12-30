# Sample data for Fernway Support.
# Runs once on an empty database; safe to call again (it does nothing when data exists).

require "zlib"
require "stringio"

if Company.exists? || User.exists?
  puts "Sample data already present - skipping seed."
  return
end

seed_password = ENV.fetch("SEED_PASSWORD", "letmein-please")
password_digest = BCrypt::Password.create(seed_password)
now = Time.current
rng = Random.new(20_261_231)

def make_png(seed, width: 360, height: 240)
  rng = Random.new(seed)
  fill = lambda do |buf, x, y, w, h, color|
    h.times do |dy|
      row = y + dy
      next if row.negative? || row >= height
      start = (row * width + [ x, 0 ].max) * 3
      length = [ w, width - x ].min * 3
      next if length <= 0
      buf[start, length] = color.pack("C3") * (length / 3)
    end
  end

  backgrounds = [ [ 235, 225, 208 ], [ 228, 235, 230 ], [ 244, 233, 222 ], [ 231, 226, 214 ] ]
  accents = [ [ 31, 92, 74 ], [ 178, 88, 52 ], [ 133, 84, 20 ], [ 47, 42, 37 ] ]
  bg = backgrounds.sample(random: rng)
  accent = accents.sample(random: rng)
  buf = bg.pack("C3") * (width * height)

  # A simple drawn scene: a machine panel with a display and lines of text.
  fill.call(buf, 40, 34, width - 80, height - 68, [ 250, 246, 238 ])
  fill.call(buf, 40, 34, width - 80, 30, accent)
  fill.call(buf, 64, 92, 150, 62, [ 214, 224, 218 ])
  fill.call(buf, 64, 92, 150, 14, [ 31, 92, 74 ])
  fill.call(buf, 232, 96, 70, 22, [ 231, 163, 107 ])
  fill.call(buf, 232, 128, 70, 14, [ 205, 191, 168 ])
  3.times do |i|
    fill.call(buf, 64, 172 + i * 16, rng.rand(120..230), 7, [ 201, 187, 163 ])
  end
  fill.call(buf, width - 104, height - 66, 52, 26, accent)
  fill.call(buf, 48, height - 48, 24, 12, [ 201, 187, 163 ])

  raw = String.new(encoding: Encoding::BINARY)
  height.times do |y|
    raw << "\x00".b
    raw << buf.byteslice(y * width * 3, width * 3)
  end

  chunk = lambda do |type, data|
    [ data.bytesize ].pack("N") + type + data + [ Zlib.crc32(type + data) ].pack("N")
  end

  "\x89PNG\r\n\x1a\n".b +
    chunk.call("IHDR".b, [ width, height, 8, 2, 0, 0, 0 ].pack("NNCCCCC")) +
    chunk.call("IDAT".b, Zlib::Deflate.deflate(raw)) +
    chunk.call("IEND".b, "".b)
end

def make_pdf(title, lines)
  escape = ->(text) { text.to_s.gsub(/[\\()]/) { |char| "\\#{char}" } }
  stream = +"BT /F1 18 Tf 54 780 Td (#{escape.call(title)}) Tj /F1 11 Tf 0 -30 Td"
  lines.each do |line|
    stream << " (#{escape.call(line)}) Tj 0 -18 Td"
  end
  stream << " ET"

  objects = [
    "<< /Type /Catalog /Pages 2 0 R >>",
    "<< /Type /Pages /Kids [3 0 R] /Count 1 >>",
    "<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] /Resources << /Font << /F1 4 0 R >> >> /Contents 5 0 R >>",
    "<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>",
    "<< /Length #{stream.bytesize} >>\nstream\n#{stream}\nendstream"
  ]

  pdf = +"%PDF-1.4\n"
  offsets = []
  objects.each_with_index do |body, index|
    offsets << pdf.bytesize
    pdf << "#{index + 1} 0 obj\n#{body}\nendobj\n"
  end
  xref_at = pdf.bytesize
  pdf << "xref\n0 #{objects.size + 1}\n0000000000 65535 f \n"
  offsets.each { |offset| pdf << format("%010d 00000 n \n", offset) }
  pdf << "trailer\n<< /Size #{objects.size + 1} /Root 1 0 R >>\nstartxref\n#{xref_at}\n%%EOF\n"
  pdf
end

begin
  companies_data = [
    [ "Bramble & Co", "brambleco.example", "01632 960101" ],
    [ "Harbour View Dental", "harbourviewdental.example", "01632 960102" ],
    [ "Kite Hill Architects", "kitehillarchitects.example", "01632 960103" ],
    [ "Marlow Legal", "marlowlegal.example", "01632 960104" ],
    [ "Northgate Bakery", "northgatebakery.example", "01632 960105" ],
    [ "Oakfield Surgery", "oakfieldsurgery.example", "01632 960106" ],
    [ "Pinewood Vets", "pinewoodvets.example", "01632 960107" ],
    [ "Quill & Press", "quillpress.example", "01632 960108" ],
    [ "Riverside Lettings", "riversidelettings.example", "01632 960109" ],
    [ "Sable Design Studio", "sabledesign.example", "01632 960110" ],
    [ "Templeton Accountancy", "templetonaccountancy.example", "01632 960111" ],
    [ "Wren Street Café", "wrenstreetcafe.example", "01632 960112" ]
  ]

  companies = companies_data.map do |name, _domain, phone|
    Company.create!(name: name, phone: phone)
  end

  team_data = [
    [ "Sam Okafor", "sam.okafor", "07700 900301" ],
    [ "Priya Shah", "priya.shah", "07700 900302" ],
    [ "Tom Whitfield", "tom.whitfield", "07700 900303" ],
    [ "Elena Rossi", "elena.rossi", "07700 900304" ],
    [ "Grace Adeyemi", "grace.adeyemi", "07700 900305" ]
  ]

  team_members = team_data.map do |name, local, phone|
    User.create!(
      name: name, email: "#{local}@fernway.example", phone: phone,
      role: "team", password_digest: password_digest
    )
  end

  customers_data = [
    [ 0, "Hannah Patel", "hannah.patel" ],
    [ 0, "Daniel Mercer", "daniel.mercer" ],
    [ 1, "Aisha Khan", "aisha.khan" ],
    [ 1, "Ben Clifton", "ben.clifton" ],
    [ 1, "Chloe Webb", "chloe.webb" ],
    [ 2, "Marcus Bell", "marcus.bell" ],
    [ 2, "Sofia Lindqvist", "sofia.lindqvist" ],
    [ 2, "Gareth Lloyd", "gareth.lloyd" ],
    [ 3, "Rebecca Shaw", "rebecca.shaw" ],
    [ 3, "James O'Connell", "james.oconnell" ],
    [ 3, "Nadia Hussain", "nadia.hussain" ],
    [ 4, "Owen Price", "owen.price" ],
    [ 4, "Mei Tanaka", "mei.tanaka" ],
    [ 5, "Laura Bennett", "laura.bennett" ],
    [ 5, "Kwame Mensah", "kwame.mensah" ],
    [ 5, "Sarah Doyle", "sarah.doyle" ],
    [ 6, "Ellie Hopper", "ellie.hopper" ],
    [ 6, "Raj Malhotra", "raj.malhotra" ],
    [ 7, "Nina Kowalski", "nina.kowalski" ],
    [ 7, "Callum Reid", "callum.reid" ],
    [ 8, "Toby Ashworth", "toby.ashworth" ],
    [ 8, "Amara Nwosu", "amara.nwosu" ],
    [ 9, "Isla Grant", "isla.grant" ],
    [ 9, "Leo Martins", "leo.martins" ],
    [ 10, "Martin Templeton", "martin.templeton" ],
    [ 10, "Zoe Hart", "zoe.hart" ],
    [ 10, "Ruth Adebayo", "ruth.adebayo" ],
    [ 11, "Molly Fenwick", "molly.fenwick" ],
    [ 11, "Jamie Cruz", "jamie.cruz" ],
    [ 11, "Noah Epstein", "noah.epstein" ]
  ]

  customers = customers_data.each_with_index.map do |(company_index, name, local), index|
    domain = companies_data[company_index][1]
    User.create!(
      name: name, email: "#{local}@#{domain}",
      phone: format("07700 900%03d", 100 + index),
      role: "customer", company: companies[company_index],
      password_digest: password_digest
    )
  end

  customers_by_company = customers.group_by(&:company_id)

  printer_models = [
    "Canon i-SENSYS X C1530", "HP LaserJet Pro M479", "Brother MFC-L8390",
    "Ricoh IM C3000", "Xerox VersaLink C405", "Kyocera ECOSYS M5526"
  ]
  coffee_models = [
    "Jura X8", "De'Longhi Dinamica", "Sage Barista Touch",
    "Nespresso Momento 100", "Franke A600", "Melitta Barista TS"
  ]
  locations = [ "Reception", "Print room", "2nd floor kitchen", "Finance office", "Meeting room A", "Staff room", "Studio floor" ]

  machines = []
  serial_counter = 1000
  companies.each_with_index do |company, company_index|
    3.times do |n|
      serial_counter += 1
      machines << Machine.create!(
        company: company, kind: "printer",
        model: printer_models[(company_index + n) % printer_models.size],
        serial: format("FW-%04d-UK", serial_counter),
        location: locations[(company_index + n * 2) % locations.size]
      )
    end
    2.times do |n|
      serial_counter += 1
      machines << Machine.create!(
        company: company, kind: "coffee_machine",
        model: coffee_models[(company_index + n) % coffee_models.size],
        serial: format("FW-%04d-UK", serial_counter),
        location: locations[(company_index + 1 + n * 3) % locations.size]
      )
    end
  end

  machines_by_company = machines.group_by(&:company_id)

  printer_faults = [
    [ "Paper jam on tray 2", "The printer stops part way through every job and shows a paper jam message for tray 2. I have opened the tray and cannot see any torn paper." ],
    [ "Toner streaks on every page", "Every printout has black vertical streaks down the right-hand side. It started yesterday and replacing the paper did not help." ],
    [ "Printer shows offline on the network", "The screen says connected, but nobody can print to it — our laptops all show the printer as offline." ],
    [ "Error code E-042 when printing", "The control panel shows E-042 and the job cancels. It happens on colour pages as well as black and white." ],
    [ "Pages come out blank", "The printer feeds paper through and it comes out completely blank. The toner was changed last week." ],
    [ "Duplex printing jams every time", "Single-sided printing is fine but double-sided jobs jam inside the machine every time." ],
    [ "Scanner won’t send to email", "Scanning to email fails at the last step and shows an address book error." ],
    [ "Loud clicking noise while warming up", "There is a loud clicking noise for about thirty seconds every time the printer starts up, then it prints normally." ],
    [ "Printouts are very faded", "The pages are readable but very pale, even after shaking the toner cartridge." ],
    [ "Paper tray won’t close properly", "The bottom tray sticks out slightly and the printer keeps reporting that it is open." ],
    [ "Colours don’t line up on brochures", "We print a lot of two-sided brochures and the colour layer looks doubled, as if it is printed twice slightly offset." ],
    [ "Machine keeps restarting", "The printer restarts on its own every few minutes and beeps when it comes back on." ]
  ]

  coffee_faults = [
    [ "Water leaking under the drip tray", "There is a puddle of water under the machine every morning. The drip tray fills up much faster than usual." ],
    [ "Coffee comes out cold", "The drinks are lukewarm even though the display says the machine is ready. The milk is hot but the coffee is not." ],
    [ "Grinder makes a loud grinding noise", "The machine is very loud when grinding beans, and the coffee tastes gritty afterwards." ],
    [ "Descaling warning won’t clear", "We ran the descaling programme twice, but the warning light stays on and drinks are smaller than usual." ],
    [ "Milk frother not sucking milk", "The steam wand runs but no milk is drawn up, so cappuccinos come out as plain espresso." ],
    [ "Machine shows error 08", "The screen shows error 08 and nothing comes out when you choose a drink." ],
    [ "Coffee tastes weak and watery", "All drinks taste weak lately. We changed the beans and it made no difference." ],
    [ "Drip tray sensor keeps warning", "The machine says the drip tray is full even straight after emptying and drying it." ],
    [ "Hot water tap drips constantly", "The hot water outlet drips all the time, leaving a small pool on the counter." ],
    [ "Bean hopper lid cracked", "The lid on the bean hopper has cracked and no longer seals properly, so the beans go stale quickly." ]
  ]

  customer_replies = [
    "Thanks, I’ve tried that. The same message is still on the screen.",
    "It’s getting worse now — it happens on every job rather than every other one.",
    "Here is a bit more detail in case it helps.",
    "We need this working before our client meeting on Friday if possible.",
    "I’ve restarted the machine and checked the cable, but no change.",
    "Any update on this? The team is having to use the machine on the second floor.",
    "That worked for a day, then the fault came back this morning.",
    "I’ve attached a photo of the screen so you can see the error code."
  ]

  team_answers = [
    "Thanks for the details. That points to a worn feed roller, so we’re booking an engineer to fit a replacement. Please leave the machine powered on so they can run diagnostics when they arrive.",
    "Sorry about the disruption. We’ve ordered the part and the engineer will be with you within two working days. If the fault gets worse in the meantime, switch the machine off at the wall.",
    "Thanks for trying that. We can see the fault from the machine logs, so there is no need to do anything else. An engineer has been scheduled for the next visit.",
    "Good news — we’ve arranged a loan machine to be delivered tomorrow morning while we repair yours. When it arrives, just swap the paper and plug it in.",
    "That sounds like a blocked line in the frother. Please run the rinse cycle once more; if it still isn’t drawing milk, we’ll replace the frother unit.",
    "We’ve sent a replacement cartridge by courier for delivery before 10am tomorrow. Let us know once it arrives and whether the faded print has cleared.",
    "Thanks for reporting this. We’ve reset the machine remotely and the next print job should clear the error. Please try printing a test page and tell us how it looks.",
    "The descaling cycle needs to finish with the water tank topped up to the line, otherwise the warning stays on. If it still won’t clear after one more run, we’ll send an engineer."
  ]

  internal_notes = [
    "Checked the remote logs — looks like a feed roller fault. Booking an engineer visit.",
    "Customer has a client deadline Friday, prioritise this one.",
    "Toner cartridge is out of stock until Thursday; let the customer know once we have a date.",
    "Same machine had a leak two months ago — check the seal kit on the service history.",
    "Parts ordered. Tracking says Wednesday morning delivery.",
    "Sounds like a simple fix over the phone if anyone has five minutes.",
    "Confirmed the warranty covers this part, no charge to the customer.",
    "Machine is out of contract in six weeks — flag for renewal review."
  ]

  saved_answers_data = [
    [ "Engineer visit booked", "Printer faults", "Thanks for the details. We’ve booked an engineer to visit and they’ll call on arrival. Please leave the machine powered on so they can run diagnostics." ],
    [ "Paper jam checks", "Printer faults", "Please open tray 2, remove any torn paper, and check the paper guides are snug against the stack. If the jam message stays on, switch the printer off for a minute and back on." ],
    [ "Toner streaks", "Printer faults", "Vertical streaks usually mean a failing drum or fuser. We’ll send an engineer with a replacement unit; no need to change anything yourself." ],
    [ "Loan machine while we repair", "Printer faults", "We’ve arranged a loan machine to be delivered tomorrow morning while we repair yours. Just swap the paper across and plug it in." ],
    [ "Descaling instructions", "Coffee machines", "Fill the water tank to the line, start the descaling programme, and top the tank up if prompted. The warning clears once the full cycle finishes." ],
    [ "Leak check", "Coffee machines", "Please empty and dry the drip tray, then check the seal at the back of the machine is pushed in fully. We’ll arrange an engineer if it keeps leaking." ],
    [ "Replacement ordered", "Parts and deliveries", "Thanks for your patience. The replacement part has been ordered and will be delivered within two working days." ],
    [ "Request received", "General", "Thanks for getting in touch. We’re looking into this now and will come back to you here as soon as we have an update." ]
  ]
  saved_answers_data.each_with_index do |(title, category, body), index|
    SavedAnswer.create!(title: title, category: category, body: body, created_at: now - (8 - index).days, updated_at: now - (8 - index).days)
  end

  help_articles_data = [
    [ "Clearing a paper jam safely", "Printers",
      "Where to look when a printer reports a jam, and how to avoid tearing the sheet.",
      "When a printer reports a paper jam, switch it off at the wall and wait for the display to go dark. Open the tray it names, take out the whole stack of paper, and look for any sheet caught in the rollers.\n\nPull the jammed sheet slowly with both hands so it does not tear. If a corner tears off, remove the piece before closing the tray. Check the output tray and the underside of the top cover as well — a second sheet often hides there.\n\nBefore switching the printer back on, fan the paper stack and make sure the guides sit snugly against the edges. Overfilling a tray is the most common cause of repeat jams." ],
    [ "What the orange light on the printer means", "Printers",
      "A quick guide to the status lights and the first checks for each one.",
      "A steady orange light usually means the printer needs attention: an empty tray, a low consumable, or a cover left open. Open and close each cover once, then check the display for a short message.\n\nA flashing orange light means the printer is receiving a job or warming up. If it flashes for more than a couple of minutes with nothing printing, cancel the job on the computer and try a single test page.\n\nIf the light stays on after you have checked the trays and covers, send us a request with the message on the screen and we’ll take a look." ],
    [ "Printer shows offline on the network", "Printers",
      "How to tell whether the fault is on the printer or the office network.",
      "First check whether the printer’s own screen says it is connected. If the screen is fine but every laptop shows the printer as offline, the issue is usually the network connection rather than the printer itself.\n\nSwitch the printer off, wait thirty seconds, and switch it back on. Give it two minutes to rejoin the network before trying again. Doing the same for your office router helped in many cases.\n\nIf the problem continues, send a request with the printer’s model and the message shown on screen. We can check the connection from our side." ],
    [ "Replacing toner and ink cartridges", "Printers",
      "The simple steps for swapping a cartridge without leaving a mess.",
      "Open the front cover only after the printer has stopped moving. Wait until the display asks for the new cartridge, then pull the old one out using its handle.\n\nTake the new cartridge out of its packaging and rock it gently from side to side. Remove the protective strip, then slide the cartridge into its colour slot until it clicks.\n\nClose the cover and wait for the printer to calibrate. Print one test page to check the colour and let us know if any streaks remain." ],
    [ "Descaling the coffee machine", "Coffee machines",
      "When the descaling warning appears and how to finish the cycle properly.",
      "The descaling light comes on after a set number of drinks to remove limescale. Fill the water tank to the marked line and add the descaling solution — or the machine’s own tablet if it uses one.\n\nPlace a large container under the spout and start the descaling programme from the menu. Keep an eye on the tank and top it up if the display asks. The cycle takes around twenty minutes and uses a lot of water.\n\nWhen it finishes, run a rinse cycle with fresh water. The warning only clears after the whole programme completes, so do not switch the machine off part way through." ],
    [ "Coffee tastes weak or watery", "Coffee machines",
      "Checks for weak coffee before you call us out.",
      "Weak coffee is usually about the grind rather than the machine. Check the bean hopper is at least half full and that the beans are not stale — beans older than a few weeks lose most of their flavour.\n\nIf your model has a strength or aroma setting, move it one step stronger and try another drink. Also check the grind setting; a coarser grind makes a faster, weaker shot.\n\nIf the drinks are still weak after fresh beans and a stronger setting, the grinder burrs may need replacing. Send us a request and we’ll arrange a service." ],
    [ "Water leaking under the coffee machine", "Coffee machines",
      "Where leaks usually come from and what to check first.",
      "Most puddles under a coffee machine come from the drip tray or the waste container at the back. Empty both, dry them, and make sure the waste container is clicked fully into place.\n\nCheck the rubber seal at the back of the water tank as well. If it is perished or not seated properly, water runs down the back of the machine and pools underneath.\n\nSwitch the machine off at the wall if the leak is more than a few drips, and send us a request with a photo of where the water collects." ],
    [ "Milk frother not working", "Coffee machines",
      "Simple rinses that fix a frother that will not draw milk.",
      "A frother that gurgles but draws no milk usually has dried milk blocking the intake tube or air hole. Remove the frother unit and rinse every part under warm water.\n\nLook through the small air hole on the side of the tube — a pin or stiff brush will clear dried milk. Soak the parts for ten minutes if the blockage does not move straight away.\n\nPut everything back firmly and run the rinse programme once. If milk still will not rise, send us a request so we can fit a replacement frother." ],
    [ "Choosing the right paper for your printer", "Paper and toner",
      "Paper weight and storage tips to cut down on jams.",
      "Most office printers prefer 80 gsm paper. Heavier stock is fine for the occasional brochure, but feeding it through the standard tray can cause jams.\n\nKeep paper in its wrapper until you need it and store it flat. Paper that has been left open in a humid kitchen or next to a radiator curls and jams more easily.\n\nOnly fill a tray to the line marked inside it. Running a tray nearly empty can also cause misfeeds because the last few sheets are not picked up evenly." ],
    [ "Prints are faded or streaky", "Paper and toner",
      "Telling the difference between a toner problem and a service issue.",
      "Faded printouts often mean the toner is nearly empty. Take the cartridge out, rock it gently, and put it back to spread the remaining toner, then print a test page.\n\nStreaks that run the full length of the page usually come from a damaged drum or fuser, which is a service part rather than a consumable. Keep the streaky page — the engineer will want to see it.\n\nIf you order toner through us, tell us the printer model from the label on the front and we will send the correct cartridge." ],
    [ "Reporting a fault: what photos help", "Requests and accounts",
      "How to send a request that our team can act on straight away.",
      "A clear photo of the error message on the screen saves a lot of back and forth. Take it straight on, close enough that the text is readable, and avoid glare from the window.\n\nIf the problem is on a printed page, a photo or scan of the page shows the streaks or blank areas much better than a description. A PDF of the document you were printing is useful too.\n\nInclude the machine’s location in your message — “Print room” or “2nd floor kitchen” helps the engineer find it quickly." ],
    [ "What happens after you send a request", "Requests and accounts",
      "How the support desk answers requests and when they are marked late.",
      "Your request goes straight to the Fernway support team. You can follow the conversation on the request page, and we send you an email whenever the team answers.\n\nWe aim to answer within two working days. If a request has no answer for two working days, it is flagged as late so the team can pick it up first.\n\nIf the issue is resolved but you need us again later, use the Reopen button on the request page rather than starting a new one. Everything stays together in one place." ],
    [ "Signing in and adding colleagues", "Requests and accounts",
      "How accounts work for your company and how to get a colleague set up.",
      "Every customer signs in with their own work email. Once signed in, you see the requests for your company — everyone at the same company sees the same list.\n\nIf a colleague needs access, email help@fernway.example with their name and work email address and we will set them up. For security, we can only add people from your own company.\n\nIf you have forgotten your password, reply to your welcome email or contact us and we will send a reset link." ],
    [ "Keeping a machine working between services", "Printers",
      "Small habits that keep printers and coffee machines running smoothly.",
      "Leave some space around the machine for airflow, and keep the vents clear of paper stacks and cardboard boxes. Printers that run hot jam more often.\n\nFor coffee machines, empty the drip tray and waste container at the end of each day rather than letting them fill. Rinse the frother after the last drink of the afternoon.\n\nWipe any dust from the printer’s glass scanning strip every week or two. Dusty glass shows up as thin coloured lines on every scan." ],
    [ "Coffee machine shows an error code", "Coffee machines",
      "What the common error codes mean and when to switch the machine off.",
      "Most error codes on the display clear after switching the machine off at the wall for a minute and back on. Wait for it to run its rinse cycle before making a drink.\n\nCodes ending in 01 or 08 usually point to the brew unit not sitting correctly. Open the service door, take the brew unit out, rinse it under warm water, and click it back into place.\n\nIf the same code returns after a restart, stop using the machine and send us a request with the code from the screen. Some faults need an engineer rather than a reset." ]
  ]
  help_articles_data.each_with_index do |(title, category, summary, body), index|
    HelpArticle.create!(title: title, category: category, summary: summary, body: body,
      created_at: now - (30 - index).days, updated_at: now - (30 - index).days)
  end

  # 140 requests over the last three months, with 500 messages in total.
  message_counts = Array.new(140, 3)
  (0...60).each { |i| message_counts[i] = 3 }
  (60...110).each { |i| message_counts[i] = 4 }
  (110...130).each { |i| message_counts[i] = 5 }
  (130...140).each { |i| message_counts[i] = 2 }
  # 60*3 + 50*4 + 20*5 + 10*2 = 500

  assigned_requests = []
  image_blobs_to_process = []
  open_message_count = 0

  requests = []
  ticket_offsets = []
  140.times do |i|
    company_index = i % 12
    company = companies[company_index]
    company_machines = machines_by_company[company.id]
    machine = company_machines[rng.rand(company_machines.size)]
    customer = customers_by_company[company.id].sample(random: rng)

    age_days = rng.rand(0.0..90.0)
    created_at = now - age_days.days
    created_at = created_at - rng.rand(0..8).hours

    faults = machine.kind == "coffee_machine" ? coffee_faults : printer_faults
    subject, body = faults[i % faults.size].dup

    status_roll = rng.rand
    target = if status_roll < 0.45 then "open"
             elsif status_roll < 0.80 then "answered"
             else "closed"
             end
    # keep recently created requests open so the desk has fresh work
    target = "open" if age_days < 1.5 && target == "closed"

    request = Request.create!(
      company: company, machine: machine, user: customer,
      assignee: target == "open" ? (rng.rand < 0.6 ? team_members.sample(random: rng) : nil) : team_members.sample(random: rng),
      subject: subject, body: body, status: "open",
      awaiting_since: created_at, created_at: created_at, updated_at: created_at
    )

    n = message_counts[i]
    t = created_at
    created_messages = []

    build_message = lambda do |kind, at|
      t = [ at, now - 10.minutes ].min
      author = kind == :team || kind == :internal ? team_members.sample(random: rng) : customer
      text = case kind
             when :customer then customer_replies.sample(random: rng)
             when :team then team_answers.sample(random: rng)
             else internal_notes.sample(random: rng)
             end
      message = request.messages.build(body: text, user: author, internal: kind == :internal,
        created_at: t, updated_at: t)
      message.skip_request_update = true
      message.save!
      created_messages << message
      message
    end

    if target == "open"
      n.times do |k|
        kind = if k.even? then :customer
               elsif rng.rand < 0.5 then :internal
               else :customer
               end
        t += rng.rand(1..30).hours if k.positive?
        build_message.call(kind, t)
      end
      last_public = created_messages.reverse.find { |m| !m.internal? }
      request.update_columns(
        status: "open",
        awaiting_since: last_public ? last_public.created_at : created_at,
        answered_at: nil, late_at: nil, updated_at: t
      )
      open_message_count += n
    else
      if n == 2
        # A quick short exchange: customer follow-up, then team answer.
        t += rng.rand(1..8).hours
        build_message.call(:customer, t)
        t += rng.rand(3..30).hours
        t = [ t, now - 15.minutes ].min
        build_message.call(:team, [ t, created_at + 1.hour ].max)
      else
        # customer … (optionally internal) … team answer, with a customer reply in the middle
        sequence = [ :customer ]
        sequence << (rng.rand < 0.55 ? :internal : :customer)
        sequence << :customer if n >= 4
        sequence << :customer if n >= 5
        sequence << :team
        sequence = sequence.first(n - 1) + [ :team ]
        sequence.each_with_index do |kind, k|
          t += rng.rand(2..36).hours if k.positive?
          build_message.call(kind, t)
        end
      end
      team_message = created_messages.reverse.find { |m| m.user.team? && !m.internal? }
      answered_at = team_message ? team_message.created_at : created_at
      if target == "closed"
        request.update_columns(status: "closed", awaiting_since: nil, answered_at: answered_at, late_at: nil, updated_at: t)
      else
        request.update_columns(status: "answered", awaiting_since: nil, answered_at: answered_at, late_at: nil, updated_at: t)
      end
    end

    # Some requests have drawn photos or small PDFs attached.
    if i % 3 == 0
      png = make_png(1000 + i)
      request.files.attach(
        io: StringIO.new(png), filename: "fault-photo-#{request.id}.png", content_type: "image/png"
      )
      image_blobs_to_process << request.files.blobs.last
    end
    if i % 5 == 0
      pdf = make_pdf(
        "Fernway service note ##{request.id}",
        [ "Company: #{company.name}", "Machine: #{machine.model}", "Location: #{machine.location}",
          "Reported fault: #{subject}", "Logged: #{created_at.strftime('%d %b %Y')}" ]
      )
      request.files.attach(
        io: StringIO.new(pdf), filename: "service-note-#{request.id}.pdf", content_type: "application/pdf"
      )
    end

    requests << request
    assigned_requests << [ request, customer, created_messages ]
  end

  # Recorded outbox mails for the team's public answers.
  email_rows = []
  assigned_requests.each do |request, customer, messages|
    messages.each do |message|
      next unless message.user.team? && !message.internal?
      email_rows << {
        request_id: request.id, message_id: message.id, to: customer.email,
        subject: "New answer on request ##{request.id}: #{request.subject}",
        body: "Hi #{customer.first_name},\n\nThe Fernway support team has answered your request \"#{request.subject}\":\n\n#{message.body}\n\nRead the full conversation and reply at /requests/#{request.id}\n\nFernway Support",
        status: "sent", created_at: message.created_at, updated_at: message.created_at
      }
    end
  end
  OutboundEmail.insert_all!(email_rows) if email_rows.any?

  # Work out which open requests have gone past two working days.
  MarkLateRequestsJob.perform_now(now)

  # Queue small previews for uploaded pictures; the worker builds them.
  image_blobs_to_process.each { |blob| ProcessAttachmentJob.perform_later(blob) }

  puts "Seeded #{Company.count} companies, #{User.count} users, #{Machine.count} machines, " \
       "#{Request.count} requests, #{Message.count} messages, #{HelpArticle.count} help articles, " \
       "#{SavedAnswer.count} saved answers, #{OutboundEmail.count} recorded mails."
end
