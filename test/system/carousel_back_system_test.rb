# frozen_string_literal: true

require "system_test_helper"
load_component "carousel", "carousel_component.rb.tt"

BrowserHarness.refreshing_scenario("carousel/back", controllers: %w[carousel]) do
  UI::CarouselComponent.new.render_in(ActionController::Base.new.view_context) do |carousel|
    %w[One Two Three].each { |text| carousel.with_slide { text } }
  end
end

class CarouselBackSystemTest < BrowserTestCase
  def guarded = ""

  def next_slide = find("button[aria-label='Next slide']").click

  def carousel_state
    page.evaluate_script(<<~JS)
      [document.querySelector("[data-carousel-target=track]").style.transform,
       Array.from(document.querySelectorAll("[data-carousel-target=dots] button")).findIndex((dot) => dot.getAttribute("aria-current") === "true"),
       document.querySelector("[data-carousel-target=status]").textContent]
    JS
  end

  def test_the_back_button_returns_to_the_slide_with_the_position_that_goes_with_it
    visit_scenario("carousel/back#{guarded}")
    next_slide
    leave_and_come_back

    assert_equal ["translateX(-100%)", 1, "2 / 3"], carousel_state
    next_slide

    assert_equal ["translateX(-200%)", 2, "3 / 3"], carousel_state
    assert_no_stimulus_errors
  end

  def test_the_position_survives_a_refresh_and_then_the_back_button
    visit_scenario("carousel/back#{guarded}")
    next_slide
    refresh_page
    leave_and_come_back

    assert_equal ["translateX(-100%)", 1, "2 / 3"], carousel_state
  end
end

class CarouselBackBesideAGuardSystemTest < CarouselBackSystemTest
  def guarded = "/guarded"
end
