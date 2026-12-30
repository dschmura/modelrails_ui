# frozen_string_literal: true

require "system_test_helper"
%w[button input label toolbar form_field wysiwyg].each { |name| load_component name, "#{name}_component.rb.tt" }

BrowserHarness.scenario("wysiwyg/without_toolbar", controllers: %w[toolbar wysiwyg], libraries: %w[trix]) do
  UI::WysiwygComponent.new(name: "body", value: "<div>Hello</div>", toolbar: false).render_in(ActionController::Base.new.view_context)
end

BrowserHarness.scenario("wysiwyg/in_a_field", controllers: %w[toolbar wysiwyg], libraries: %w[trix]) do
  view = ActionController::Base.new.view_context
  field = UI::FormFieldComponent.new(id: "post_body", label: "Your story", hint: "Say where it was.", error: "can't be blank", required: true)
  view.render(field) { |f| UI::WysiwygComponent.new(name: "post[body]", **f.input_attrs).render_in(view) }
end

BrowserHarness.refreshing_scenario("refresh/wysiwyg", controllers: %w[toolbar wysiwyg], libraries: %w[trix]) do
  UI::WysiwygComponent.new(name: "body", value: "<div>Hello</div>").render_in(ActionController::Base.new.view_context)
end

class WysiwygFieldSystemTest < BrowserTestCase
  def open_page(name)
    visit_scenario(name)
    focus_the_page
    find("trix-editor[contenteditable]")
  end

  # Trix fills in the field a moment after each key.
  def assert_sent(html)
    script = "document.querySelector('input[type=hidden]').value"
    deadline = Process.clock_gettime(Process::CLOCK_MONOTONIC) + 5
    sleep 0.02 until page.evaluate_script(script) == html || Process.clock_gettime(Process::CLOCK_MONOTONIC) > deadline

    assert_equal html, page.evaluate_script(script)
  end

  def type_after_hello(text)
    page.execute_script("const e = document.querySelector('trix-editor'); e.focus(); e.editor.setSelectedRange(5)")
    page.driver.browser.keyboard.type(text)
  end

  def test_the_toolbar_can_be_left_out
    open_page("wysiwyg/without_toolbar")

    assert_no_selector "button, [role=toolbar]"
    type_after_hello(" there")

    assert_sent "<div>Hello there</div>"
    assert_axe_clean
    assert_no_stimulus_errors
  end

  # There is nowhere to upload it, so Trix would show a file that never gets sent.
  def test_a_dropped_file_is_refused
    open_page("wysiwyg/without_toolbar")
    page.execute_script("document.querySelector('trix-editor').editor.insertFile(new File(['x'], 'tour.pdf', { type: 'application/pdf' }))")

    assert_no_selector "figure"
    assert_sent "<div>Hello</div>"
  end

  def test_the_fields_label_hint_and_error_belong_to_the_editor
    editor = open_page("wysiwyg/in_a_field")

    assert_equal ["Your story"], accessible_names("textbox")
    assert_equal "post_body", editor["id"]
    assert_equal "post_body-error post_body-hint", editor["aria-describedby"]
    assert_equal %w[true true], [editor["aria-invalid"], editor["aria-required"]]
    find("label").click

    assert_equal "post_body", page.evaluate_script("document.activeElement.id")
  end

  {"refresh/wysiwyg" => "", "refresh/wysiwyg/guarded" => "_beside_a_guard"}.each do |name, suffix|
    define_method(:"test_what_someone_typed_stays_when_the_page_refreshes#{suffix}") do
      open_page(name)
      type_after_hello(" there")
      refresh_page

      assert_selector "trix-editor[contenteditable]", text: "Hello there"
      assert_selector "button[aria-label=Bold]", count: 1
      type_after_hello("!")

      assert_sent "<div>Hello! there</div>"
      assert_no_stimulus_errors
    end
  end
end
