# frozen_string_literal: true

require "system_test_helper"
require "base64"
require "modelrails_ui/component_helper"

BrowserHarness.refreshing_scenario("form_draft/save", controllers: %w[form-draft]) do
  view = ActionController::Base.new.view_context.extend(ModelrailsUi::ComponentHelper)
  state = {title: "", body: "", to: "form_draft/save"}.merge(BrowserHarness.server_state || {})
  form = view.tag.form(id: "article", action: "/save/#{state[:to]}", method: "post", data: view.form_draft) do
    <<~FORM.html_safe
      <div data-form-draft-target="notice" hidden>
        <button type="button" data-action="form-draft#recover">Recover draft</button>
      </div>
      <label>Title #{view.tag.input(name: "title", value: state[:title])}</label>
      <label>Body #{view.tag.textarea(state[:body], name: "body")}</label>
      <button>Save</button>
    FORM
  end
  <<~HTML
    <meta name="form-draft-scope" content="digest">
    <meta name="form-draft-key" content="#{Base64.strict_encode64("\x00" * 32)}">
    #{form}
  HTML
end

BrowserHarness.refreshing_scenario("form_draft/saved", controllers: []) { "<h1>Article saved</h1>" }
BrowserHarness.refreshing_scenario("form_draft/sign_in", controllers: []) { "<h1>Sign in</h1>" }

class FormDraftSaveSystemTest < BrowserTestCase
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

  def guarded = ""

  def open_form(**state)
    BrowserHarness.server_state = {to: "form_draft/save#{guarded}", **state}
    visit_scenario("form_draft/save#{guarded}")
  end

  def draft = page.evaluate_async_script(READ_DRAFT)

  # Past the 300ms wait before a draft is written, and the writing.
  def settled_draft
    sleep 0.6
    draft
  end

  def type(text, into:)
    find_field(into).execute_script("this.focus(); this.select()")
    press(text)
  end

  def save(**state)
    BrowserHarness.server_state = BrowserHarness.server_state.merge(state)
    expect_a_morph
    click_button "Save"
    wait_for_the_morph
  end

  def test_drafts_keep_working_after_a_save_that_comes_back_to_the_page
    open_form
    type "First", into: "Title"
    save(title: "First")

    assert_nil settled_draft
    type "Second", into: "Title"

    assert_equal "Second", settled_draft&.fetch("title")
  end

  def test_a_save_that_leaves_the_page_brings_no_draft_back
    open_form(to: "form_draft/saved")
    type "First", into: "Title"
    click_button "Save"

    assert_text "Article saved"
    assert_nil settled_draft
    visit_scenario("form_draft/save#{guarded}")

    assert_no_button "Recover draft"
  end

  def test_a_save_stopped_to_sign_in_first_keeps_the_draft
    open_form(to: "form_draft/sign_in", stopped: true)
    type "First", into: "Title"
    click_button "Save"

    assert_text "Sign in"
    assert_equal "First", settled_draft&.fetch("title")
    visit_scenario("form_draft/save#{guarded}")
    click_button "Recover draft"

    assert_field "Title", with: "First"
  end

  # The draft is still being encrypted when the save ends.
  def test_a_draft_on_its_way_to_storage_when_the_save_ends_is_not_written
    open_form
    type "First", into: "Title"
    page.execute_script(<<~JS)
      const encrypt = crypto.subtle.encrypt.bind(crypto.subtle)
      crypto.subtle.encrypt = async (...args) => {
        window.__encrypting = true
        await new Promise((resolve) => { window.__finish = resolve })
        return encrypt(...args)
      }
    JS
    Timeout.timeout(5) { sleep 0.02 until page.evaluate_script("window.__encrypting === true") }
    save(title: "First")
    page.execute_script("window.__finish()")

    assert_nil settled_draft
  end
end

class FormDraftSaveBesideAGuardSystemTest < FormDraftSaveSystemTest
  def guarded = "/guarded"
end
