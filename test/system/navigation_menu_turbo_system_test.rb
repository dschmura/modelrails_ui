# frozen_string_literal: true

require "system_test_helper"
load_component "navigation_menu", "navigation_menu_component.rb.tt"

BrowserHarness.refreshing_scenario("navigation_menu_turbo", controllers: %w[navigation-menu], modules: %w[overlays/top_layer]) do
  UI::NavigationMenuComponent.new.render_in(ActionController::Base.new.view_context) { |nav| nav.with_item(label: "Shop") { "Links" } }
end

# The first of two flyouts has lost its button.
BrowserHarness.scenario("navigation_menu_turbo/no_button", controllers: %w[navigation-menu], modules: %w[overlays/top_layer]) do
  view = ActionController::Base.new.view_context
  panel = view.tag.div("Orphan", hidden: true, data: {navigation_menu_target: "content"})
  menu = UI::NavigationMenuComponent.new.render_in(view) { |nav| nav.with_item(label: "Shop") { "Links" } }
  view.tag.div(panel, data: {controller: "navigation-menu"}) + menu
end

# What Turbo does to a page with an open flyout.
class NavigationMenuTurboSystemTest < BrowserTestCase
  # Its panel has a new id on every render, so a refresh replaces it.
  def test_the_button_says_a_refresh_closed_its_flyout
    ["", "/guarded"].each do |guard|
      visit_scenario("navigation_menu_turbo#{guard}")
      find_button("Shop").click

      assert_open
      refresh_page

      assert_closed
    end
  end

  def test_a_flyout_is_closed_when_the_back_button_returns_to_it
    [-> { find_button("Shop").hover }, -> { find_button("Shop").click }, -> { focus_the_button_and_press_enter }].each do |open|
      # The last click left the mouse where the button will be, and hovering would open the flyout first.
      page.driver.browser.mouse.move(x: 1100, y: 850)
      visit_scenario("navigation_menu_turbo")
      open.call

      assert_open
      leave_and_come_back

      assert_closed
      open.call

      assert_open
    end
  end

  def test_a_flyout_without_its_button_leaves_the_next_one_working
    visit_scenario("navigation_menu_turbo/no_button")
    find_button("Shop").hover

    assert_open
    assert_no_stimulus_errors
  end

  private

  def focus_the_button_and_press_enter
    find_button("Shop").execute_script("this.focus()")
    press :Enter
  end

  def assert_open
    assert_selector "button[aria-expanded=true]", text: "Shop"
    assert_text "Links"
  end

  def assert_closed
    assert_selector "button[aria-expanded=false]", text: "Shop"
    assert_no_text "Links"
  end
end
