# frozen_string_literal: true

require "system_test_helper"
load_component "speed_dial", "speed_dial_component.rb.tt"

BrowserHarness.scenario("speed_dial/basic", controllers: %w[speed-dial]) do
  view = ActionController::Base.new.view_context
  dial = UI::SpeedDialComponent.new.render_in(view) do |speed_dial|
    speed_dial.with_action(label: "New document", href: "#new")
    speed_dial.with_action(label: "Upload")
  end
  dial + view.tag.button("elsewhere", type: "button") + view.tag.dialog(view.tag.button("Got it", type: "button"))
end

# A speed dial with real keys.
class SpeedDialSystemTest < BrowserTestCase
  def setup
    super
    visit_scenario("speed_dial/basic")
  end

  def test_escape_closes_it_and_returns_focus_to_the_button
    open_with_the_keyboard
    find_link("New document").execute_script("this.focus()")
    press :Escape

    assert_closed
    assert_equal "Open actions", focused
  end

  def test_escape_closes_it_and_leaves_focus_that_is_elsewhere
    open_with_the_keyboard
    find_button("elsewhere").execute_script("this.focus()")
    press :Escape

    assert_closed
    assert_equal "elsewhere", focused
  end

  def test_escape_closes_a_dialog_on_top_of_it_first
    open_with_the_keyboard
    find("dialog", visible: :all).execute_script("this.showModal()")

    assert_button "Got it"
    press :Escape

    assert_no_selector "dialog[open]", visible: :all
    assert_open
    press :Escape

    assert_closed
  end

  def test_tab_goes_from_the_button_through_the_actions
    open_with_the_keyboard
    press :Tab

    assert_equal "New document", focused
    press :Tab

    assert_equal "Upload", focused
    press :Tab

    assert_equal "elsewhere", focused
  end

  def test_tabbing_out_closes_it
    open_with_the_keyboard
    2.times { press :Tab }

    assert_equal "Upload", focused
    assert_open
    press :Tab

    assert_closed
    assert_equal "elsewhere", focused
  end

  # The page's focusable <main> takes focus from a press between the actions.
  def test_focus_going_to_what_is_around_it_leaves_it_open
    open_with_the_keyboard
    find("main").execute_script("this.focus()")

    assert_open
  end

  def test_a_dialog_opening_on_top_leaves_it_open_and_gives_focus_back
    open_with_the_keyboard
    press :Tab
    find("dialog", visible: :all).execute_script("this.showModal()")

    assert_button "Got it"
    press :Escape

    assert_no_selector "dialog[open]", visible: :all
    assert_open
    assert_equal "New document", focused
  end

  private

  def open_with_the_keyboard
    find("[data-speed-dial-target=fab]").execute_script("this.focus()")
    press :Enter

    assert_open
  end

  def focused = page.evaluate_script("document.activeElement.getAttribute('aria-label') || document.activeElement.textContent.trim()")

  def assert_open
    assert_selector "[data-speed-dial-target=fab][aria-expanded=true]"
    assert_link "New document"
  end

  def assert_closed
    assert_no_link "New document"
    assert_selector "[data-speed-dial-target=fab][aria-expanded=false]"
  end
end
