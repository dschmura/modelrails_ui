# frozen_string_literal: true

require "system_test_helper"
load_component "calendar", "calendar_component.rb.tt"
load_component "date_picker", "date_picker_component.rb.tt"

BrowserHarness.refreshing_scenario("reset/date_picker", controllers: %w[date-picker calendar],
  modules: %w[overlays/top_layer keyboard/keyboard_nav]) do
  view = ActionController::Base.new.view_context
  state = {day: 5, name: "due_on", format: :iso}.merge(BrowserHarness.server_state.to_h)
  picker = UI::DatePickerComponent.new(id: "dp", name: state[:name], label: "Due date", format: state[:format],
    value: state[:time] || (state[:day] && Date.new(2026, 3, state[:day]))).render_in(view)
  view.tag.form(view.safe_join([picker, view.tag.button("Start again", type: "reset")]))
end

class DatePickerResetSystemTest < BrowserTestCase
  def guarded = ""

  def open_picker(**state)
    BrowserHarness.server_state = state
    visit_scenario("reset/date_picker#{guarded}")
  end

  def type(text)
    find("#dp-input").set(text)
    find("#dp-input").send_keys(:enter)
  end

  # Reset is done just after the click.
  def start_again
    find_button("Start again").click
    page.evaluate_async_script("setTimeout(arguments[0], 20)")
  end

  # The text, what the form sends, and the day pressed on the calendar.
  def shown_sent_and_pressed
    page.evaluate_script(<<~JS)
      [
        document.querySelector("#dp-input").value,
        new FormData(document.forms[0]).get("due_on") ?? "nothing",
        Array.from(document.querySelectorAll("button[aria-pressed=true]"), (day) => day.dataset.calendarDateParam).join()
      ]
    JS
  end

  def test_reset_puts_back_the_date_the_form_sends
    open_picker
    type("2026-03-20")

    assert_equal ["2026-03-20"] * 3, shown_sent_and_pressed
    start_again

    assert_equal ["2026-03-05"] * 3, shown_sent_and_pressed
    assert_no_stimulus_errors
  end

  def test_reset_empties_a_field_that_started_empty
    open_picker(day: nil)
    find("#dp-trigger").click
    first("button[data-calendar-date-param]").click
    start_again

    assert_equal ["", "", ""], shown_sent_and_pressed
  end

  def test_reset_puts_back_a_value_with_its_time
    open_picker(time: Time.utc(2026, 3, 5, 12))
    type("2026-03-20")
    start_again

    assert_equal ["2026-03-05", "2026-03-05T12:00:00Z", "2026-03-05"], shown_sent_and_pressed
  end

  # The server writes English month names, which the script can't read in another language.
  def test_reset_presses_the_servers_day_for_a_nameless_field_in_a_german_browser
    page.driver.browser.page.command("Emulation.setLocaleOverride", locale: "de-DE")
    open_picker(name: nil, format: :long)
    type("2026-03-20")
    start_again

    assert_equal ["March 5, 2026", "nothing", "2026-03-05"], shown_sent_and_pressed
  ensure
    page.driver.browser.page.command("Emulation.setLocaleOverride")
  end

  def test_reset_clears_the_error
    open_picker
    type("not a date")

    assert_equal "true", find("#dp-input")["aria-invalid"]
    start_again

    assert_equal ["false", ""], [find("#dp-input")["aria-invalid"], find("#dp-error", visible: :all).text(:all)]
  end

  def test_reset_after_a_refresh_puts_back_the_servers_new_date
    open_picker
    refresh_page(day: 7)
    type("2026-03-20")
    start_again

    assert_equal ["2026-03-07"] * 3, shown_sent_and_pressed
  end

  # A host may keep a visitor's unsaved value through a refresh.
  def test_reset_puts_back_the_servers_new_date_when_the_host_kept_the_typed_one
    open_picker
    type("2026-03-20")
    page.execute_script(<<~JS)
      document.addEventListener("turbo:before-morph-element", (event) => {
        if (event.target.matches("input")) event.preventDefault()
      })
    JS
    refresh_page(day: 7)
    start_again

    assert_equal ["2026-03-07"] * 3, shown_sent_and_pressed
  end

  def test_reset_after_the_back_button_shows_what_the_form_sends
    open_picker
    type("2026-03-20")
    leave_and_come_back
    start_again

    assert_equal 1, shown_sent_and_pressed.uniq.size
  end

  def test_a_reset_the_app_stops_changes_nothing
    open_picker
    type("2026-03-20")
    page.execute_script("document.addEventListener('reset', (event) => event.preventDefault())")
    start_again

    assert_equal ["2026-03-20"] * 3, shown_sent_and_pressed
  end
end

class DatePickerResetBesideAGuardSystemTest < DatePickerResetSystemTest
  def guarded = "/guarded"
end
