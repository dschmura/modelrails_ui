# frozen_string_literal: true

require "system_test_helper"
load_component "calendar", "calendar_component.rb.tt"

{
  "sunday" => {},
  "monday" => {weekday_start: :monday},
  "selected" => {selected: Date.new(2026, 3, 10)},
  "bounded" => {selected: Date.new(2026, 3, 10), min: Date.new(2026, 3, 5), max: Date.new(2026, 4, 9)},
  "selected_too_early" => {selected: Date.new(2026, 3, 2), min: Date.new(2026, 3, 5)},
  "spill_over" => {min: Date.new(2026, 4, 2), max: Date.new(2026, 4, 3)},
  "today" => {month: Date.today.beginning_of_month},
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

  def dates(css) = page.all(css).map { |button| button["data-calendar-date-param"] }

  def allowed_days = dates("button[data-calendar-date-param]:enabled")

  def tab_stops = dates("button[data-calendar-date-param][tabindex='0']")

  def focused_day = page.evaluate_script("document.activeElement.dataset.calendarDateParam")

  def focus_day(iso) = page.execute_script("document.querySelector(arguments[0]).focus()", "button[data-calendar-date-param='#{iso}']")

  # No stylesheet here, so read which days a utility applies to, not a computed style.
  def days_styled(utility)
    page.evaluate_script(<<~JS, utility)
      Array.from(document.querySelectorAll("button[data-calendar-date-param]"))
        .filter((day) => Array.from(day.classList).some((token) => {
          const conditions = Array.from(token.matchAll(/data-\\[(\\w+)=(\\w+)\\]:/g))
          return token.replace(/data-\\[\\w+=\\w+\\]:/g, "") === arguments[0] &&
            conditions.every(([, name, value]) => day.dataset[name] === value)
        }))
        .map((day) => day.dataset.calendarDateParam)
    JS
  end

  def filled_days = days_styled("bg-interactive")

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
    focus_day("2026-03-11")
    press(:home)

    assert_equal "2026-03-09", focused_day

    press(:end)

    assert_equal "2026-03-15", focused_day
  end

  def test_the_servers_selected_day_stays_selected_once_the_controller_runs
    visit_scenario("calendar/selected")

    assert_equal ["2026-03-10"], filled_days
    assert_equal ["2026-03-10"], dates("[aria-selected=true] button[aria-pressed=true]")
    assert_equal ["2026-03-10"], tab_stops
  end

  def test_the_selected_colour_follows_the_date_through_paging
    visit_scenario("calendar/selected")
    turn_to("Next month")

    assert_empty filled_days

    turn_to("Previous month")

    assert_equal ["2026-03-10"], filled_days
  end

  def test_the_selected_colour_moves_to_the_day_clicked
    visit_scenario("calendar/selected")
    day("2026-03-20").click

    assert_equal ["2026-03-20"], filled_days
    assert_equal ["2026-03-20"], dates("button[aria-pressed=true]")
  end

  def test_todays_outline_and_weight_follow_the_date_through_paging
    visit_scenario("calendar/today")
    today = [Date.today.iso8601]

    assert_equal [today] * 2, [days_styled("ring-1"), days_styled("font-semibold")]

    2.times { turn_to("Next month") }

    assert_empty days_styled("ring-1") + days_styled("font-semibold")

    2.times { turn_to("Previous month") }

    assert_equal [today] * 2, [days_styled("ring-1"), days_styled("font-semibold")]
  end

  def test_the_muted_colour_follows_the_days_outside_the_month
    visit_scenario("calendar/sunday")
    turn_to("Next month")
    muted = days_styled("text-text-muted")

    assert_equal 12, muted.length
    assert_empty muted.select { |date| date.start_with?("2026-04") }
  end

  def test_the_days_allowed_follow_the_dates_through_paging
    visit_scenario("calendar/bounded")

    assert_equal %w[2026-03-05 2026-04-09], allowed_days.minmax

    turn_to("Next month")

    assert_equal %w[2026-03-29 2026-04-09], allowed_days.minmax

    day("2026-04-09").click

    assert_equal ["2026-04-09"], filled_days
  end

  def test_a_month_with_no_allowed_day_has_no_tab_stop_and_can_be_left
    visit_scenario("calendar/bounded")
    2.times { turn_to("Next month") }

    assert_equal "May 2026", month
    assert_empty allowed_days
    assert_empty tab_stops

    turn_to("Previous month")

    assert_equal ["2026-04-01"], tab_stops
  end

  def test_the_tab_stop_skips_disabled_days
    visit_scenario("calendar/bounded")
    day("2026-03-20").click
    turn_to("Next month")
    turn_to("Previous month")

    assert_equal ["2026-03-20"], tab_stops

    turn_to("Next month")
    day("2026-04-02").click
    turn_to("Previous month")

    assert_equal ["2026-04-02"], tab_stops
  end

  def test_a_selected_day_that_is_not_allowed_leaves_the_tab_stop_to_one_that_is
    visit_scenario("calendar/selected_too_early")

    assert_equal ["2026-03-05"], tab_stops
  end

  def test_the_tab_stop_goes_outside_the_month_when_only_those_days_are_allowed
    visit_scenario("calendar/spill_over")

    assert_equal "March 2026", month
    assert_equal ["2026-04-02"], tab_stops
  end

  # A screen reader or a script can press a button without moving focus to it.
  def test_focus_moves_to_an_allowed_day_when_its_own_is_disabled
    visit_scenario("calendar/bounded")
    focus_day("2026-03-05")
    press_without_focus("Next month")
    press_without_focus("Previous month")

    assert_equal "2026-03-05", focused_day

    focus_day("2026-03-20")
    press_without_focus("Next month")

    assert_equal ["2026-04-01"], [focused_day] | tab_stops
  end

  def test_focus_moves_to_the_button_that_leads_back_when_no_day_is_allowed
    visit_scenario("calendar/bounded")
    focus_day("2026-03-10")
    2.times { press_without_focus("Next month") }

    assert_equal "Previous month", focused_name
    2.times { press_without_focus("Previous month") }
    focus_day("2026-03-10")
    2.times { press_without_focus("Previous month") }

    assert_equal "Next month", focused_name
  end

  def test_arrows_stay_put_at_the_edge_of_the_range
    visit_scenario("calendar/bounded")
    focus_day("2026-03-05")
    press(:left)
    press(:up)

    assert_equal "2026-03-05", focused_day

    focus_day("2026-04-09")
    press(:right)
    press(:down)

    assert_equal "2026-04-09", focused_day
    assert_equal "March 2026", month
    assert_equal ["2026-04-09"], tab_stops
  end

  def test_home_and_end_stop_at_the_edge_of_the_range
    visit_scenario("calendar/bounded")
    focus_day("2026-03-06")
    press(:home)

    assert_equal "2026-03-05", focused_day

    focus_day("2026-04-08")
    press(:end)

    assert_equal "2026-04-09", focused_day
  end

  def test_page_keys_land_on_an_allowed_day
    visit_scenario("calendar/bounded")
    focus_day("2026-03-10")
    press(:pagedown)

    assert_equal "April 2026", month
    assert_equal "2026-04-01", focused_day

    press(:pageup)

    assert_equal "March 2026", month
    assert_equal "2026-03-05", focused_day
    assert_equal ["2026-03-05"], tab_stops
  end

  def test_page_keys_do_nothing_when_the_month_has_no_allowed_day
    visit_scenario("calendar/bounded")
    focus_day("2026-03-10")
    press(:pageup)

    assert_equal "March 2026", month
    assert_equal "2026-03-10", focused_day

    2.times { press(:pagedown) }

    assert_equal "April 2026", month
    assert_equal "2026-04-01", focused_day
  end

  def test_a_named_calendar_submits_blank_until_a_day_is_picked
    visit_scenario("calendar/named")

    assert_equal "", submitted_date

    day("2026-03-20").click

    assert_equal "2026-03-20", submitted_date
  end

  def test_a_calendar_without_bounds_pages_with_the_keyboard_as_far_as_you_like
    visit_scenario("calendar/sunday")
    focus_day("2026-03-01")
    press(:left)

    assert_equal "2026-02-28", focused_day

    3.times { press(:pagedown) }

    assert_equal "May 2026", month
    assert_equal ["2026-05-01"], tab_stops
    assert_no_stimulus_errors
  end

  def test_axe_is_clean_after_paging_a_bounded_calendar
    visit_scenario("calendar/bounded")
    turn_to("Next month")

    assert_axe_clean
    assert_no_stimulus_errors
  end

  private

  def press_without_focus(label)
    page.execute_script("document.querySelector(arguments[0]).click()", "button[aria-label='#{label}']")
  end

  def focused_name = page.evaluate_script("document.activeElement.getAttribute('aria-label')")
end
