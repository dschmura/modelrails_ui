# frozen_string_literal: true

require "system_test_helper"
load_component "mega_menu", "mega_menu_component.rb.tt"

BrowserHarness.scenario("mega_menu/basic", controllers: %w[mega-menu], modules: %w[overlays/top_layer]) do
  view = ActionController::Base.new.view_context
  menu = UI::MegaMenuComponent.new(label: "Shop").render_in(view) do |mega|
    mega.with_column(heading: "Clothes", items: [{title: "Shirts", href: "#shirts"}, {title: "Hats", href: "#hats"}])
  end
  menu + view.tag.button("elsewhere", type: "button") + view.tag.dialog(view.tag.button("Got it", type: "button"))
end

# The APG disclosure navigation pattern, with real keys.
class MegaMenuSystemTest < BrowserTestCase
  def setup
    super
    visit_scenario("mega_menu/basic")
  end

  def test_escape_closes_it_and_returns_focus_to_the_button
    open_with_the_keyboard
    press :Tab

    assert_equal "Shirts", focused
    press :Escape

    assert_closed
    assert_equal "Shop", focused
  end

  def test_escape_closes_it_when_focus_is_nowhere
    open_with_the_keyboard
    find("p", text: "Clothes").click

    assert_open
    press :Escape

    assert_closed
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

  def test_focus_leaving_closes_it
    open_with_the_keyboard
    press :Tab
    press :Tab

    assert_equal "Hats", focused
    assert_open
    press :Tab

    assert_closed
    assert_equal "elsewhere", focused
  end

  def test_focus_going_back_to_the_button_leaves_it_open
    open_with_the_keyboard
    press :Tab
    press %i[shift Tab]

    assert_equal "Shop", focused
    assert_open
  end

  # The page's focusable <main> takes focus from a click on text in the panel.
  def test_a_click_on_text_in_the_panel_leaves_it_open
    open_with_the_keyboard
    press :Tab
    find("p", text: "Clothes").click

    assert page.evaluate_script("document.activeElement.matches('main')")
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
    assert_equal "Shirts", focused
  end

  # Closing the panel moves this page, as it can in a browser without CSS anchor positioning.
  def test_the_first_click_below_the_open_panel_works
    page.execute_script("document.querySelector('main > button').addEventListener('click', ({ target }) => target.textContent = 'clicked')")
    open_with_the_keyboard
    find_button("elsewhere").click

    assert_button "clicked"
    assert_closed
  end

  private

  def open_with_the_keyboard
    find_button("Shop").execute_script("this.focus()")
    press :Enter

    assert_open
  end

  def focused = page.evaluate_script("document.activeElement.textContent.trim()")

  def assert_open
    assert_selector "button[aria-expanded=true]", text: "Shop", visible: :all
    assert_link "Shirts"
  end

  def assert_closed
    assert_no_link "Shirts"
    assert_selector "button[aria-expanded=false]", text: "Shop"
  end
end
