# frozen_string_literal: true

require "system_test_helper"
load_component "dropdown_menu", "dropdown_menu_component.rb.tt"

BrowserHarness.refreshing_scenario("submenu_turbo", controllers: %w[menu submenu],
  modules: %w[overlays/top_layer keyboard/keyboard_nav]) do
  UI::DropdownMenuComponent.new(id: "x").render_in(ActionController::Base.new.view_context) do |menu|
    menu.with_trigger { "Menu" }
    menu.with_item(submenu: "Share") { |sub| sub.with_item { "Email" } }
  end
end

# What Turbo does to a page with an open submenu.
class SubmenuTurboSystemTest < BrowserTestCase
  def test_one_click_opens_a_submenu_that_a_refresh_closed
    ["", "/guarded"].each do |guard|
      visit_scenario("submenu_turbo#{guard}")
      open_both
      refresh_page
      find_button("Menu").click if has_no_selector?("[role=menu]", wait: 0)

      assert_selector "[data-submenu-target=trigger][aria-expanded=false]"
      click_the_submenu

      assert_text "Email"
    end
  end

  def test_a_submenu_is_closed_when_the_back_button_returns_to_it
    visit_scenario("submenu_turbo")
    open_both
    leave_and_come_back

    assert_selector "[data-submenu-target=trigger][aria-expanded=false]", visible: :all
    assert_selector "[data-submenu-target=panel][hidden]", visible: :all
  end

  private

  # A click from the script, so the pointer over it doesn't open the submenu first.
  def click_the_submenu = find("[data-submenu-target=trigger]", visible: :all).execute_script("this.click()")

  def open_both
    find_button("Menu").click
    click_the_submenu

    assert_text "Email"
  end
end
