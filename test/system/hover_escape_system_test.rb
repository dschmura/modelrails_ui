# frozen_string_literal: true

require "system_test_helper"
load_component "navigation_menu", "navigation_menu_component.rb.tt"
load_component "popover", "popover_component.rb.tt"
load_component "tooltip", "tooltip_component.rb.tt"

module HoverEscapeScenario
  module_function

  def add(name)
    BrowserHarness.scenario("hover_escape/#{name}", controllers: %w[floating navigation-menu], modules: %w[overlays/top_layer]) do
      view = ActionController::Base.new.view_context
      yield(view) + view.tag.button("elsewhere", type: "button")
    end
  end

  def tooltip(view, text = "Save", id: "tip") = UI::TooltipComponent.new(text: text, id: id).render_in(view) { text }

  def popover(view)
    UI::PopoverComponent.new(label: "Account", id: "account").render_in(view) do |c|
      c.with_trigger { "Open popover" }
      yield
    end
  end
end

HoverEscapeScenario.add("tooltip") do |view|
  dialog = view.tag.dialog(view.tag.button("Got it", type: "button"))
  HoverEscapeScenario.tooltip(view) + HoverEscapeScenario.tooltip(view, "Print", id: "other") + dialog
end
HoverEscapeScenario.add("tooltip_in_a_flyout") do |view|
  UI::NavigationMenuComponent.new.render_in(view) { |nav| nav.with_item(label: "Products") { HoverEscapeScenario.tooltip(view) } }
end
HoverEscapeScenario.add("tooltip_in_a_popover") do |view|
  HoverEscapeScenario.popover(view) { HoverEscapeScenario.tooltip(view) }
end

# WCAG 1.4.13: what the mouse opened can be dismissed without moving the mouse or focus.
# A dismissed tooltip is hidden by a class, and this page has no stylesheet, so these read the attribute.
class HoverEscapeSystemTest < BrowserTestCase
  def test_escape_dismisses_a_tooltip_the_mouse_opened_and_leaves_focus_alone
    visit_scenario("hover_escape/tooltip")
    focus_elsewhere
    tooltip.hover
    press :Escape

    assert_selector DISMISSED, text: "Save"
    assert_equal "elsewhere", focused
  end

  def test_escape_leaves_the_tooltips_that_are_not_showing_ready_to_show
    visit_scenario("hover_escape/tooltip")
    tooltip.hover
    press :Escape

    assert_selector DISMISSED, count: 1
    find_button("elsewhere").hover

    assert_no_selector DISMISSED
  end

  # A dismissed tooltip has nothing left to close, so the next Escape is not its.
  def test_escape_in_a_flyout_dismisses_the_tooltip_and_then_closes_the_flyout
    visit_scenario("hover_escape/tooltip_in_a_flyout")
    find_button("Products").execute_script("this.focus()")
    press :Enter
    tooltip.hover
    press :Escape

    assert_selector DISMISSED
    assert_selector "nav button[aria-expanded=true]", text: "Products"
    press :Escape

    assert_selector "nav button[aria-expanded=false]", text: "Products"
  end

  def test_escape_in_a_popover_dismisses_the_tooltip_and_then_closes_the_popover
    visit_scenario("hover_escape/tooltip_in_a_popover")
    click_button "Open popover"
    tooltip.hover
    press :Escape

    assert_selector DISMISSED
    assert_selector "#account"
    press :Escape

    assert_no_selector "#account"
  end

  def test_escape_closes_a_dialog_and_not_the_tooltip_behind_it
    visit_scenario("hover_escape/tooltip")
    tooltip.execute_script("this.focus()")
    find("dialog", visible: :all).execute_script("this.showModal()")

    assert_button "Got it"
    press :Escape

    assert_no_selector "dialog[open]", visible: :all
    assert_no_selector DISMISSED
  end

  private

  DISMISSED = "[aria-describedby][data-dismissed]"
  private_constant :DISMISSED

  def tooltip = find("[aria-describedby=tip]")

  def focus_elsewhere = find_button("elsewhere").execute_script("this.focus()")

  def focused = page.evaluate_script("document.activeElement.textContent.trim()")
end
