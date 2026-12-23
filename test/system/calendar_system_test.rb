# frozen_string_literal: true

require "system_test_helper"
load_component "calendar", "calendar_component.rb.tt"

{
  "sunday" => {},
  "monday" => {weekday_start: :monday},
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

  def turn_to(label) = find("button[aria-label='#{label}']").click

  def month = find("[data-calendar-target=monthLabel]").text

  def focused_day = page.evaluate_script("document.activeElement.dataset.calendarDateParam")

  def focus(iso) = page.execute_script("document.querySelector(arguments[0]).focus()", "button[data-calendar-date-param='#{iso}']")

  def days_under_the_wrong_weekday
    page.evaluate_script(<<~JS)
      (() => {
        const headers = Array.from(document.querySelectorAll("[role=columnheader] abbr"), (abbr) => abbr.title)
        return Array.from(document.querySelectorAll("button[data-calendar-date-param]"))
          .map((day, i) => [day.dataset.calendarDateParam, headers[i % 7]])
          .filter(([iso, header]) =>
            new Date(`${iso}T12:00`).toLocaleDateString("en-US", { weekday: "long" }) !== header)
      })()
    JS
  end

  def submitted_date
    page.evaluate_script("new FormData(document.querySelector('form')).get('booking[date]')")
  end

  def test_days_sit_under_their_own_weekday_whichever_day_starts_the_week
    %w[sunday monday].each do |start|
      visit_scenario("calendar/#{start}")

      assert_empty days_under_the_wrong_weekday

      turn_to("Next month")

      assert_equal "April 2026", month
      assert_empty days_under_the_wrong_weekday
    end
  end

  def test_home_and_end_go_to_the_ends_of_a_week_that_starts_on_monday
    visit_scenario("calendar/monday")
    focus("2026-03-11")
    press(:home)

    assert_equal "2026-03-09", focused_day

    press(:end)

    assert_equal "2026-03-15", focused_day
  end

  def test_a_named_calendar_submits_blank_until_a_day_is_picked
    visit_scenario("calendar/named")

    assert_equal "", submitted_date

    day("2026-03-20").click

    assert_equal "2026-03-20", submitted_date
  end
end
