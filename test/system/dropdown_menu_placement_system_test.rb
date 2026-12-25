# frozen_string_literal: true

require "system_test_helper"
require "class_styles"
load_component "dropdown_menu", "dropdown_menu_component.rb.tt"

# server_state: how many items, where the button is and how high it is, and the menu's side and align.
BrowserHarness.scenario("dropdown_menu/placement", controllers: %w[menu], modules: %w[overlays/top_layer keyboard/keyboard_nav]) do
  view = ActionController::Base.new.view_context
  state = BrowserHarness.server_state
  menu = UI::DropdownMenuComponent.new(**state[:placement]).render_in(view) do |c|
    c.with_trigger { "Actions" }
    state[:items].times { |index| c.with_item(class: "min-h-input") { "Item #{index + 1}" } }
    nil
  end
  button = "<style>[data-menu-target=trigger] { height: #{state[:button]}px; width: 44px }</style>".html_safe
  ClassStyles.with_styles(button + view.tag.div(menu, style: "position: absolute; top: #{state[:top]}px; left: #{state[:left]}px"))
end

class DropdownMenuPlacementSystemTest < BrowserTestCase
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
    assert_equal "Actions", page.evaluate_script("window.clicked.trim()")
  end

  # Too wide for the room beside the button, and too long for the room above or below it.
  def test_the_last_item_can_be_reached_near_the_edges_of_the_window
    corners = {%i[bottom start] => [514, 270], %i[bottom end] => [514, 6], %i[top start] => [10, 270], %i[top end] => [10, 6]}
    corners.each do |(side, align), (top, left)|
      open_menu(items: 15, top: top, left: left, button: 44, window: 568, placement: {side: side, align: align})

      assert_includes 0..568, last_item_bottom, "#{side} #{align}"
    end
  end

  # The button is at 138 to 182 across and 260 to 304 down.
  def test_a_short_menu_opens_on_its_side_of_the_button_and_lines_up_with_it
    edges = {%i[bottom start] => {top: 308, left: 138}, %i[bottom end] => {top: 308, right: 182},
             %i[top start] => {bottom: 256, left: 138}, %i[top end] => {bottom: 256, right: 182}}
    edges.each do |(side, align), expected|
      open_menu(items: 2, top: 260, left: 138, button: 44, window: 568, placement: {side: side, align: align})

      assert_equal expected, expected.to_h { |edge, _| [edge, menu("getBoundingClientRect().#{edge}")] }, "#{side} #{align}"
    end
  end

  private

  def open_menu(items:, top:, button:, window:, left: 8, placement: {})
    BrowserHarness.server_state = {items: items, top: top, left: left, button: button, placement: placement}
    page.current_window.resize_to(320, window)
    visit_scenario("dropdown_menu/placement")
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
