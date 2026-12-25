# frozen_string_literal: true

require "system_test_helper"
load_component "calendar", "calendar_component.rb.tt"
load_component "context_menu", "context_menu_component.rb.tt"
load_component "date_picker", "date_picker_component.rb.tt"
load_component "mega_menu", "mega_menu_component.rb.tt"
load_component "navigation_menu", "navigation_menu_component.rb.tt"
load_component "popover", "popover_component.rb.tt"
load_component "speed_dial", "speed_dial_component.rb.tt"
load_component "timepicker", "timepicker_component.rb.tt"

module PopoverScenario
  module_function

  def add(name)
    BrowserHarness.scenario("popover_dismissal/#{name}", controllers: %w[floating navigation-menu], modules: %w[overlays/top_layer]) do
      view = ActionController::Base.new.view_context
      popover = UI::PopoverComponent.new(label: "Account", id: "account").render_in(view) do |c|
        c.with_trigger { "Open popover" }
        view.tag.a("Sign out", href: "#out") + view.tag.dialog(view.tag.button("Got it", type: "button"), id: "notice")
      end
      yield(view, popover) + view.tag.button("elsewhere", type: "button")
    end
  end
end

PopoverScenario.add("alone") { |_view, popover| popover }
PopoverScenario.add("in_a_dialog") { |view, popover| view.tag.dialog(popover, id: "outer") }
PopoverScenario.add("in_a_popover") do |view, popover|
  UI::PopoverComponent.new(label: "Settings", id: "settings").render_in(view) do |c|
    c.with_trigger { "Open settings" }
    popover
  end
end
PopoverScenario.add("beside_a_button") do |view, popover|
  UI::PopoverComponent.new(label: "Settings", id: "settings").render_in(view) do |c|
    c.with_trigger { "Open settings" }
    popover + view.tag.button("Save settings", type: "button")
  end
end
PopoverScenario.add("dialog_beside") { |view, popover| popover + view.tag.dialog(view.tag.button("Understood", type: "button"), id: "beside") }
PopoverScenario.add("in_a_flyout") do |view, popover|
  UI::NavigationMenuComponent.new.render_in(view) { |nav| nav.with_item(label: "Products") { popover } }
end

{
  date_picker: -> { UI::DatePickerComponent.new(name: "day", label: "Day") },
  timepicker: -> { UI::TimepickerComponent.new(name: "time", label: "Time") },
  mega_menu: -> { UI::MegaMenuComponent.new(label: "Products") },
  speed_dial: -> { UI::SpeedDialComponent.new(label: "Actions") }
}.each do |name, inner|
  BrowserHarness.scenario("popover_dismissal/around_#{name}",
    controllers: %w[floating date-picker calendar timepicker mega-menu speed-dial], modules: %w[overlays/top_layer keyboard/keyboard_nav]) do
    view = ActionController::Base.new.view_context
    UI::PopoverComponent.new(label: "Filters", id: "filters").render_in(view) do |c|
      c.with_trigger { "Open filters" }
      inner.call.render_in(view)
    end
  end
end

BrowserHarness.scenario("popover_dismissal/beside_a_context_menu", controllers: %w[floating menu],
  modules: %w[overlays/top_layer keyboard/keyboard_nav]) do
  view = ActionController::Base.new.view_context
  menu = UI::ContextMenuComponent.new.render_in(view) do |c|
    c.with_trigger { "Drawing" }
    c.with_item { "Rotate" }
    nil
  end
  menu + UI::PopoverComponent.new(label: "Account", id: "account").render_in(view) { |c| c.with_trigger { "Open popover" } }
end

