# frozen_string_literal: true

require "system_test_helper"
load_component "dropdown_menu", "dropdown_menu_component.rb.tt"
load_component "context_menu", "context_menu_component.rb.tt"
load_component "menubar", "menubar_menu_component.rb.tt"
load_component "menubar", "menubar_component.rb.tt"

BrowserHarness.scenario("menu_links", controllers: %w[menu submenu menubar],
  modules: %w[overlays/top_layer keyboard/keyboard_nav]) do
  view = ActionController::Base.new.view_context
  dropdown = UI::DropdownMenuComponent.new.render_in(view) do |menu|
    menu.with_trigger { "Dropdown" }
    menu.with_item(href: "#dropdown") { "Report" }
    menu.with_item(submenu: "More") { |sub| sub.with_item(href: "#submenu") { "Archive" } }
    nil
  end
  context = UI::ContextMenuComponent.new.render_in(view) do |menu|
    menu.with_trigger { "Context" }
    menu.with_item(href: "#context") { "Report" }
    nil
  end
  bar = UI::MenubarComponent.new(label: "Main").render_in(view) do |menubar|
    menubar.with_menu(label: "Bar") { |menu| menu.with_item(href: "#bar") { "Report" } }
    nil
  end
  view.safe_join([dropdown, context, bar])
end

# Browsers follow a link on Enter but not on Space, and a menu item answers to both.
class MenuLinksSystemTest < BrowserTestCase
  {"Dropdown" => "dropdown", "Context" => "context", "Bar" => "bar"}.each do |trigger, hash|
    define_method(:"test_space_follows_a_link_in_the_#{hash}_menu") do
      open_menu(trigger)
      press(:Space)

      assert_followed "##{hash}", focus: trigger
    end
  end

  def test_space_follows_a_link_in_a_submenu
    open_menu("Dropdown")
    press(:Down)
    press(:Right)

    assert_equal "Archive", focused_text

    press(:Space)

    assert_no_text "Archive"
    assert_equal "#submenu", page.evaluate_script("location.hash")
  end

  def test_holding_space_follows_a_link_once
    open_menu("Dropdown")
    count_link_clicks
    hold_space

    assert_equal "#dropdown", page.evaluate_script("location.hash")
    assert_equal 1, page.evaluate_script("window.linkClicks")
  end

  def test_enter_still_follows_a_link_once
    open_menu("Dropdown")
    count_link_clicks
    press(:Enter)

    assert_followed "#dropdown", focus: "Dropdown"
    assert_equal 1, page.evaluate_script("window.linkClicks")
  end

  private

  def open_menu(trigger)
    visit_scenario("menu_links")
    find("[data-menu-target=trigger]", text: trigger).execute_script("this.focus()")
    press(:Down)

    assert_equal "Report", focused_text
  end

  def count_link_clicks
    page.execute_script(<<~JS)
      window.linkClicks = 0
      document.addEventListener("click", ({ target }) => { if (target.closest("a")) window.linkClicks++ })
    JS
  end

  # The browser repeats a held key. The first repeat opens the menu again, with focus on its first link.
  def hold_space
    key = {key: " ", code: "Space", text: " ", windowsVirtualKeyCode: 32}
    7.times { |n| page.driver.browser.page.command("Input.dispatchKeyEvent", type: "keyDown", autoRepeat: n.positive?, **key) }
    page.driver.browser.page.command("Input.dispatchKeyEvent", type: "keyUp", **key.except(:text))
  end

  def focused_text = page.evaluate_script("document.activeElement.textContent.trim()")

  def assert_followed(hash, focus:)
    assert_no_selector "[role=menu]"
    assert_equal hash, page.evaluate_script("location.hash")
    assert_equal focus, focused_text
  end
end
