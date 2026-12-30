# frozen_string_literal: true

require "system_test_helper"
load_component "toaster", "toaster_component.rb.tt"

BrowserHarness.scenario("toaster", controllers: %w[toaster]) do
  view = ActionController::Base.new.view_context
  toaster = UI::ToasterComponent.new.render_in(view) do |stack|
    stack.with_toast(message: "Saved", duration: 1500)
    stack.with_toast(message: "Copied", duration: 1500)
  end
  view.safe_join([view.tag.button("Before"), toaster])
end

# No stylesheet here, so a toast that has gone is one marked closed: the end of its fade removes it.
class ToasterSystemTest < BrowserTestCase
  # A toast is marked closed until it opens, so wait, or one that hasn't opened looks gone.
  def open_page
    visit_scenario("toaster")
    all("[data-toaster-target=toast][data-open=true]", count: 2)
  end

  def toast(message) = find("[data-toaster-target=toast]", text: message)

  def focused_toast = page.evaluate_script("document.activeElement.closest('[data-toaster-target=toast]')?.innerText.trim()")

  def assert_gone(message) = assert_selector("[data-toaster-target=toast][data-open=false]", text: message)

  # The other toast has the same duration, so once it has gone this one is staying.
  def assert_staying(message, once_gone:)
    assert_gone once_gone
    assert_selector "[data-toaster-target=toast][data-open=true]", text: message
  end

  def test_a_toast_goes_after_its_time
    open_page

    assert_gone "Saved"
    assert_gone "Copied"
  end

  def test_a_toast_stays_while_its_button_has_focus_and_goes_afterwards
    open_page
    press(:Tab) until focused_toast == "Saved"

    assert_staying "Saved", once_gone: "Copied"
    press([:shift, :Tab])

    assert_gone "Saved"
  end

  def test_a_toast_stays_while_the_mouse_is_on_it_and_goes_afterwards
    open_page
    toast("Copied").hover

    assert_staying "Copied", once_gone: "Saved"
    find_button("Before").hover

    assert_gone "Copied"
  end

  def test_a_toast_with_focus_stays_when_the_mouse_leaves_it
    open_page
    press(:Tab) until focused_toast == "Copied"
    toast("Copied").hover
    find_button("Before").hover

    assert_staying "Copied", once_gone: "Saved"
    press([:shift, :Tab])

    assert_gone "Copied"
  end

  # Only the time that was left, not the whole of it again.
  def test_a_toast_goes_on_from_where_it_stopped
    open_page
    page.execute_script("window.dispatchEvent(new CustomEvent('toaster:add', { detail: { message: 'Long', duration: 60000 } }))")

    assert_selector "[data-toaster-target=toast][data-open=true]", text: "Long"
    page.execute_script(<<~JS)
      window.__delays = []
      const original = window.setTimeout
      window.setTimeout = (callback, delay, ...rest) => { window.__delays.push(delay); return original(callback, delay, ...rest) }
    JS

    assert_gone "Saved"
    press(:Tab) until focused_toast == "Long"
    press([:shift, :Tab])

    assert_operator page.evaluate_script("window.__delays.at(-1)"), :<, 59_000
  end

  def test_a_toast_whose_stack_moved_while_the_mouse_was_on_it_still_goes
    open_page
    toast("Copied").hover
    page.execute_script("window.__stack = document.querySelector('[data-controller=toaster]'); window.__stack.remove()")
    find_button("Before").hover
    page.execute_script("document.querySelector('main').append(window.__stack)")

    assert_gone "Copied"
  end

  def test_the_stack_stays_the_live_region
    open_page
    press(:Tab) until focused_toast == "Saved"

    assert_selector "[data-controller=toaster][role=status][aria-live=polite]"
    assert_axe_clean
    assert_no_stimulus_errors
  end

  def errors_after_adding(detail)
    open_page
    page.execute_script("window.dispatchEvent(new CustomEvent('toaster:add', { detail: arguments[0] }))", detail)
    page.evaluate_script("window.__stimulusErrors").join
  end

  def test_an_event_with_variant_says_to_write_severity
    errors = errors_after_adding(message: "Late", variant: "destructive")

    assert_includes errors, 'toaster: use severity: "danger" instead of variant: "destructive"'
    assert_no_selector "[data-toaster-target=toast]", text: "Late"
  end

  def test_an_event_with_a_variant_it_never_had_lists_the_severities
    errors = errors_after_adding(message: "Late", variant: "bogus")

    assert_includes errors, 'toaster: use severity: instead of variant: "bogus". Severities: default, info, success, warning, danger'
  end

  def test_an_event_with_severity_destructive_says_to_write_danger
    errors = errors_after_adding(message: "Late", severity: "destructive")

    assert_includes errors, 'toaster: use severity: "danger" instead of severity: "destructive"'
  end

  def test_an_event_with_a_flash_key_still_shows_its_toast
    assert_empty errors_after_adding(message: "Late", severity: "error")

    assert_selector "[data-toaster-target=toast][role=alert]", text: "Late"
  end
end
