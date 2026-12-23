# frozen_string_literal: true

require "system_test_helper"
load_component "carousel", "carousel_component.rb.tt"
load_component "banner", "banner_component.rb.tt"

BrowserHarness.refreshing_scenario("refresh/carousel", controllers: %w[carousel]) do
  view = ActionController::Base.new.view_context
  state = {slides: %w[One Two Three], autoplay: 0}.merge(BrowserHarness.server_state || {})
  UI::CarouselComponent.new(autoplay: state[:autoplay]).render_in(view) do |carousel|
    state[:slides].each { |text| carousel.with_slide { text } }
  end
end

BrowserHarness.refreshing_scenario("refresh/banner", controllers: %w[banner]) do
  view = ActionController::Base.new.view_context
  state = {message: "New prices in May", shown: true}.merge(BrowserHarness.server_state || {})
  view.safe_join([
    (UI::BannerComponent.new(state[:message], dismissible: true).render_in(view) if state[:shown]),
    view.tag.p("The page")
  ].compact)
end

class CarouselRefreshSystemTest < BrowserTestCase
  def guarded = ""

  def open_carousel(**state)
    BrowserHarness.server_state = state
    visit_scenario("refresh/carousel#{guarded}")
  end

  def next_slide = find("button[aria-label='Next slide']").click

  def carousel_state
    page.evaluate_script(<<~JS)
      [document.querySelector("[data-carousel-target=track]").style.transform,
       Array.from(document.querySelectorAll("[data-carousel-target=dots] button")).findIndex((dot) => dot.getAttribute("aria-current") === "true"),
       document.querySelector("[data-carousel-target=status]").textContent]
    JS
  end

  def test_the_slide_the_dot_and_the_status_stay_together
    open_carousel
    next_slide
    refresh_page

    assert_equal ["translateX(-100%)", 1, "2 / 3"], carousel_state
  end

  def test_the_last_slide_shows_when_the_visitors_slide_is_gone
    open_carousel
    2.times { next_slide }
    refresh_page(slides: %w[One Two])

    assert_equal ["translateX(-100%)", 1, "2 / 2"], carousel_state
  end

  def test_a_paused_carousel_stays_paused
    open_carousel(autoplay: 60_000)
    find("button[aria-label=Pause]").click
    refresh_page

    assert_selector "button[aria-label=Play]"
    assert_equal "polite", find("[data-carousel-target=status]", visible: :all)["aria-live"]
    assert_no_stimulus_errors
  end
end

class CarouselRefreshBesideAGuardSystemTest < CarouselRefreshSystemTest
  def guarded = "/guarded"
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
