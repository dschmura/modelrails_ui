# frozen_string_literal: true

require "system_test_helper"
load_component "context_menu", "context_menu_component.rb.tt"

BrowserHarness.scenario("context_menu/below_text", controllers: %w[menu],
  modules: %w[overlays/top_layer keyboard/keyboard_nav]) do
  view = ActionController::Base.new.view_context
  menu = UI::ContextMenuComponent.new.render_in(view) do |c|
    c.with_trigger { "Report.pdf" }
    c.with_item { "Rename" }
    c.with_item { "Delete" }
    nil
  end
  view.safe_join([view.tag.p("Files", style: "margin: 100px"), menu])
end

BrowserHarness.scenario("context_menu/past_the_edge", controllers: %w[menu],
  modules: %w[overlays/top_layer keyboard/keyboard_nav]) do
  view = ActionController::Base.new.view_context
  UI::ContextMenuComponent.new.render_in(view) do |c|
    c.with_trigger { view.tag.div("Canvas", style: "height: 1500px; margin-left: 1100px") }
    c.with_item { "Rename" }
    c.with_item { "Delete" }
    nil
  end
end

class ContextMenuSystemTest < BrowserTestCase
  def test_every_key_that_opens_it_opens_it_at_the_region
    {[:shift, :F10] => "Rename", :Enter => "Rename", :Space => "Rename", :Down => "Rename", :Up => "Delete"}
      .each do |key, label|
        visit_scenario("context_menu/below_text")
        focus_the_region
        press(key)

        assert_selector "[role=menu]"
        assert_equal region_corner, menu_place, key.to_s
        assert_equal label, focused_text, key.to_s
      end
  end

  def test_every_key_keeps_the_menu_inside_the_window
    [[:shift, :F10], :Enter, :Space, :Down, :Up].each do |key|
      visit_scenario("context_menu/past_the_edge")
      focus_the_region
      press(key)

      assert_selector "[role=menu]"
      assert_inside_the_window key.to_s
    end
  end

  def test_a_right_click_by_the_edge_keeps_the_menu_inside_the_window
    visit_scenario("context_menu/past_the_edge")
    right_click_at(1150, 890)

    assert_selector "[role=menu]"
    assert_inside_the_window

    right_click_at(1150, 20)

    assert_equal 20, menu_place.last
  end

  def test_enter_moves_a_menu_opened_by_a_right_click_to_the_region
    visit_scenario("context_menu/below_text")
    region.right_click

    assert_selector "[role=menu]"

    focus_the_region
    press(:Enter)

    assert_equal region_corner, menu_place
    assert_equal "Rename", focused_text
  end

  def test_other_keys_leave_it_closed
    visit_scenario("context_menu/below_text")
    focus_the_region
    press(:F10)
    press("r")

    assert_no_selector "[role=menu]"
    assert_equal "Report.pdf", focused_text
  end

  private

  def region = find("[data-menu-target=trigger]")
  def right_click_at(x, y) = page.driver.browser.mouse.click(x: x, y: y, button: :right)
  def focus_the_region = region.execute_script("this.focus()")
  def focused_text = page.evaluate_script("document.activeElement.textContent.trim()")

  # The harness has no stylesheet, so read where the controller put the menu, not where it is drawn.
  def menu_place = find("[role=menu]").evaluate_script("[parseFloat(this.style.left), parseFloat(this.style.top)]")

  def assert_inside_the_window(message = nil)
    left, top = menu_place
    width, height, window_width, window_height = find("[role=menu]").evaluate_script(<<~JS)
      [this.offsetWidth, this.offsetHeight, document.documentElement.clientWidth, document.documentElement.clientHeight]
    JS

    assert_includes 0..(window_width - width), left, message
    assert_includes 0..(window_height - height), top, message
  end

  def region_corner
    region.evaluate_script("[this.getBoundingClientRect().left, this.getBoundingClientRect().bottom]")
  end
end
