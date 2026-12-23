# frozen_string_literal: true

require "system_test_helper"
load_component "calendar", "calendar_component.rb.tt"

BrowserHarness.refreshing_scenario("refresh/calendar", controllers: %w[calendar]) do
  view = ActionController::Base.new.view_context
  state = {selected: "2026-03-10", month: "2026-03-01", name: "on"}.merge(BrowserHarness.server_state || {})
  UI::CalendarComponent.new(
    selected: state[:selected] && Date.parse(state[:selected]), month: Date.parse(state[:month]), name: state[:name]
  ).render_in(view)
end

class CalendarRefreshSystemTest < BrowserTestCase
  def guarded = ""

  def open_calendar(**state)
    BrowserHarness.server_state = state
    visit_scenario("refresh/calendar#{guarded}")
  end

  def turn_to(label) = find("button[aria-label='#{label}']").click

  def month = find("[data-calendar-target=monthLabel]").text

  def selected_days
    page.evaluate_script(<<~JS)
      Array.from(document.querySelectorAll("button[aria-pressed=true]"), (day) => day.dataset.calendarDateParam)
    JS
  end

  def test_the_servers_selected_day_is_pressed_from_the_start
    open_calendar

    assert_equal ["2026-03-10"], selected_days
  end

  def test_a_calendar_without_a_field_presses_the_servers_day
    open_calendar(name: nil)

    assert_equal ["2026-03-10"], selected_days
    refresh_page(name: nil, selected: "2026-03-12")

    assert_equal ["2026-03-12"], selected_days
  end

  def test_the_visitors_month_stays
    open_calendar
    turn_to("Next month")
    refresh_page

    assert_equal "April 2026", month
    assert_days_agree
  end

  def test_focus_stays_on_its_date
    open_calendar
    find("button[data-calendar-date-param='2026-03-10']").click
    press(:pagedown)
    refresh_page

    assert_equal "2026-04-01", page.evaluate_script("document.activeElement.dataset.calendarDateParam")
    assert_equal 1, page.evaluate_script("document.querySelectorAll('button[data-calendar-date-param][tabindex=\"0\"]').length")
  end

  def test_a_new_month_from_the_server_shows_when_the_visitor_has_not_paged
    open_calendar
    refresh_page(month: "2026-05-01", selected: "2026-05-04")

    assert_equal "May 2026", month
    assert_equal ["2026-05-04"], selected_days
    assert_days_agree
  end

  def test_a_new_selection_from_the_server_shows_in_the_visitors_month
    open_calendar
    turn_to("Next month")
    refresh_page(selected: "2026-03-31")

    assert_equal "April 2026", month
    assert_equal ["2026-03-31"], selected_days
    assert_days_agree
  end

  def test_the_pressed_day_is_the_day_the_form_would_send
    open_calendar
    find("button[data-calendar-date-param='2026-03-20']").click
    refresh_page

    assert_equal [find("input[name=on]", visible: :all).value], selected_days
    assert_days_agree
  end

  def test_paging_back_after_a_refresh_works
    open_calendar
    turn_to("Next month")
    refresh_page
    turn_to("Previous month")

    assert_equal "March 2026", month
    assert_equal ["2026-03-10"], selected_days
    assert_days_agree
  end

  def test_axe_is_clean_after_a_refresh
    open_calendar
    turn_to("Next month")
    refresh_page

    assert_axe_clean
  end

  private

  # Each day's date, spoken name, number and place in or out of the month tell one story.
  def assert_days_agree
    disagreements = page.evaluate_script(<<~JS)
      Array.from(document.querySelectorAll("button[data-calendar-date-param]")).filter((day) => {
        const [year, month, date] = day.dataset.calendarDateParam.split("-").map(Number)
        const name = new Date(year, month - 1, date).toLocaleDateString("default", { month: "long", day: "numeric", year: "numeric" })
        const shown = document.querySelector("[data-calendar-target=monthLabel]").textContent
        const outside = new Date(year, month - 1, 1).toLocaleDateString("default", { month: "long", year: "numeric" }) !== shown
        const cell = day.closest("[role=gridcell]")
        return day.textContent !== String(date) || day.getAttribute("aria-label") !== name ||
          day.dataset.outside !== String(outside) || cell.getAttribute("aria-selected") !== day.getAttribute("aria-pressed")
      }).map((day) => day.outerHTML)
    JS

    assert_empty disagreements
    assert_equal month, find("[role=grid]")["aria-label"]
    assert_no_stimulus_errors
  end
end

class CalendarRefreshBesideAGuardSystemTest < CalendarRefreshSystemTest
  def guarded = "/guarded"
end
