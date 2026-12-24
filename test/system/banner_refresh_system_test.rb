# frozen_string_literal: true

require "system_test_helper"
load_component "banner", "banner_component.rb.tt"

BrowserHarness.refreshing_scenario("refresh/banner", controllers: %w[banner]) do
  view = ActionController::Base.new.view_context
  state = {message: "New prices in May", shown: true}.merge(BrowserHarness.server_state || {})
  view.safe_join([
    view.tag.button("First"),
    (UI::BannerComponent.new(state[:message], dismissible: true).render_in(view) if state[:shown]),
    (view.tag.span(state[:note]) if state[:note]),
    view.tag.p("The page"),
    view.tag.button("Next")
  ].compact)
end

class BannerRefreshSystemTest < BrowserTestCase
  def guarded = ""

  def test_a_dismissed_banner_stays_dismissed
    dismiss_the_banner
    2.times { refresh_page }

    assert_text "The page"
    assert_no_text "New prices in May"
  end

  def test_a_banner_with_a_new_message_shows
    dismiss_the_banner
    refresh_page(message: "Payment failed")

    assert_text "Payment failed"
  end

  def test_the_server_can_still_remove_a_dismissed_banner
    dismiss_the_banner
    refresh_page(shown: false)

    assert_no_selector "[role=region]", visible: :all
    assert_no_stimulus_errors
  end

  def test_tab_goes_on_from_the_banner_after_a_refresh_and_leaves_only_the_servers_page
    dismiss_with_the_keyboard
    2.times { refresh_page }
    press(:Tab)

    assert_equal "Next", page.evaluate_script("document.activeElement.textContent")
    page.evaluate_async_script("setTimeout(arguments[0], 20)")

    assert_empty places
    assert_no_stimulus_errors
  end

  # The refresh turns the empty place into the server's own element, which must not go with it.
  def test_something_new_in_the_place_of_the_banner_stays
    dismiss_with_the_keyboard
    refresh_page(note: "All paid")

    assert_text "All paid"
    leave_and_come_back

    assert_text "All paid"
    assert_empty places
  end

  def test_the_page_turbo_keeps_for_the_back_button_has_no_empty_place
    dismiss_with_the_keyboard

    assert_equal 1, places.size
    page.execute_script("document.dispatchEvent(new CustomEvent('turbo:before-cache'))")

    assert_empty places
    leave_and_come_back

    assert_text "The page"
    assert_empty places
    assert_no_stimulus_errors
  end

  private

  def places = page.evaluate_script("Array.from(document.querySelectorAll('main span:empty, main [tabindex]'), (place) => place.outerHTML)")

  def dismiss_with_the_keyboard
    visit_scenario("refresh/banner#{guarded}")
    press(:Tab) until page.evaluate_script("document.activeElement.ariaLabel") == "Dismiss"
    press(:Enter)

    assert_no_text "New prices in May"
  end

  def dismiss_the_banner
    visit_scenario("refresh/banner#{guarded}")
    find("button[aria-label=Dismiss]").click

    assert_no_text "New prices in May"
  end
end

class BannerRefreshBesideAGuardSystemTest < BannerRefreshSystemTest
  def guarded = "/guarded"
end
