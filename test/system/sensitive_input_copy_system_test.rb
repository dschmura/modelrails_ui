# frozen_string_literal: true

require "system_test_helper"
load_component "button", "button_component.rb.tt"
load_component "input", "input_component.rb.tt"
load_component "label", "label_component.rb.tt"
load_component "sensitive_input", "sensitive_input_component.rb.tt"

{"copyable" => %w[sensitive-input copy], "copyable_without_javascript" => []}.each do |name, controllers|
  BrowserHarness.scenario("sensitive_input/#{name}", controllers: controllers) do
    UI::SensitiveInputComponent.new(name: "api_key", label: "API key", value: "s3cret", copyable: true)
      .render_in(ActionController::Base.new.view_context)
  end
end

class SensitiveInputCopySystemTest < BrowserTestCase
  def open_with_clipboard(answer)
    visit_scenario("sensitive_input/copyable")
    page.execute_script(<<~JS)
      window.__copied = []
      Object.defineProperty(navigator, "clipboard", { configurable: true, value: {
        writeText: (text) => { window.__copied.push(text); return Promise.#{answer} }
      } })
    JS
  end

  def input = find_field("API key")

  def copy = find("button[aria-label='Copy API key']", exact_text: "Copy")

  def test_enter_copies_the_value_without_showing_it
    open_with_clipboard("resolve()")
    3.times { press(:Tab) }

    assert_equal copy, page.evaluate_script("document.activeElement")
    press(:Enter)

    assert_selector "[role=status]", exact_text: "Copied API key to the clipboard"
    assert_equal ["s3cret"], page.evaluate_script("window.__copied")
    assert_equal "password", input[:type]
    assert_selector "button[aria-label='Show API key']"
  end

  # The browser doesn't let anyone copy out of a masked field, so that is what the message says.
  def test_a_failed_copy_says_to_show_the_value_first
    open_with_clipboard("reject(new Error('denied'))")
    copy.click

    assert_selector "[role=alert]",
      exact_text: "Couldn't copy API key. Show it, then use your browser or device copy command."
    assert_equal "password", input[:type]
    assert_equal input, page.evaluate_script("document.activeElement")
  end

  def test_the_messages_never_hold_the_secret
    %w[resolve() reject()].each do |answer|
      open_with_clipboard(answer)
      copy.click

      assert_selector "[role=status], [role=alert]", text: "API key"
      assert_no_text "s3cret"
    end
  end

  def test_there_is_no_copy_button_unless_asked_for
    render = ->(**opts) { UI::SensitiveInputComponent.new(name: "key", label: "Key", **opts).render_in(ActionController::Base.new.view_context) }

    assert_includes render.call(copyable: true), "copy#copy"
    refute_includes render.call, "copy"
  end

  def test_without_javascript_there_is_no_copy_button
    visit_scenario("sensitive_input/copyable_without_javascript")

    assert_field "API key", type: "password", with: "s3cret"
    assert_no_selector "button"
  end

  def test_axe_is_clean_after_copying
    open_with_clipboard("resolve()")
    copy.click

    assert_selector "[role=status]", text: "Copied"
    assert_no_stimulus_errors
    assert_axe_clean
  end
end
