# frozen_string_literal: true

require "system_test_helper"
load_component "calendar", "calendar_component.rb.tt"
load_component "date_picker", "date_picker_component.rb.tt"

BrowserHarness.refreshing_scenario("date_picker_turbo", controllers: %w[date-picker calendar], modules: %w[overlays/top_layer]) do
  UI::DatePickerComponent.new(label: "Due", id: "x").render_in(ActionController::Base.new.view_context)
end

# What Turbo does to a page with an open date picker.
class DatePickerTurboSystemTest < BrowserTestCase
  def test_a_date_picker_is_closed_when_the_back_button_returns_to_it
    [-> { trigger.click }, -> { focus_the_trigger_and_press_enter }].each do |open|
      visit_scenario("date_picker_turbo")
      trigger.click

      assert_open
      leave_and_come_back

      assert_selector "[aria-expanded=false]"
      assert_selector "[data-date-picker-target=popover][data-open=false]", visible: :all
      open.call

      assert_open
    end
  end

  def test_a_date_picker_the_host_keeps_open_through_a_refresh_stays_open
    visit_scenario("date_picker_turbo/guarded")
    trigger.click
    refresh_page

    assert_open
  end

  private

  def trigger = find("[aria-expanded]")

  def focus_the_trigger_and_press_enter
    trigger.execute_script("this.focus()")
    press :Enter
  end

  def assert_open
    assert_selector "[aria-expanded=true]"
    assert_selector "[data-date-picker-target=popover][data-open=true]"
  end
end
