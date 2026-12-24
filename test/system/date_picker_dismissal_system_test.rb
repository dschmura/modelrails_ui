# frozen_string_literal: true

require "system_test_helper"
load_component "calendar", "calendar_component.rb.tt"
load_component "date_picker", "date_picker_component.rb.tt"
load_component "navigation_menu", "navigation_menu_component.rb.tt"

module DatePickerScenario
  module_function

  def add(name)
    BrowserHarness.scenario("date_picker_dismissal/#{name}", controllers: %w[date-picker calendar navigation-menu],
      modules: %w[overlays/top_layer keyboard/keyboard_nav]) do
      view = ActionController::Base.new.view_context
      picker = UI::DatePickerComponent.new(id: "dp", name: "due_on", label: "Due date", format: :iso, value: Date.new(2026, 9, 3)).render_in(view)
      yield(view, picker) + view.tag.button("elsewhere", type: "button")
    end
  end
end

DatePickerScenario.add("alone") { |_view, picker| picker }
DatePickerScenario.add("in_a_dialog") { |view, picker| view.tag.dialog(picker) }
DatePickerScenario.add("in_a_flyout") do |view, picker|
  UI::NavigationMenuComponent.new.render_in(view) { |nav| nav.with_item(label: "Products") { picker } }
end

# Leaving the calendar without the mouse.
class DatePickerDismissalSystemTest < BrowserTestCase
  # "calendar" is the first control in the panel.
  %w[field button calendar].each do |place|
    define_method(:"test_escape_on_the_#{place}_in_a_flyout_closes_only_the_calendar") do
      visit_scenario("date_picker_dismissal/in_a_flyout")
      find_button("Products").execute_script("this.focus()")
      press :Enter
      open_with_the_keyboard
      find(PLACES.fetch(place), match: :first).execute_script("this.focus()")
      press :Escape

      assert_closed
      assert_selector "nav button[aria-expanded=true]", text: "Products"
      press :Escape

      assert_selector "nav button[aria-expanded=false]", text: "Products"
    end
  end

  # Safari doesn't focus a button on click, and neither does a click from a script.
  def test_escape_after_a_click_that_does_not_focus_the_button_closes_only_the_calendar
    visit_scenario("date_picker_dismissal/in_a_flyout")
    find_button("Products").execute_script("this.focus()")
    press :Enter
    find("#dp-trigger").execute_script("this.click()")

    assert_open
    press :Escape

    assert_closed
    assert_selector "nav button[aria-expanded=true]", text: "Products"
  end

  # The click leaves focus on whatever the picker is in.
  def test_escape_after_a_click_on_the_hint_in_a_flyout_closes_only_the_calendar
    visit_scenario("date_picker_dismissal/in_a_flyout")
    find_button("Products").execute_script("this.focus()")
    press :Enter
    open_with_the_keyboard
    find("#dp-hint").click
    press :Escape

    assert_closed
    assert_selector "nav button[aria-expanded=true]", text: "Products"
    press :Escape

    assert_selector "nav button[aria-expanded=false]", text: "Products"
  end

  def test_escape_after_a_click_on_the_hint_in_a_dialog_closes_only_the_calendar
    visit_scenario("date_picker_dismissal/in_a_dialog")
    find("dialog", visible: :all).execute_script("this.showModal()")
    open_with_the_keyboard
    find("#dp-hint").click
    press :Escape

    assert_closed
    assert_selector "dialog[open]"
    press :Escape

    assert_no_selector "dialog[open]", visible: :all
  end

  def test_escape_closes_a_dialog_on_top_of_the_calendar_first
    visit_scenario("date_picker_dismissal/alone")
    page.execute_script("document.querySelector('main').insertAdjacentHTML('beforeend', '<dialog id=top>On top</dialog>')")
    open_with_the_keyboard
    find("#top", visible: :all).execute_script("this.showModal()")
    press :Escape

    assert_no_selector "#top[open]", visible: :all
    assert_open
  end

  def test_escape_in_the_field_keeps_focus_there
    visit_scenario("date_picker_dismissal/alone")
    open_with_the_keyboard
    press %i[shift Tab]

    assert_equal "dp-input", focused_id
    press :Escape

    assert_closed
    assert_equal "dp-input", focused_id
  end

  def test_tabbing_out_closes_it
    visit_scenario("date_picker_dismissal/alone")
    open_with_the_keyboard
    3.times { press :Tab }

    assert_equal "3", page.evaluate_script("document.activeElement.textContent.trim()")
    assert_open
    press :Tab

    assert_closed
    assert_equal "elsewhere", page.evaluate_script("document.activeElement.textContent")
  end

  def test_shift_tab_past_the_field_closes_it
    visit_scenario("date_picker_dismissal/in_a_flyout")
    find_button("Products").execute_script("this.focus()")
    press :Enter
    open_with_the_keyboard
    press %i[shift Tab]

    assert_equal "dp-input", focused_id
    assert_open
    press %i[shift Tab]

    assert_closed
    assert_equal "Products", page.evaluate_script("document.activeElement.textContent.trim()")
  end

  # The page's focusable <main> takes focus from a click on the hint.
  def test_a_click_on_the_hint_leaves_it_open
    visit_scenario("date_picker_dismissal/alone")
    open_with_the_keyboard
    find("#dp-hint").click

    assert page.evaluate_script("document.activeElement.matches('main')")
    assert_open
  end

  def test_turning_the_calendar_leaves_it_open
    visit_scenario("date_picker_dismissal/alone")
    open_with_the_keyboard
    press :Tab
    press :Enter

    assert_text "August 2026"
    press :Tab

    assert_open
  end

  # Closing the panel moves this page, as it can in a browser without CSS anchor positioning.
  def test_the_first_click_below_the_open_panel_works
    visit_scenario("date_picker_dismissal/alone")
    page.execute_script("document.head.insertAdjacentHTML('beforeend', '<style>[data-open=false] { display: none }</style>')")
    page.execute_script("document.querySelector('main > button').addEventListener('click', ({ target }) => target.textContent = 'clicked')")
    open_with_the_keyboard
    find_button("elsewhere").click

    assert_button "clicked"
    assert_closed
  end

  private

  PLACES = {"field" => "#dp-input", "button" => "#dp-trigger", "calendar" => "#dp-popover button"}.freeze
  private_constant :PLACES

  def open_with_the_keyboard
    find("#dp-trigger").execute_script("this.focus()")
    press :Enter

    assert_open
  end

  def focused_id = page.evaluate_script("document.activeElement.id")

  # The panel is closed by a class, and this page has no stylesheet.
  def assert_open
    assert_selector "#dp-trigger[aria-expanded=true]"
    assert_selector "#dp-popover[data-open=true]"
  end

  def assert_closed
    assert_no_selector "#dp-popover[data-open=true]"
    assert_selector "#dp-trigger[aria-expanded=false]"
  end
end
