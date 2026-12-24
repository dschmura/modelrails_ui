# frozen_string_literal: true

require "system_test_helper"
load_component "toaster", "toaster_component.rb.tt"

BrowserHarness.refreshing_scenario("refresh/toaster", controllers: %w[toaster]) do
  view = ActionController::Base.new.view_context
  toasts = BrowserHarness.server_state || {}
  toaster = UI::ToasterComponent.new.render_in(view) do |stack|
    toasts.each { |message, duration| stack.with_toast(message: message, duration: duration) }
  end
  view.safe_join([view.tag.button("Before"), toaster])
end

# No stylesheet here, so a toast is showing when it is marked open: that is what makes it visible.
class ToasterRefreshSystemTest < BrowserTestCase
  def guarded = ""

  def open_page(toasts = {})
    BrowserHarness.server_state = toasts
    visit_scenario("refresh/toaster#{guarded}")

    toasts.each_key { |message| assert_showing message }
  end

  def assert_showing(message)
    assert_selector "[data-toaster-target=toast][data-open=true]", text: message
  end

  def assert_gone(message)
    assert_no_selector "[data-toaster-target=toast][data-open=true]", text: message
  end

  # As the end of the fade would, for a toast on its way out.
  def end_the_fade
    page.execute_script("document.querySelectorAll('[data-open=false]').forEach((toast) => toast.dispatchEvent(new Event('transitionend')))")
  end

  def test_a_toast_that_arrives_with_a_refresh_shows_and_goes_after_its_time
    open_page
    refresh_page("Saved" => 700)

    assert_showing "Saved"
    assert_gone "Saved"
    assert_no_stimulus_errors
  end

  def test_a_toast_the_server_still_sends_stays_visible_and_goes_after_its_time
    open_page("Saved" => 1500)
    refresh_page

    assert_showing "Saved"
    assert_gone "Saved"
  end

  def test_no_toast_is_left_invisible_but_reachable
    open_page("Saved" => 0)
    refresh_page("Saved" => 0, "Sent" => 0)

    assert_showing "Saved"
    assert_showing "Sent"
    assert_no_selector "[data-toaster-target=toast][data-open=false]", visible: :all
  end

  def test_a_new_message_in_an_old_toasts_place_gets_its_own_time
    open_page("Saved" => 1500)
    refresh_page("Sent" => 0)
    sleep 1.6

    assert_showing "Sent"
  end

  def test_a_new_message_shows_in_the_place_of_a_toast_that_was_going
    open_page("Saved" => 0)
    find("button[aria-label=Dismiss]").click

    assert_gone "Saved"
    refresh_page("Sent" => 0)

    assert_showing "Sent"
    page.execute_script("document.querySelector('[data-toaster-target=toast]').dispatchEvent(new Event('transitionend'))")

    assert_showing "Sent"
  end

  def test_a_dismissed_toast_stays_dismissed_while_it_fades
    open_page("Saved" => 0)
    find("button[aria-label=Dismiss]").click
    refresh_page
    end_the_fade

    assert_no_text "Saved"
  end

  def test_a_toast_added_in_the_browser_shows_once
    open_page
    page.execute_script("window.dispatchEvent(new CustomEvent('toaster:add', { detail: { message: 'Copied', duration: 700 } }))")

    assert_showing "Copied"
    assert_gone "Copied"
  end
end

class ToasterRefreshBesideAGuardSystemTest < ToasterRefreshSystemTest
  def guarded = "/guarded"
end
