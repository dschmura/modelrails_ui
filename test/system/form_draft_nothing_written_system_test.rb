# frozen_string_literal: true

require "system_test_helper"
require "base64"

module FormDraftNothingWritten
  # The editor stands in for a rich-text one: a form field of its own that holds HTML.
  EDITOR = <<~HTML
    <script>
      customElements.get("test-editor") || customElements.define("test-editor", class extends HTMLElement {
        static formAssociated = true
        internals = this.attachInternals()
        get name() { return this.getAttribute("name") }
        set value(html) { this.internals.setFormValue(html) }
      })
    </script>
    <test-editor name="body" data-form-draft-content></test-editor>
  HTML

  def self.form(mark: "data-form-draft-content", editor: "")
    <<~HTML
      <meta name="form-draft-scope" content="digest">
      <meta name="form-draft-key" content="#{Base64.strict_encode64("\x00" * 32)}">
      <form id="invitation" data-controller="form-draft" data-action="input->form-draft#save change->form-draft#save">
        <div data-form-draft-target="notice" hidden>
          <button type="button" data-action="form-draft#recover">Recover draft</button>
        </div>
        <label>Email <input name="email" #{mark}></label>
        <label>Note <textarea name="note" #{mark}></textarea></label>
        <label>Role <select name="role"><option>Member</option><option>Viewer</option></select></label>
        #{editor}
      </form>
    HTML
  end
end

BrowserHarness.scenario("form_draft/marked", controllers: %w[form-draft]) { FormDraftNothingWritten.form }
BrowserHarness.scenario("form_draft/unmarked", controllers: %w[form-draft]) { FormDraftNothingWritten.form(mark: "") }
BrowserHarness.scenario("form_draft/marked_editor", controllers: %w[form-draft]) do
  FormDraftNothingWritten.form(editor: FormDraftNothingWritten::EDITOR)
end

class FormDraftNothingWrittenSystemTest < BrowserTestCase
  def stored? = page.evaluate_script("Object.keys(localStorage).some((key) => key.startsWith('draft:'))")

  # Past the 300ms wait before a draft is written, and the writing.
  def settled_stored?
    sleep 0.6
    stored?
  end

  def wait_until_stored(expected = true) = Timeout.timeout(5) { sleep 0.02 until stored? == expected }

  def editor_holds(html)
    page.execute_script(<<~JS, html)
      const editor = document.querySelector("test-editor")
      editor.value = arguments[0]
      editor.dispatchEvent(new Event("change", { bubbles: true }))
    JS
  end

  def test_a_choice_alone_stores_no_draft
    visit_scenario("form_draft/marked")
    select "Viewer", from: "Role"

    refute_predicate self, :settled_stored?
  end

  def test_a_form_without_marks_stores_every_change
    visit_scenario("form_draft/unmarked")
    select "Viewer", from: "Role"

    wait_until_stored
  end

  def test_deleting_everything_written_removes_the_draft
    visit_scenario("form_draft/marked")
    fill_in "Note", with: "Hello"
    wait_until_stored
    fill_in "Note", with: ""

    wait_until_stored(false)
  end

  def test_a_choice_leaves_the_draft_on_offer_alone
    visit_scenario("form_draft/marked")
    fill_in "Note", with: "Half a thought"
    wait_until_stored
    visit_scenario("form_draft/marked")

    assert_button "Recover draft"
    select "Viewer", from: "Role"
    sleep 0.6
    click_button "Recover draft"

    assert_field "Note", with: "Half a thought"
  end

  def test_an_empty_draft_from_before_the_marks_is_not_offered
    visit_scenario("form_draft/unmarked")
    select "Viewer", from: "Role"
    wait_until_stored
    visit_scenario("form_draft/marked")

    assert_predicate self, :settled_stored?
    assert_no_button "Recover draft"
  end

  def test_an_address_in_angle_brackets_is_written_though_it_looks_like_a_tag
    visit_scenario("form_draft/marked")
    fill_in "Email", with: "<dana@example.com>"

    wait_until_stored
  end

  def test_an_editor_with_only_an_empty_paragraph_is_blank
    visit_scenario("form_draft/marked_editor")
    editor_holds("<p><br></p>")

    refute_predicate self, :settled_stored?
  end

  def test_an_editor_with_only_a_file_a_picture_or_a_line_is_written
    ["<action-text-attachment sgid='x'></action-text-attachment>", "<p><img src='data:,'></p>", "<hr>"].each do |html|
      visit_scenario("form_draft/marked_editor")
      editor_holds(html)

      wait_until_stored
      page.execute_script("localStorage.clear()")
    end
  end
end
