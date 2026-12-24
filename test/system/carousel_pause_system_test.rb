# frozen_string_literal: true

require "system_test_helper"
load_component "carousel", "carousel_component.rb.tt"

BrowserHarness.refreshing_scenario("carousel/pause", controllers: %w[carousel]) do
  view = ActionController::Base.new.view_context
  carousel = UI::CarouselComponent.new(autoplay: 300).render_in(view) do |c|
    %w[One Two Three].each { |text| c.with_slide { text } }
  end
  view.safe_join([carousel, view.tag.button("After", type: "button")])
end

class CarouselPauseSystemTest < BrowserTestCase
  def setup
    super
    visit_scenario("carousel/pause")
  end

  def position = page.evaluate_script("document.querySelector('[data-carousel-target=status]').textContent")

  def move_mouse_away = page.driver.browser.mouse.move(x: 1100, y: 850)

  def wait_for_autoplay
    before = position
    Timeout.timeout(5) { sleep 0.02 while position == before }
  end

  # Three slides are back at the first after three turns of the timer, so look often.
  def positions_over_a_second = Array.new(10) { sleep(0.1) && position }.uniq

  def tab_to(label)
    Timeout.timeout(5) do
      press(:Tab) until page.evaluate_script("document.activeElement.getAttribute('aria-label')") == label
    end
  end

  def test_pause_from_the_keyboard_holds_after_focus_moves_on
    wait_for_autoplay
    tab_to("Pause")
    press(:Enter)
    find_button("After").click

    assert_equal [position], positions_over_a_second
    assert_selector "button[aria-label=Play]"
  end

  def test_pause_from_the_mouse_holds_after_the_mouse_leaves
    wait_for_autoplay
    find("button[aria-label=Pause]").click
    move_mouse_away

    assert_equal [position], positions_over_a_second
    assert_selector "button[aria-label=Play]"
  end

  def test_a_paused_carousel_moves_again_after_play
    find("button[aria-label=Pause]").click
    find("button[aria-label=Play]").click

    assert_selector "button[aria-label=Pause]"
    wait_for_autoplay
  end

  def test_a_paused_carousel_is_still_paused_after_the_back_button
    find("button[aria-label=Pause]").click
    leave_and_come_back

    assert_equal [position], positions_over_a_second
    assert_selector "button[aria-label=Play]"
    assert_no_stimulus_errors
  end
end
