# frozen_string_literal: true

require "system_test_helper"
load_component "carousel", "carousel_component.rb.tt"

BrowserHarness.scenario("carousel/reduced_motion", controllers: %w[carousel]) do
  UI::CarouselComponent.new(autoplay: 300).render_in(ActionController::Base.new.view_context) do |carousel|
    %w[One Two Three].each { |text| carousel.with_slide { text } }
  end
end

class CarouselReducedMotionSystemTest < BrowserTestCase
  def teardown
    prefer_motion("no-preference")
    super
  end

  def prefer_motion(value)
    page.driver.browser.page.command("Emulation.setEmulatedMedia", features: [{name: "prefers-reduced-motion", value: value}])
  end

  def position = page.evaluate_script("document.querySelector('[data-carousel-target=status]').textContent")

  # Three slides are back at the first after three turns of the timer, so look often.
  def positions_over_a_second = Array.new(10) { sleep(0.1) && position }.uniq

  def open_carousel(motion)
    prefer_motion(motion)
    visit_scenario("carousel/reduced_motion")
  end

  def test_it_starts_still_and_its_button_says_so
    open_carousel("reduce")

    assert_selector "button[aria-label=Play]"
    assert_equal ["1 / 3"], positions_over_a_second
    assert_no_stimulus_errors
  end

  def test_its_button_plays_and_pauses_it
    open_carousel("reduce")
    find("button[aria-label=Play]").click

    assert_selector "button[aria-label=Pause]"
    assert_operator positions_over_a_second.size, :>, 1
    find("button[aria-label=Pause]").click

    assert_selector "button[aria-label=Play]"
    assert_equal [position], positions_over_a_second
  end

  def test_without_the_setting_it_starts_moving
    open_carousel("no-preference")

    assert_selector "button[aria-label=Pause]"
    assert_operator positions_over_a_second.size, :>, 1
  end
end
