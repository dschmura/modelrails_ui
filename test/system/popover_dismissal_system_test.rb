# frozen_string_literal: true

require "system_test_helper"
load_component "navigation_menu", "navigation_menu_component.rb.tt"
load_component "popover", "popover_component.rb.tt"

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
PopoverScenario.add("in_a_flyout") do |view, popover|
  UI::NavigationMenuComponent.new.render_in(view) { |nav| nav.with_item(label: "Products") { popover } }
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

  private

  def open_with_the_keyboard
    find_button("Open popover").execute_script("this.focus()")
    press :Enter

    assert_open
  end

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
