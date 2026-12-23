# frozen_string_literal: true

require "system_test_helper"
load_component "mega_menu", "mega_menu_component.rb.tt"

BrowserHarness.refreshing_scenario("mega_menu_turbo", controllers: %w[mega-menu], modules: %w[overlays/top_layer]) do
  UI::MegaMenuComponent.new(label: "Shop", id: "x").render_in(ActionController::Base.new.view_context) do |menu|
    menu.with_column(heading: "A", items: [{title: "One", href: "#"}])
  end
end

# What Turbo does to a page with an open mega menu.
class MegaMenuTurboSystemTest < BrowserTestCase
  def test_a_mega_menu_is_closed_when_the_back_button_returns_to_it
    [-> { trigger.click }, -> { focus_the_trigger_and_press_enter }].each do |open|
      visit_scenario("mega_menu_turbo")
      trigger.click

      assert_open
      leave_and_come_back

      assert_selector "[aria-expanded=false]"
      assert_selector "[data-mega-menu-target=panel][hidden]", visible: :all
      open.call

      assert_open
    end
  end

  def test_a_mega_menu_the_host_keeps_open_through_a_refresh_stays_open
    visit_scenario("mega_menu_turbo/guarded")
    trigger.click
    refresh_page

    assert_open
  end

  private

  def trigger = find("[aria-expanded]")

  def focus_the_trigger_and_press_enter
    trigger.execute_script("this.focus()")
    press :Enter
  end

  def assert_open
    assert_selector "[aria-expanded=true]"
    assert_selector "[data-mega-menu-target=panel]"
  end
end
