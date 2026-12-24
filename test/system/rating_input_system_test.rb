# frozen_string_literal: true

require "system_test_helper"
load_component "rating_input", "rating_input_component.rb.tt"

BrowserHarness.scenario("rating_input", controllers: %w[rating]) do
  view = ActionController::Base.new.view_context
  rating = UI::RatingInputComponent.new(value: 1, name: "review[rating]", label: "Quality").render_in(view)
  view.tag.form(view.safe_join([rating, view.tag.button("Save")]))
end

class RatingInputSystemTest < BrowserTestCase
  def setup
    super
    visit_scenario("rating_input")
  end

  def star(index) = find("button[aria-label='Rate #{index} of 5']")

  def tab_to_star(index)
    index.times { press(:Tab) }

    assert_equal star(index)["aria-label"], page.evaluate_script("document.activeElement.ariaLabel")
  end

  def filled = all("button.text-warning-icon").size

  def pressed = all("button[aria-pressed=true]").map { |button| button["aria-label"] }

  def submitted = page.evaluate_script("new FormData(document.forms[0]).getAll('review[rating]')")

  def test_the_servers_rating_is_the_pressed_star
    assert_equal [1, ["Rate 1 of 5"], ["1"]], [filled, pressed, submitted]
  end

  {Enter: "enter", Space: "space"}.each do |key, name|
    define_method(:"test_choosing_with_#{name}_changes_the_stars_the_pressed_star_and_the_value") do
      tab_to_star(4)
      press(key)

      assert_selector "button[aria-pressed=true]", count: 1
      assert_selector "button[aria-label='Rate 4 of 5'][aria-pressed=true]"
      assert_equal [4, ["4"]], [filled, submitted]
      assert_equal "Rate 4 of 5", page.evaluate_script("document.activeElement.ariaLabel")
    end
  end

  def test_choosing_fewer_stars_empties_the_rest
    tab_to_star(4)
    press(:Enter)

    assert_selector "button[aria-label='Rate 4 of 5'][aria-pressed=true]"
    2.times { page.driver.browser.keyboard.type([:shift, :Tab]) }
    press(:Enter)

    assert_no_selector "button[aria-label='Rate 4 of 5'][aria-pressed=true]"
    assert_equal [2, ["Rate 2 of 5"], ["2"]], [filled, pressed, submitted]
  end

  def test_hovering_previews_without_choosing
    star(5).hover

    assert_selector "button.text-warning-icon", count: 5
    assert_equal [["Rate 1 of 5"], ["1"]], [pressed, submitted]
    find_button("Save").hover

    assert_selector "button.text-warning-icon", count: 1
  end

  def test_axe_is_clean_after_choosing
    tab_to_star(3)
    press(:Enter)

    assert_axe_clean
    assert_no_stimulus_errors
  end
end
