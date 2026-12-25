# frozen_string_literal: true

require "system_test_helper"
require "class_styles"
load_component "command", "command_component.rb.tt"

BrowserHarness.scenario("command/short_window", controllers: %w[command], modules: %w[search/command_score keyboard/keyboard_nav]) do
  view = ActionController::Base.new.view_context
  items = (1..25).map do |number|
    view.tag.button("Action #{number}", type: "button", class: UI::CommandComponent::ITEM, data: {command_value: "Action #{number}"})
  end
  palette = UI::CommandComponent.new.render_in(view) do |c|
    c.with_trigger { "Open" }
    view.safe_join(items)
  end
  ClassStyles.with_styles(palette)
end

class CommandShortWindowSystemTest < BrowserTestCase
  def test_the_last_item_can_be_reached_in_a_short_window
    [360, 300, 200].each { |height| assert_operator last_item_bottom(height), :<=, height, "window #{height}px high" }
  end

  private

  def last_item_bottom(height)
    page.current_window.resize_to(640, height)
    visit_scenario("command/short_window")
    find("[data-action='click->command#open']", text: "Open").click
    press(:End)

    assert_selector "[role=option][aria-selected=true]", text: "Action 25", exact_text: true
    page.evaluate_script("document.querySelector('[role=option][aria-selected=true]').getBoundingClientRect().bottom")
  end
end
