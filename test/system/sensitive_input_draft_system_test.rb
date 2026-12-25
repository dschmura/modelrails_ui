# frozen_string_literal: true

require "system_test_helper"
require "base64"
load_component "button", "button_component.rb.tt"
load_component "input", "input_component.rb.tt"
load_component "label", "label_component.rb.tt"
load_component "sensitive_input", "sensitive_input_component.rb.tt"

BrowserHarness.scenario("sensitive_input/draft", controllers: %w[sensitive-input form-draft]) do
  view = ActionController::Base.new.view_context
  fields = [
    view.tag.input(name: "title", "aria-label": "Title"),
    UI::SensitiveInputComponent.new(name: "api_key", label: "API key").render_in(view)
  ]
  <<~HTML
    <meta name="form-draft-scope" content="digest">
    <meta name="form-draft-key" content="#{Base64.strict_encode64("\x00" * 32)}">
    #{view.tag.form(view.safe_join(fields), id: "service", data: {controller: "form-draft", action: "input->form-draft#save"})}
  HTML
end

class SensitiveInputDraftSystemTest < BrowserTestCase
  READ_DRAFT = <<~JS
    (async () => {
      const done = arguments[0], name = Object.keys(localStorage).find((key) => key.startsWith("draft:"))
      if (!name) return done(null)
      const bytes = Uint8Array.from(atob(localStorage.getItem(name)), (char) => char.charCodeAt(0))
      const key = await crypto.subtle.importKey("raw", new Uint8Array(32), "AES-GCM", false, ["decrypt"])
      const cipher = { name: "AES-GCM", iv: bytes.subarray(0, 12), additionalData: new TextEncoder().encode(name) }
      done(JSON.parse(new TextDecoder().decode(await crypto.subtle.decrypt(cipher, key, bytes.subarray(12)))).data)
    })()
  JS

  def draft_with(title)
    Timeout.timeout(5) do
      loop do
        draft = page.evaluate_async_script(READ_DRAFT)
        return draft if draft && draft["title"] == title
        sleep 0.05
      end
    end
  end

  # A shown secret is in a text field, and form_draft skips password fields only.
  def test_a_shown_secret_never_reaches_the_saved_draft
    visit_scenario("sensitive_input/draft")
    find("button[aria-label='Show API key']").click
    find_field("API key").send_keys "s3cret"
    find("[aria-label=Title]").send_keys "Billing"

    assert_equal({"title" => "Billing"}, draft_with("Billing"))
  end
end
