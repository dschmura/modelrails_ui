# frozen_string_literal: true

require "system_test_helper"
load_component "hover_card", "hover_card_component.rb.tt"

BrowserHarness.scenario("hover_card/basic", controllers: %w[floating], modules: %w[overlays/top_layer]) do
  view = ActionController::Base.new.view_context
  card = UI::HoverCardComponent.new(id: "x").render_in(view) do |c|
    c.with_trigger { view.link_to("Kim", "#kim") }
    view.link_to("View profile", "#profile")
  end
  card + view.tag.button("elsewhere", type: "button")
end

# The card is hidden by a class, and this page has no stylesheet, so these read data-state.
class HoverCardSystemTest < BrowserTestCase
  def setup
    super
    visit_scenario("hover_card/basic")
  end

  def test_the_mouse_passing_over_leaves_a_card_with_focus_in_it_open
    find_link("Kim").execute_script("this.focus()")
    press :Tab

    assert_equal "View profile", focused
    pass_over_with_the_mouse

    assert_open
    assert_equal "View profile", focused
  end

  def test_the_mouse_passing_over_leaves_a_card_the_keyboard_opened_open
    press :Tab

    assert_equal "Kim", focused
    pass_over_with_the_mouse

    assert_open
  end

  def test_focus_leaving_still_closes_it
    find_link("Kim").execute_script("this.focus()")
    press :Tab
    pass_over_with_the_mouse
    press :Tab

    assert_equal "elsewhere", focused
    assert_closed
  end

  # The clicked link has focus, but the mouse is done with it.
  def test_the_mouse_leaving_after_a_click_on_the_trigger_closes_it
    click_link "Kim"

    assert_open
    find_button("elsewhere").hover

    assert_closed
  end

  def test_the_mouse_leaving_after_a_click_inside_closes_it
    find_link("Kim").hover

    assert_open
    click_link "View profile"

    assert_equal "View profile", focused
    find_button("elsewhere").hover

    assert_closed
  end

  private

  def pass_over_with_the_mouse
    find_link("Kim").hover
    find_button("elsewhere").hover
    sleep 0.3 # longer than the delay before a card the mouse left closes
  end

  def focused = page.evaluate_script("document.activeElement.textContent.trim()")

  def assert_open = assert_selector("[data-controller=floating][data-state=open]")

  def assert_closed = assert_selector("[data-controller=floating][data-state=closed]")
end
