# frozen_string_literal: true

require "system_test_helper"
load_component "carousel", "carousel_component.rb.tt"

BrowserHarness.scenario("carousel/focus", controllers: %w[carousel]) do
  view = ActionController::Base.new.view_context
  carousel = UI::CarouselComponent.new(autoplay: 300).render_in(view) do |c|
    %w[One Two Three].each { |text| c.with_slide { text } }
  end
  view.safe_join([view.tag.button("Before", type: "button"), carousel])
end

class CarouselFocusSystemTest < BrowserTestCase
  def setup
    super
    visit_scenario("carousel/focus")
    find_button("Before").click
  end

  def position = page.evaluate_script("document.querySelector('[data-carousel-target=status]').textContent")

  def move_mouse_away = page.driver.browser.mouse.move(x: 1100, y: 850)

  def must_move
    before = position
    Timeout.timeout(5) { sleep 0.02 while position == before }
  end

  # Three slides are back at the first after three turns of the timer, so look often.
  def positions_over_a_second = Array.new(10) { sleep(0.1) && position }.uniq

  def test_it_holds_still_when_the_mouse_leaves_with_focus_inside
    press(:Tab)
    find("[data-carousel-target=pause]").hover
    move_mouse_away

    assert_equal "Previous slide", page.evaluate_script("document.activeElement.getAttribute('aria-label')")
    assert_equal [position], positions_over_a_second
  end

  def test_it_holds_still_when_focus_leaves_with_the_mouse_over_it
    press(:Tab)
    find("[data-carousel-target=pause]").hover
    press(%i[Shift Tab])

    assert_equal "Before", page.evaluate_script("document.activeElement.textContent")
    assert_equal [position], positions_over_a_second
  end

  # What a window switch sends: focus has no next place, and the button is still the active element.
  # A headless browser's window never loses focus, so this can't be the real thing.
  def test_it_holds_still_when_the_person_switches_to_another_window
    press(:Tab)
    page.execute_script('document.activeElement.dispatchEvent(new FocusEvent("focusout", { bubbles: true }))')

    assert_equal [position], positions_over_a_second
  end

  def test_it_moves_again_once_both_have_left
    press(:Tab)
    find("[data-carousel-target=pause]").hover
    move_mouse_away
    press(%i[Shift Tab])

    must_move
  end

  def test_it_moves_again_when_the_mouse_leaves_and_focus_was_never_inside
    find("[data-carousel-target=pause]").hover

    assert_equal [position], positions_over_a_second
    move_mouse_away

    must_move

    assert_no_stimulus_errors
  end
end