# How an open popover gets out of the way, and what has focus then.
class PopoverDismissalSystemTest < BrowserTestCase
  def test_escape_in_a_flyout_closes_only_the_popover
    visit_scenario("popover_dismissal/in_a_flyout")
    find_button("Products").execute_script("this.focus()")
    press :Enter
    open_with_the_keyboard
    press :Escape

    assert_closed
    assert_selector "nav button[aria-expanded=true]", text: "Products"
    assert_equal "Open popover", focused
    press :Escape

    assert_selector "nav button[aria-expanded=false]", text: "Products"
  end

  def test_escape_in_a_dialog_closes_only_the_popover
    visit_scenario("popover_dismissal/in_a_dialog")
    find("#outer", visible: :all).execute_script("this.showModal()")
    open_with_the_keyboard
    press :Escape

    assert_closed
    assert_selector "#outer[open]"
    press :Escape

    assert_no_selector "#outer[open]", visible: :all
  end

  def test_escape_in_a_popover_closes_the_inner_one_and_then_the_outer_one
    visit_scenario("popover_dismissal/in_a_popover")
    click_button "Open settings"
    open_with_the_keyboard
    press :Escape

    assert_no_selector "#account"
    assert_selector "#settings"
    assert_equal "Open popover", focused
    press :Escape

    assert_no_selector "#settings"
    assert_equal "Open settings", focused
  end

  # Focus is on nothing after the focused element is removed or disabled, for one.
  def test_escape_with_focus_on_nothing_closes_only_the_popover
    visit_scenario("popover_dismissal/in_a_dialog")
    find("#outer", visible: :all).execute_script("this.showModal()")
    open_with_the_keyboard
    focus_on_nothing
    press :Escape

    assert_closed
    assert_selector "#outer[open]"
    press :Escape

    assert_no_selector "#outer[open]", visible: :all
  end

  def test_escape_with_focus_on_nothing_closes_the_flyout_after_the_popover
    visit_scenario("popover_dismissal/in_a_flyout")
    find_button("Products").execute_script("this.focus()")
    press :Enter
    open_with_the_keyboard
    focus_on_nothing
    press :Escape

    assert_closed
    assert_selector "nav button[aria-expanded=true]", text: "Products"
  end

  def test_escape_with_focus_on_nothing_closes_the_inner_popover_and_then_the_outer_one
    visit_scenario("popover_dismissal/in_a_popover")
    click_button "Open settings"
    open_with_the_keyboard
    focus_on_nothing
    press :Escape

    assert_no_selector "#account"
    assert_selector "#settings"
    focus_on_nothing
    press :Escape

    assert_no_selector "#settings"
  end

  # A right-click moves focus and leaves the popover open.
  def test_escape_with_focus_beside_a_popover_closes_it_before_what_it_is_in
    visit_scenario("popover_dismissal/beside_a_button")
    click_button "Open settings"
    open_with_the_keyboard
    find_button("Save settings").right_click

    assert_equal "Save settings", focused
    press :Escape

    assert_no_selector "#account"
    assert_selector "#settings"
    press :Escape

    assert_no_selector "#settings"
  end

  def test_escape_in_a_context_menu_opened_beside_a_popover_closes_the_menu_first
    visit_scenario("popover_dismissal/beside_a_context_menu")
    click_button "Open popover"
    find("[data-menu-target=trigger]").right_click

    assert_equal "Rotate", focused
    press :Escape

    assert_no_button "Rotate"
    assert_equal "Drawing", focused
    assert_open
    press :Escape

    assert_closed
    assert_equal "Open popover", focused
  end

  %w[date_picker timepicker mega_menu speed_dial].each do |name|
    define_method("test_escape_closes_the_#{name}_in_a_popover_first") do
      open_filters_and_what_is_in_them(name)
      press :Escape

      assert_no_selector "#filters button[aria-expanded=true]"
      assert_selector "#filters"
      press :Escape

      assert_no_selector "#filters"
    end

    define_method("test_escape_with_focus_on_nothing_closes_the_#{name}_in_a_popover_first") do
      open_filters_and_what_is_in_them(name)
      focus_on_nothing
      press :Escape

      assert_no_selector "#filters button[aria-expanded=true]"
      assert_selector "#filters"
      focus_on_nothing
      press :Escape

      assert_no_selector "#filters"
    end
  end

  def test_escape_closes_a_dialog_in_the_popover_first
    visit_scenario("popover_dismissal/alone")
    open_with_the_keyboard
    show_the_notice
    press :Escape

    assert_no_selector "#notice[open]", visible: :all
    assert_open
    press :Escape

    assert_closed
  end

  def test_a_click_elsewhere_leaves_focus_where_the_click_put_it
    visit_scenario("popover_dismissal/alone")
    open_with_the_keyboard
    click_button "elsewhere"

    assert_closed
    assert_equal "elsewhere", focused
  end

  # A toolbar button can keep focus where it is by cancelling mousedown.
  def test_a_click_that_leaves_focus_in_the_popover_gives_it_to_the_button
    visit_scenario("popover_dismissal/alone")
    find_button("elsewhere").execute_script("this.addEventListener('mousedown', (event) => event.preventDefault())")
    open_with_the_keyboard
    press :Tab

    assert_equal "Sign out", focused
    click_button "elsewhere"

    assert_closed
    assert_equal "Open popover", focused
  end

  def test_a_click_in_a_dialog_on_top_leaves_it_open
    visit_scenario("popover_dismissal/dialog_beside")
    open_with_the_keyboard
    press :Tab
    find("#beside", visible: :all).execute_script("this.showModal()")
    click_button "Understood"

    assert_open
    press :Escape

    assert_no_selector "#beside[open]", visible: :all
    assert_equal "Sign out", focused
  end

  def test_tabbing_out_closes_it
    visit_scenario("popover_dismissal/alone")
    open_with_the_keyboard
    press :Tab

    assert_equal "Sign out", focused
    assert_open
    press :Tab

    assert_closed
    assert_equal "elsewhere", focused
  end

  def test_shift_tab_to_the_button_leaves_it_open_and_past_it_closes_it
    visit_scenario("popover_dismissal/in_a_flyout")
    find_button("Products").execute_script("this.focus()")
    press :Enter
    open_with_the_keyboard
    press %i[shift Tab]

    assert_equal "Open popover", focused
    assert_open
    press %i[shift Tab]

    assert_closed
    assert_equal "Products", focused
    assert_selector "nav button[aria-expanded=true]", text: "Products"
  end

  def test_tabbing_out_of_a_popover_in_a_popover_closes_both
    visit_scenario("popover_dismissal/in_a_popover")
    click_button "Open settings"
    open_with_the_keyboard
    press :Tab
    press :Tab

    assert_no_selector "#account"
    assert_no_selector "#settings"
    assert_equal "elsewhere", focused
  end

  # The page's focusable <main> takes focus, as it does in Safari from a click on the button.
  def test_focus_going_to_what_is_around_it_leaves_it_open
    visit_scenario("popover_dismissal/alone")
    open_with_the_keyboard
    find("main").execute_script("this.focus()")

    assert_open
  end

  def test_a_dialog_opening_on_top_leaves_it_open_and_gives_focus_back
    visit_scenario("popover_dismissal/dialog_beside")
    open_with_the_keyboard
    press :Tab
    find("#beside", visible: :all).execute_script("this.showModal()")

    assert_button "Understood"
    press :Escape

    assert_no_selector "#beside[open]", visible: :all
    assert_open
    assert_equal "Sign out", focused
  end

  # Closing the panel moves this page, as it can in a browser without CSS anchor positioning.
  def test_the_first_click_below_the_open_panel_works
    visit_scenario("popover_dismissal/alone")
    page.execute_script("document.querySelector('main > button').addEventListener('click', ({ target }) => target.textContent = 'clicked')")
    open_with_the_keyboard
    find_button("elsewhere").click

    assert_button "clicked"
    assert_closed
  end

  private

  def open_filters_and_what_is_in_them(name)
    visit_scenario("popover_dismissal/around_#{name}")
    click_button "Open filters"
    find("#filters button[aria-expanded=false]").execute_script("this.focus()")
    press :Enter

    assert_selector "#filters button[aria-expanded=true]"
  end

  def open_with_the_keyboard
    find_button("Open popover").execute_script("this.focus()")
    press :Enter

    assert_open
  end

  def focus_on_nothing = page.execute_script("document.activeElement.blur()")

  def show_the_notice
    find("#notice", visible: :all).execute_script("this.showModal()")

    assert_button "Got it"
  end

  def focused = page.evaluate_script("document.activeElement.textContent.trim()")

  def assert_open
    assert_selector "[data-floating-target=trigger][aria-expanded=true]", visible: :all
    assert_selector "#account"
  end

  def assert_closed
    assert_no_selector "#account"
    assert_selector "[data-floating-target=trigger][aria-expanded=false]"
  end
end
