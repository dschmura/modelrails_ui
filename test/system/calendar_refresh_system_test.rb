# frozen_string_literal: true

require "system_test_helper"
load_component "calendar", "calendar_component.rb.tt"

BrowserHarness.refreshing_scenario("refresh/calendar", controllers: %w[calendar]) do
  view = ActionController::Base.new.view_context
  state = {selected: "2026-03-10", month: "2026-03-01", name: "on"}.merge(BrowserHarness.server_state || {})
  sleep state[:slow] if state[:slow]
  bounds = {min: state[:min], max: state[:max]}.compact.transform_values { |date| Date.parse(date) }
  calendar = UI::CalendarComponent.new(
    selected: state[:selected] && Date.parse(state[:selected]), month: Date.parse(state[:month]), name: state[:name], **bounds
  ).render_in(view)
  view.tag.form(view.safe_join([calendar, view.tag.button("Save")]), action: "/save/#{state[:path]}", method: "post")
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

  def test_a_picked_date_stays_and_is_still_what_the_form_sends
    open_calendar
    pick_march_20_with_the_keyboard
    2.times { refresh_page }

    assert_equal ["2026-03-20", ["2026-03-20"]], [submitted, selected_days]
    assert_days_agree
  end

  def test_a_first_pick_stays_when_the_server_has_no_date
    open_calendar(selected: nil)
    find("button[data-calendar-date-param='2026-03-20']").click
    refresh_page

    assert_equal ["2026-03-20", ["2026-03-20"]], [submitted, selected_days]
  end

  def test_a_picked_date_stays_when_the_server_changes_its_own
    open_calendar
    pick_march_20_with_the_keyboard
    refresh_page(selected: "2026-03-12")

    assert_equal ["2026-03-20", ["2026-03-20"]], [submitted, selected_days]
  end

  def test_once_the_server_has_the_picked_date_it_can_change_it
    open_calendar
    pick_march_20_with_the_keyboard
    refresh_page(selected: "2026-03-20")
    refresh_page(selected: "2026-03-25")

    assert_equal ["2026-03-25", ["2026-03-25"]], [submitted, selected_days]
  end

  def test_a_picked_date_that_is_no_longer_allowed_gives_way_to_the_servers
    open_calendar
    pick_march_20_with_the_keyboard
    refresh_page(max: "2026-03-15")

    assert_equal ["2026-03-10", ["2026-03-10"]], [submitted, selected_days]
  end

  # An "add another" form comes back blank after it saves.
  def test_saving_the_form_gives_the_date_back_to_the_server
    open_calendar(selected: nil, path: "refresh/calendar#{guarded}")
    pick_march_20_with_the_keyboard
    expect_a_morph
    click_button "Save"
    wait_for_the_morph

    assert_equal ["", []], [submitted, selected_days]
  end

  def test_a_date_picked_while_the_form_is_saving_stays
    open_calendar(selected: nil, path: "refresh/calendar#{guarded}")
    pick_march_20_with_the_keyboard
    save_slowly(selected: "2026-03-20") { find("button[data-calendar-date-param='2026-03-25']").click }

    assert_equal ["2026-03-25", ["2026-03-25"]], [submitted, selected_days]
    refresh_page(selected: "2026-03-20")

    assert_equal ["2026-03-25", ["2026-03-25"]], [submitted, selected_days]
  end

  def test_a_date_put_back_while_the_form_is_saving_stays_put_back
    open_calendar(path: "refresh/calendar#{guarded}")
    pick_march_20_with_the_keyboard
    save_slowly(selected: "2026-03-20") { find("button[data-calendar-date-param='2026-03-10']").click }

    assert_equal ["2026-03-10", ["2026-03-10"]], [submitted, selected_days]
  end

  # The refused form shows the date it was sent, which isn't saved.
  def test_a_picked_date_stays_when_its_save_is_refused_and_someone_else_changes_the_page
    open_calendar(path: "refresh/calendar#{guarded}")
    pick_march_20_with_the_keyboard
    save_slowly(selected: "2026-03-20", refuse: true) { nil }

    assert_equal ["2026-03-20", ["2026-03-20"]], [submitted, selected_days]
    2.times { refresh_page(selected: "2026-03-12") }

    assert_equal ["2026-03-20", ["2026-03-20"]], [submitted, selected_days]
  end

  def test_a_date_put_back_during_a_refused_save_stays_put_back
    open_calendar(path: "refresh/calendar#{guarded}")
    pick_march_20_with_the_keyboard
    save_slowly(selected: "2026-03-20", refuse: true) { find("button[data-calendar-date-param='2026-03-10']").click }

    assert_equal ["2026-03-10", ["2026-03-10"]], [submitted, selected_days]
  end

  def test_a_date_changed_and_changed_back_without_a_save_follows_the_server
    open_calendar
    pick_march_20_with_the_keyboard
    find("button[data-calendar-date-param='2026-03-10']").click
    refresh_page(selected: "2026-03-12")

    assert_equal ["2026-03-12", ["2026-03-12"]], [submitted, selected_days]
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

  def submitted = find("input[name=on]", visible: :all).value

  # Yields while the server is still answering.
  def save_slowly(**state)
    BrowserHarness.server_state = BrowserHarness.server_state.merge(slow: 0.5, **state)
    expect_a_morph
    click_button "Save"

    assert_selector "form[aria-busy]"
    yield
    wait_for_the_morph
  end

  def pick_march_20_with_the_keyboard
    page.execute_script("document.querySelector(\"[data-calendar-date-param='2026-03-19']\").focus()")
    press(:Right)
    press(:Enter)

    assert_equal "2026-03-20", submitted
  end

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
