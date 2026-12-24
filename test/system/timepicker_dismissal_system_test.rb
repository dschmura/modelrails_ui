# frozen_string_literal: true

require "system_test_helper"
load_component "navigation_menu", "navigation_menu_component.rb.tt"
load_component "timepicker", "timepicker_component.rb.tt"

module TimepickerScenario
  module_function

  def add(name)
    BrowserHarness.scenario("timepicker_dismissal/#{name}", controllers: %w[timepicker navigation-menu], modules: %w[overlays/top_layer]) do
      view = ActionController::Base.new.view_context
      picker = UI::TimepickerComponent.new(id: "tp", name: "start_at", label: "Start", value: "09:30").render_in(view)
      yield(view, picker) + view.tag.button("elsewhere", type: "button")
    end
  end
end

TimepickerScenario.add("alone") { |_view, picker| picker }
TimepickerScenario.add("in_a_dialog") { |view, picker| view.tag.dialog(picker) }
TimepickerScenario.add("in_a_flyout") do |view, picker|
  UI::NavigationMenuComponent.new.render_in(view) { |nav| nav.with_item(label: "Products") { picker } }
end

# Leaving the time picker without the mouse.
class TimepickerDismissalSystemTest < BrowserTestCase
  def test_escape_closes_it_and_returns_focus_to_the_button
    visit_scenario("timepicker_dismissal/alone")
    open_with_the_keyboard
    press :Tab

    assert_equal "Hour", focused
    press :Escape

    assert_closed
    assert_equal "Start, 09:30", focused
  end

  def test_escape_closes_it_when_focus_is_nowhere
    visit_scenario("timepicker_dismissal/alone")
    open_with_the_keyboard
    find("#tp-hint").click

    assert_open
    press :Escape

    assert_closed
  end

  def test_escape_in_a_dialog_closes_the_picker_and_then_the_dialog
    visit_scenario("timepicker_dismissal/in_a_dialog")
    find("dialog", visible: :all).execute_script("this.showModal()")
    open_with_the_keyboard
    press :Tab
    press :Escape

    assert_closed
    assert_selector "dialog[open]"
    press :Escape

    assert_no_selector "dialog[open]", visible: :all
  end

  # Safari doesn't focus a button on click, and neither does a click from a script.
  def test_escape_in_a_flyout_closes_only_the_picker
    visit_scenario("timepicker_dismissal/in_a_flyout")
    find_button("Products").execute_script("this.focus()")
    press :Enter
    find("#tp-trigger").execute_script("this.click()")

    assert_open
    press :Escape

    assert_closed
    assert_selector "nav button[aria-expanded=true]", text: "Products"
    press :Escape

    assert_selector "nav button[aria-expanded=false]", text: "Products"
  end

  # The click leaves focus on whatever the picker is in.
  %w[flyout dialog].each do |place|
    define_method(:"test_escape_after_a_click_on_the_hint_in_a_#{place}_closes_only_the_picker") do
      visit_scenario("timepicker_dismissal/in_a_#{place}")
      open_the place
      open_with_the_keyboard
      find("#tp-hint").click
      press :Escape

      assert_closed
      assert_selector OPEN.fetch(place)
      press :Escape

      assert_no_selector OPEN.fetch(place), visible: :all
    end
  end

  def test_tabbing_away_closes_it
    visit_scenario("timepicker_dismissal/alone")
    open_with_the_keyboard
    press :Tab
    press :Tab

    assert_equal "Minute", focused
    assert_open
    press :Tab

    assert_closed
    assert_equal "elsewhere", focused
  end

  # The page's focusable <main> takes focus from a click on the hint.
  def test_a_click_on_the_hint_leaves_it_open
    visit_scenario("timepicker_dismissal/alone")
    open_with_the_keyboard
    press :Tab
    find("#tp-hint").click

    assert page.evaluate_script("document.activeElement.matches('main')")
    assert_open
  end

  # Closing the panel moves this page, as it can in a browser without CSS anchor positioning.
  def test_the_first_click_below_the_open_panel_works
    visit_scenario("timepicker_dismissal/alone")
    page.execute_script("document.head.insertAdjacentHTML('beforeend', '<style>[data-open=false] { display: none }</style>')")
    page.execute_script("document.querySelector('main > button').addEventListener('click', ({ target }) => target.textContent = 'clicked')")
    open_with_the_keyboard
    find_button("elsewhere").click

    assert_button "clicked"
    assert_closed
  end

  private

  OPEN = {"flyout" => "nav button[aria-expanded=true]", "dialog" => "dialog[open]"}.freeze
  private_constant :OPEN

  def open_the(place)
    return find("dialog", visible: :all).execute_script("this.showModal()") if place == "dialog"

    find_button("Products").execute_script("this.focus()")
    press :Enter
  end

  def open_with_the_keyboard
    find("#tp-trigger").execute_script("this.focus()")
    press :Enter

    assert_open
  end

  def focused = page.evaluate_script("document.activeElement.getAttribute('aria-label') || document.activeElement.textContent.trim()")

  # The panel is closed by a class, and this page has no stylesheet.
  def assert_open
    assert_selector "#tp-trigger[aria-expanded=true]"
    assert_selector "#tp-popover[data-open=true]"
  end

  def assert_closed
    assert_no_selector "#tp-popover[data-open=true]"
    assert_selector "#tp-trigger[aria-expanded=false]"
  end
end
