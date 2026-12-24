# frozen_string_literal: true

require "system_test_helper"
load_component "navigation_menu", "navigation_menu_component.rb.tt"
load_component "dropdown_menu", "dropdown_menu_component.rb.tt"

module FlyoutScenario
  module_function

  def add(name)
    BrowserHarness.scenario("navigation_menu_overlays/#{name}", controllers: %w[navigation-menu modal menu], modules: %w[overlays/top_layer keyboard/keyboard_nav]) do
      yield ActionController::Base.new.view_context
    end
  end

  def flyout(view, &panel)
    UI::NavigationMenuComponent.new.render_in(view) { |nav| nav.with_item(label: "Products", &panel) }
  end

  def dialog_opener(view) = view.tag.button("Open dialog", type: "button", data: {action: "modal#open"})

  # `opener` holds the button that opens the dialog.
  def dialog(view, opener, content)
    panel = view.tag.div(content, data: {modal_target: "panel"})
    view.tag.div(opener + view.tag.dialog(panel, data: {modal_target: "dialog"}), data: {controller: "modal"})
  end
end

FlyoutScenario.add("dialog_inside") do |view|
  FlyoutScenario.flyout(view) { FlyoutScenario.dialog(view, FlyoutScenario.dialog_opener(view), "In the dialog") }
end

FlyoutScenario.add("dialog_outside") do |view|
  flyout = FlyoutScenario.flyout(view) { FlyoutScenario.dialog_opener(view) }
  close = view.tag.button("Close", type: "button", data: {action: "modal#close"})
  FlyoutScenario.dialog(view, flyout, view.tag.p("In the dialog") + close)
end

FlyoutScenario.add("inside_a_dialog") do |view|
  flyout = FlyoutScenario.flyout(view) { view.tag.a("Widgets", href: "#widgets") }
  FlyoutScenario.dialog(view, FlyoutScenario.dialog_opener(view), flyout)
end

FlyoutScenario.add("menu_inside") do |view|
  FlyoutScenario.flyout(view) do
    UI::DropdownMenuComponent.new.render_in(view) do |menu|
      menu.with_trigger { "More" }
      menu.with_item { "Rename" }
    end
  end
end

# A dialog the app opens and takes away itself, without the modal controller.
FlyoutScenario.add("app_dialog") do |view|
  dialog = view.tag.dialog(view.tag.button("Got it", type: "button"))
  flyout = FlyoutScenario.flyout(view) { view.tag.a("Widgets", href: "#widgets") + dialog }
  flyout + view.tag.button("elsewhere", type: "button")
end

