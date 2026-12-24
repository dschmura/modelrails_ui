# frozen_string_literal: true

require "system_test_helper"
load_component "navbar", "navbar_component.rb.tt"

BrowserHarness.scenario("navbar/basic", controllers: %w[navbar]) do
  view = ActionController::Base.new.view_context
  navbar = UI::NavbarComponent.new(items: [{label: "Docs", href: "#docs"}, {label: "Pricing", href: "#pricing"}]).render_in(view)
  navbar + view.tag.button("elsewhere", type: "button") + view.tag.dialog(view.tag.button("Got it", type: "button"))
end

# The mobile menu with real keys. This page has no stylesheet, so the desktop links show too.
class NavbarSystemTest < BrowserTestCase
  def setup
    super
    visit_scenario("navbar/basic")
  end

  def test_tabbing_out_closes_the_menu
    open_with_the_keyboard
    press :Tab
    press :Tab

    assert_equal "Pricing", focused
    assert_open
    press :Tab

    assert_closed
    assert_equal "elsewhere", focused
  end

  def test_a_dialog_opening_on_top_leaves_the_menu_open_and_gives_focus_back
    open_with_the_keyboard
    press :Tab
    find("dialog", visible: :all).execute_script("this.showModal()")

    assert_button "Got it"
    press :Escape

    assert_no_selector "dialog[open]", visible: :all
    assert_open
    assert_equal "Docs", focused
  end

  # The page's focusable <main> takes focus from a click on the navbar's own space.
  def test_a_click_on_the_navbars_own_space_leaves_the_menu_open
    open_with_the_keyboard
    press :Tab
    page.execute_script("document.querySelector('nav').style.paddingTop = '40px'")
    page.driver.browser.mouse.click(x: 600, y: 20)

    assert page.evaluate_script("document.activeElement.matches('main')")
    assert_open
  end

  # The open menu pushes the page down. Closing it before the mouse button is up moves what is under the mouse.
  def test_the_first_click_below_the_open_menu_works
    page.execute_script("document.querySelector('main > button').addEventListener('click', ({ target }) => target.textContent = 'clicked')")
    find("[data-navbar-target=toggle]").click

    assert_open
    press_and_release find_button("elsewhere")

    assert_button "clicked"
    assert_closed
  end

  # A right-click's own menu can swallow the mouse button coming up.
  def test_tabbing_out_closes_the_menu_when_the_mouse_button_never_came_up
    page.driver.browser.mouse.down
    page.evaluate_async_script("setTimeout(arguments[0], 10)") # the page finishes with the press, as it does for a person
    open_with_the_keyboard
    2.times { press :Tab }

    assert_equal "Pricing", focused
    press :Tab

    assert_closed
  end

  private

  # Holds the button down for a moment, as a person does.
  def press_and_release(element)
    x, y = element.evaluate_script("(() => { const r = this.getBoundingClientRect(); return [r.x + r.width / 2, r.y + r.height / 2] })()")
    mouse = page.driver.browser.mouse
    mouse.move(x: x, y: y)
    mouse.down
    sleep 0.05
    mouse.up
  end

  def open_with_the_keyboard
    find("[data-navbar-target=toggle]").execute_script("this.focus()")
    press :Enter

    assert_open
  end

  def focused = page.evaluate_script("document.activeElement.textContent.trim()")

  def assert_open
    assert_selector "[data-navbar-target=toggle][aria-expanded=true]", visible: :all
    assert_selector "[data-navbar-target=menu]"
  end

  def assert_closed
    assert_no_selector "[data-navbar-target=menu]"
    assert_selector "[data-navbar-target=toggle][aria-expanded=false]"
  end
end
