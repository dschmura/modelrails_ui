# frozen_string_literal: true

require "system_test_helper"
load_component "speed_dial", "speed_dial_component.rb.tt"

BrowserHarness.refreshing_scenario("speed_dial_turbo", controllers: %w[speed-dial]) do
  UI::SpeedDialComponent.new.render_in(ActionController::Base.new.view_context) { |dial| dial.with_action(label: "New", href: "#") }
end

# The first of two speed dials has lost its button.
BrowserHarness.scenario("speed_dial_turbo/no_button", controllers: %w[speed-dial]) do
  view = ActionController::Base.new.view_context
  broken = view.tag.div(view.tag.div(hidden: true, data: {speed_dial_target: "panel"}), data: {controller: "speed-dial"})
  broken + UI::SpeedDialComponent.new.render_in(view) { |dial| dial.with_action(label: "New", href: "#") }
end

# What Turbo does to a page with an open speed dial.
class SpeedDialTurboSystemTest < BrowserTestCase
  # Its panel has a new id on every render, so a refresh replaces it.
  def test_the_button_and_its_icon_say_a_refresh_closed_the_actions
    ["", "/guarded"].each do |guard|
      visit_scenario("speed_dial_turbo#{guard}")
      find("[data-speed-dial-target=fab]").click

      assert_open
      assert_equal "rotate(45deg)", icon_transform
      refresh_page

      assert_selector "[data-speed-dial-target=fab][aria-expanded=false]"
      assert_no_selector "[data-speed-dial-target=panel]"
      assert_equal "", icon_transform
    end
  end

  def test_a_speed_dial_without_its_button_leaves_the_next_one_working
    visit_scenario("speed_dial_turbo/no_button")
    find("[data-speed-dial-target=fab]").click

    assert_open
    assert_no_stimulus_errors
  end

  private

  def icon_transform = page.evaluate_script(%(document.querySelector("[data-speed-dial-target=icon]").style.transform))

  def assert_open
    assert_selector "[data-speed-dial-target=fab][aria-expanded=true]"
    assert_selector "[data-speed-dial-target=panel]"
  end
end