# A flyout with something else open on top of it.
class NavigationMenuOverlaysSystemTest < BrowserTestCase
  def test_escape_closes_the_dialog_in_a_flyout_and_then_the_flyout
    visit_scenario("navigation_menu_overlays/dialog_inside")
    find_button("Products").hover
    click_button "Open dialog"

    assert_text "In the dialog"
    press :Escape

    assert_no_selector "dialog[open]", visible: :all
    assert_equal ["true", "Open dialog"], [expanded, focused]
    press :Escape

    assert_equal %w[false Products], [expanded, focused]
  end

  def test_escape_reaches_the_dialog_when_nothing_has_focus
    visit_scenario("navigation_menu_overlays/dialog_inside")
    find_button("Products").hover
    click_button "Open dialog"
    page.execute_script("document.activeElement.blur()")
    press :Escape

    assert_no_selector "dialog[open]", visible: :all
    assert_equal "true", expanded
  end

  def test_escape_closes_a_flyout_in_a_dialog_and_then_the_dialog
    visit_scenario("navigation_menu_overlays/inside_a_dialog")
    click_button "Open dialog"
    find_button("Products").execute_script("this.focus()")
    press :Enter

    assert_equal "true", expanded
    press :Escape

    assert_selector "dialog[open] button[aria-expanded=false]", text: "Products"
    press :Escape

    assert_no_selector "dialog[open]", visible: :all
  end

  def test_escape_closes_a_menu_in_a_flyout_and_then_the_flyout
    visit_scenario("navigation_menu_overlays/menu_inside")
    find_button("Products").hover
    click_button "More"

    assert_equal "Rename", focused
    press :Escape

    assert_no_text "Rename"
    assert_equal %w[true More], [expanded, focused]
    press :Escape

    assert_equal %w[false Products], [expanded, focused]
  end

  def test_a_dialog_opened_with_the_keyboard_gives_focus_back_to_the_flyout
    visit_scenario("navigation_menu_overlays/dialog_outside")
    find_button("Products").execute_script("this.focus()")
    %i[Enter Tab Enter].each { |key| press key }

    assert_text "In the dialog"
    press :Escape

    assert_no_selector "dialog[open]", visible: :all
    assert_equal ["true", "Open dialog"], [expanded, focused]
  end

  def test_a_dialog_opened_with_the_mouse_gives_focus_back_to_the_flyout
    visit_scenario("navigation_menu_overlays/dialog_outside")
    find_button("Products").hover
    click_button "Open dialog"
    find("p", text: "In the dialog").click
    wait_out_the_close_delay
    click_button "Close"

    assert_no_selector "dialog[open]", visible: :all
    page.driver.browser.mouse.move(x: 1100, y: 850)
    wait_out_the_close_delay

    assert_equal ["true", "Open dialog"], [expanded, focused]
  end

  def test_a_flyout_the_mouse_left_closes_when_an_unrelated_dialog_does
    visit_scenario("navigation_menu_overlays/dialog_outside")
    find_button("Products").hover
    find("dialog", visible: :all).execute_script("this.showModal()")
    find("p", text: "In the dialog").hover
    wait_out_the_close_delay

    assert_equal "true", expanded
    find("dialog").execute_script("this.close()")

    assert_selector "nav button[aria-expanded=false]", text: "Products"
  end

  # With reduced motion the dialog closes during the click, before the click reaches the document.
  def test_the_click_that_closes_a_dialog_is_not_a_click_outside_the_flyout
    page.driver.browser.page.command("Emulation.setEmulatedMedia", features: [{name: "prefers-reduced-motion", value: "reduce"}])
    visit_scenario("navigation_menu_overlays/dialog_outside")
    find_button("Products").execute_script("this.focus()")
    %i[Enter Tab Enter].each { |key| press key }
    click_button "Close"

    assert_no_selector "dialog[open]", visible: :all
    assert_equal ["true", "Open dialog"], [expanded, focused]
  end

  # The mouse or focus was in the dialog, and a removed element is never left.
  def test_the_mouse_moving_away_closes_a_flyout_whose_dialog_was_removed
    visit_scenario("navigation_menu_overlays/app_dialog")
    find_button("Products").hover
    show_the_dialog
    find_button("Got it").hover
    find("dialog").execute_script("this.remove()")
    find_button("elsewhere").hover

    assert_selector "nav button[aria-expanded=false]", text: "Products"
  end

  def test_tabbing_away_closes_a_flyout_whose_dialog_was_removed
    visit_scenario("navigation_menu_overlays/app_dialog")
    find_button("Products").execute_script("this.focus()")
    press :Enter
    show_the_dialog
    find("dialog").execute_script("this.remove()")
    press :Tab

    assert_equal "elsewhere", focused
    assert_equal "false", expanded
  end

  private

  def show_the_dialog
    find("dialog", visible: :all).execute_script("this.showModal()")

    assert_button "Got it"
  end

  # Longer than the delay before a flyout the mouse left closes.
  def wait_out_the_close_delay = sleep(0.3)

  def expanded = find("nav > ul > li > div > button", visible: :all)["aria-expanded"]

  def focused = page.evaluate_script("document.activeElement.textContent.trim()")
end
