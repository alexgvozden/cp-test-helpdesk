require "test_helper"
require "open3"

class SummaryControllerTest < ActiveSupport::TestCase
  test "copy summary works when a request has no assignee" do
    source_path = Rails.root.join("app/javascript/controllers/summary_controller.js")
    script = <<~JS
      const fs = require("fs");
      const vm = require("vm");
      let source = fs.readFileSync(#{source_path.to_s.to_json}, "utf8");
      source = source.replace(/^import .*$/m, "class Controller {}");
      source = source.replace(/export default class extends Controller/, "class SummaryController extends Controller");

      let copied = null;
      let prevented = false;
      const button = { textContent: "Copy summary" };
      const sandbox = {
        Promise,
        setTimeout,
        navigator: { clipboard: { writeText: (text) => { copied = text; return Promise.resolve(); } } },
        window: {
          isSecureContext: true,
          location: { href: "https://example.test/team/requests/1" },
          setTimeout: () => {}
        },
        document: { createElement: () => { throw new Error("fallback not expected"); }, body: {} },
        button,
        dataset: { summarySubject: "Leaking printer", summaryCompany: "Bramble & Co", summaryMachine: "Canon" },
        preventDefault: () => { prevented = true; }
      };
      const harness = `
        const ctrl = new SummaryController();
        ctrl.element = { dataset };
        ctrl.copy({ preventDefault, currentTarget: button });
      `;
      vm.runInNewContext(source + "\\n" + harness, sandbox);
      setTimeout(() => {
        console.log(JSON.stringify({ copied, prevented, label: button.textContent }));
      }, 10);
    JS

    stdout, stderr, status = Open3.capture3("node", "-e", script)
    assert status.success?, "node failed: #{stderr}"
    result = JSON.parse(stdout)

    assert result["prevented"]
    assert_includes result["copied"], "Assigned to: Unassigned"
    assert_includes result["copied"], "Request: Leaking printer"
    assert_equal "Copied", result["label"]
  end
end
