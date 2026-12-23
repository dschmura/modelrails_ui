# frozen_string_literal: true

require "system_test_helper"
load_component "carousel", "carousel_component.rb.tt"

BrowserHarness.refreshing_scenario("refresh/carousel", controllers: %w[carousel]) do
  view = ActionController::Base.new.view_context
  state = {slides: %w[One Two Three], autoplay: 0}.merge(BrowserHarness.server_state || {})
  UI::CarouselComponent.new(autoplay: state[:autoplay]).render_in(view) do |carousel|
    state[:slides].each { |text| carousel.with_slide { text } }
  end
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
