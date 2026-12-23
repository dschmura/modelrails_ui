# frozen_string_literal: true

require "system_test_helper"
load_component "calendar", "calendar_component.rb.tt"
load_component "date_picker", "date_picker_component.rb.tt"
load_component "timepicker", "timepicker_component.rb.tt"

ids = {"with_id" => {id: "x"}, "without_id" => {}}

{
  "date_picker" => [%w[date-picker calendar], -> { UI::DatePickerComponent }],
  "timepicker" => [%w[timepicker], -> { UI::TimepickerComponent }]
}.each do |name, (controllers, component)|
  ids.each do |group, id|
    BrowserHarness.refreshing_scenario("refresh/picker/#{group}/#{name}", controllers: controllers,
      modules: %w[overlays/top_layer keyboard/keyboard_nav]) do
      component.call.new(label: "Pick", **id).render_in(ActionController::Base.new.view_context)
    end
  end
end

# A refresh closes an open picker unless the host keeps it open.
class PickerRefreshSystemTest < BrowserTestCase
  def guarded = ""

  def trigger = find("[aria-expanded]")

  # What the trigger says, then what its panel does.
  def state
    page.evaluate_script(<<~JS)
      (() => {
        const trigger = document.querySelector("[aria-expanded]")
        const panel = document.getElementById(trigger.getAttribute("aria-controls"))
        return [trigger.getAttribute("aria-expanded"), panel.dataset.open]
      })()
    JS
  end

  # Without an id, one is generated on every render, so a refresh replaces the panel.
  %w[date_picker timepicker].product(%w[with_id without_id]).each do |name, group|
    define_method(:"test_one_click_opens_a_#{name}_#{group}_that_a_refresh_closed") do
      visit_scenario("refresh/picker/#{group}/#{name}#{guarded}")
      trigger.click

      assert_equal %w[true true], state
      refresh_page
      trigger.click unless state.last == "true"

      assert_equal %w[true true], state
      assert_no_stimulus_errors
    end
  end
end

class PickerRefreshBesideAGuardSystemTest < PickerRefreshSystemTest
  def guarded = "/guarded"
end
