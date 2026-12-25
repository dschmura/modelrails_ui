# frozen_string_literal: true

require "system_test_helper"
require "class_styles"
load_component "combobox", "combobox_component.rb.tt"

BrowserHarness.scenario("combobox/short_window", controllers: %w[combobox], modules: %w[overlays/top_layer keyboard/keyboard_nav]) do
  view = ActionController::Base.new.view_context
  options = (1..25).map { |number| {value: number, label: "City #{number}"} }
  combobox = UI::ComboboxComponent.new(name: "city", label: "City", options: options).render_in(view)
  ClassStyles.with_styles(view.tag.div(combobox, style: "position: absolute; top: #{BrowserHarness.server_state[:top]}px"))
end

class ComboboxShortWindowSystemTest < BrowserTestCase
  # Just below the middle, there is less than the list's full height on either side.
  def test_the_last_option_can_be_reached_in_a_short_window
    page.current_window.resize_to(1280, 400)

    [120, 175, 200, 340].each { |top| assert_operator last_option_bottom(top), :<=, 400, "field at #{top}px" }
  end

  private

  def last_option_bottom(top)
    BrowserHarness.server_state = {top: top}
    visit_scenario("combobox/short_window")
    find("[data-combobox-target=input]").click
    press(:End)

    assert_selector "[role=option][data-active]", text: "City 25", exact_text: true
    page.evaluate_script("document.querySelector('[role=option][data-active]').getBoundingClientRect().bottom")
  end
end
