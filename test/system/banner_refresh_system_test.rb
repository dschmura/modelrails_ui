# frozen_string_literal: true

require "system_test_helper"
load_component "banner", "banner_component.rb.tt"

BrowserHarness.refreshing_scenario("refresh/banner", controllers: %w[banner]) do
  view = ActionController::Base.new.view_context
  state = {message: "New prices in May", shown: true}.merge(BrowserHarness.server_state || {})
  view.safe_join([
    (UI::BannerComponent.new(state[:message], dismissible: true).render_in(view) if state[:shown]),
    view.tag.p("The page")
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

  private

  def dismiss_the_banner
    visit_scenario("refresh/banner#{guarded}")
    find("button[aria-label=Dismiss]").click

    assert_no_text "New prices in May"
  end
end

class BannerRefreshBesideAGuardSystemTest < BannerRefreshSystemTest
  def guarded = "/guarded"
end
