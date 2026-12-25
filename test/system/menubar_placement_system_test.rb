# frozen_string_literal: true

require "system_test_helper"
require "class_styles"
load_component "menubar", "menubar_menu_component.rb.tt"
load_component "menubar", "menubar_component.rb.tt"

# server_state: how many items, where the button is and how high it is.
BrowserHarness.scenario("menubar/placement", controllers: %w[menubar menu], modules: %w[overlays/top_layer keyboard/keyboard_nav]) do
  view = ActionController::Base.new.view_context
  state = BrowserHarness.server_state
  menu = UI::MenubarComponent.new(label: "Main").render_in(view) do |bar|
    bar.with_menu(label: "File") do |m|
      state[:items].times { |index| m.with_item(class: "min-h-input") { "Item #{index + 1}" } }
    end
    nil
  end
  button = "<style>[data-menu-target=trigger] { height: #{state[:button]}px; width: 44px }</style>".html_safe
  ClassStyles.with_styles(button + view.tag.div(menu, style: "position: absolute; top: #{state[:top]}px; left: #{state[:left]}px"))
end

class MenubarPlacementSystemTest < BrowserTestCase
  # The room below is 4px short. Above there is enough.
  def test_a_menu_that_just_misses_fitting_below_opens_above_and_shows_every_item
    [4, 6, 9].each do |items|
      height = (items * 44) + 8
      open_menu(items: items, top: height + 10, button: 44, window: (height * 2) + 54)

      assert_equal 0, menu("scrollHeight - e.clientHeight"), "#{items} items: some are hidden"
      assert_operator menu("getBoundingClientRect().top"), :>=, 0
      assert_operator menu("getBoundingClientRect().bottom"), :<=, height + 10
    end
  end

  def test_the_last_item_can_be_reached_beside_a_tall_button_in_the_middle
    open_menu(items: 15, top: 120, button: 160, window: 400)

    assert_operator last_item_bottom, :<=, 400
  end

  def test_a_second_click_on_a_tall_button_closes_the_menu_and_picks_nothing
    open_menu(items: 15, top: 120, button: 160, window: 400)
    page.execute_script("addEventListener('click', e => { window.clicked = e.target.textContent }, true)")
    page.driver.browser.mouse.click(x: 20, y: 200)

    assert_no_selector "[role=menu]"
    assert_equal "File", page.evaluate_script("window.clicked.trim()")
  end

  # Too wide for the room to the right of the button, and too long for the room below it.
  def test_the_last_item_can_be_reached_near_the_edge_of_the_window
    open_menu(items: 15, top: 510, left: 266, button: 44, window: 568)

    assert_operator last_item_bottom, :<=, 568
  end

  private

  def open_menu(items:, top:, button:, window:, left: 8)
    BrowserHarness.server_state = {items: items, top: top, left: left, button: button}
    page.current_window.resize_to(320, window)
    visit_scenario("menubar/placement")
    find("[data-menu-target=trigger]").click
    find("[role=menuitem]", text: "Item 1", exact_text: true)
  end

  def last_item_bottom
    press(:End)

    assert_equal "Item 15", page.evaluate_script("document.activeElement.textContent")
    page.evaluate_script("document.activeElement.getBoundingClientRect().bottom")
  end

  def menu(property) = page.evaluate_script("(e => e.#{property})(document.querySelector('[role=menu]'))")
end
