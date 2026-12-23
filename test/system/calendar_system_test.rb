# frozen_string_literal: true

require "system_test_helper"
load_component "calendar", "calendar_component.rb.tt"

{
  "named" => {name: "booking[date]"}
}.each do |name, options|
  BrowserHarness.scenario("calendar/#{name}", controllers: %w[calendar]) do
    view = ActionController::Base.new.view_context
    calendar = UI::CalendarComponent.new(month: Date.new(2026, 3, 1), **options).render_in(view)
    "<form>#{calendar}</form>"
  end
end

class CalendarSystemTest < BrowserTestCase
  def day(iso) = find("button[data-calendar-date-param='#{iso}']")

  def submitted_date
    page.evaluate_script("new FormData(document.querySelector('form')).get('booking[date]')")
  end

  def test_a_named_calendar_submits_blank_until_a_day_is_picked
    visit_scenario("calendar/named")

    assert_equal "", submitted_date

    day("2026-03-20").click

    assert_equal "2026-03-20", submitted_date
  end
end
