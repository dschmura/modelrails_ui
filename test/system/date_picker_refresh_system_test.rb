# frozen_string_literal: true

require "system_test_helper"
load_component "calendar", "calendar_component.rb.tt"
load_component "date_picker", "date_picker_component.rb.tt"

BrowserHarness.refreshing_scenario("refresh/date_picker", controllers: %w[date-picker calendar],
  modules: %w[overlays/top_layer keyboard/keyboard_nav]) do
  view = ActionController::Base.new.view_context
  state = {day: 5, name: "due_on", format: :iso}.merge(BrowserHarness.server_state.to_h)
  sleep state[:slow] if state[:slow]
  picker = UI::DatePickerComponent.new(id: state.fetch(:id, "dp"), name: state[:name], label: "Due date", format: state[:format],
    max: state[:max] && Date.current.change(day: state[:max]),
    value: state[:time] || (state[:day] && Date.current.change(day: state[:day]))).render_in(view)
  view.tag.form(view.safe_join([picker, view.tag.button("Save")]), action: "/save/#{state[:path]}", method: "post")
end

# The picker opens on today's month, so every date here is in it.
class DatePickerRefreshSystemTest < BrowserTestCase
  def guarded = ""

  def open_picker(**state)
    BrowserHarness.server_state = state
    visit_scenario("refresh/date_picker#{guarded}")
    find("#dp-input")
  end

  def day(number) = Date.current.change(day: number).iso8601

  def text_field = find("[data-date-picker-target=input]")

  def type(text)
    text_field.set(text)
    text_field.send_keys(:enter)
  end

  def pressed_days
    page.evaluate_script(<<~JS)
      Array.from(document.querySelectorAll("button[aria-pressed=true]"), (day) => day.dataset.calendarDateParam)
    JS
  end

  def keep_inputs
    page.execute_script(<<~JS)
      document.addEventListener("turbo:before-morph-element", (event) => {
        if (event.target.matches("input")) event.preventDefault()
      })
    JS
  end

  def in_german
    page.driver.browser.page.command("Emulation.setLocaleOverride", locale: "de-DE")
    yield
  ensure
    page.driver.browser.page.command("Emulation.setLocaleOverride")
  end

  # Yields while the server is still answering.
  def save_slowly(**state)
    BrowserHarness.server_state = BrowserHarness.server_state.merge(slow: 0.5, **state)
    expect_a_morph
    click_button "Save"

    assert_selector "form[aria-busy]"
    yield
    wait_for_the_morph
  end

  def field = find("[data-date-picker-target=hidden]", visible: :all).value

  def test_the_fields_day_is_pressed_from_the_start
    open_picker

    assert_equal [day(5)], pressed_days
  end

  ["due_on", nil].each do |name|
    kind = name ? "named" : "nameless"

    define_method(:"test_no_day_is_pressed_once_a_#{kind}_field_is_cleared") do
      open_picker(name: name)
      type("")

      assert_empty pressed_days
    end

    define_method(:"test_the_typed_day_is_pressed_in_a_#{kind}_field") do
      open_picker(name: name)
      type(day(20))

      assert_equal [day(20)], pressed_days
    end

    define_method(:"test_a_typed_date_stays_in_a_#{kind}_field_and_its_calendar_after_a_refresh") do
      open_picker(name: name)
      type(day(20))
      2.times { refresh_page(name: name, day: 7) }

      assert_equal day(20), find("#dp-input").value
      assert_equal [day(20)], pressed_days
      assert_equal day(20), field if name
    end

    define_method(:"test_a_#{kind}_field_nobody_touched_follows_the_server") do
      open_picker(name: name)
      refresh_page(name: name, day: 7)

      assert_equal day(7), find("#dp-input").value
      assert_equal [day(7)], pressed_days
      assert_equal day(7), field if name
    end

    define_method(:"test_a_#{kind}_field_the_server_emptied_leaves_no_day_pressed") do
      open_picker(name: name)
      refresh_page(name: name, day: nil)

      assert_equal "", find("#dp-input").value
      assert_empty pressed_days
    end
  end

  def test_a_value_with_a_time_keeps_its_day_pressed_after_a_refresh
    noon = Time.utc(Date.current.year, Date.current.month, 5, 12)
    open_picker(time: noon)

    assert_equal [day(5)], pressed_days
    refresh_page

    assert_equal [day(5)], pressed_days
  end

  def test_a_cleared_field_stays_cleared_while_paging
    open_picker
    type("")
    find("#dp-trigger").click
    find("button[aria-label='Next month']").click
    find("button[aria-label='Previous month']").click

    assert_empty pressed_days
  end

  def test_a_picked_day_gives_way_to_a_typed_one
    open_picker
    find("#dp-trigger").click
    find("button[data-calendar-date-param='#{day(12)}']").click

    assert_equal [day(12)], pressed_days
    type(day(20))

    assert_equal [day(20)], pressed_days
  end

  def test_a_rejected_entry_leaves_the_stored_day_pressed
    open_picker
    type("not a date")

    assert_equal [field], pressed_days
  end

  def test_a_picked_date_stays_after_a_refresh
    open_picker(day: nil, format: :long)
    find("#dp-trigger").click
    find("button[data-calendar-date-param='#{day(12)}']").click
    refresh_page

    assert_equal Date.current.change(day: 12).strftime("%B %-d, %Y"), find("#dp-input").value
    assert_equal [day(12), [day(12)]], [field, pressed_days]
  end

  def test_a_cleared_field_stays_cleared_after_a_refresh
    open_picker
    type("")
    refresh_page

    assert_equal ["", "", []], [find("#dp-input").value, field, pressed_days]
  end

  # Nothing is stored until it is committed, so the stored date is still the server's.
  def test_half_typed_text_stays_with_the_cursor_where_it_was
    open_picker
    page.execute_script("document.querySelector('#dp-input').select()")
    press("2026-")
    3.times { press(:Left) }
    refresh_page(day: 7)

    assert_equal "2026-", find("#dp-input").value
    assert_equal [2, day(7), [day(7)]], [page.evaluate_script("document.querySelector('#dp-input').selectionStart"), field, pressed_days]
  end

  def test_a_rejected_entry_keeps_its_text_and_its_error
    open_picker
    type("not a date")
    error = find("#dp-error", visible: :all).text(:all)
    refresh_page

    refute_empty error
    assert_equal ["not a date", "true", error],
      [find("#dp-input").value, find("#dp-input")["aria-invalid"], find("#dp-error", visible: :all).text(:all)]
    assert_no_stimulus_errors
  end

  def test_once_the_server_has_the_date_it_can_change_it
    open_picker
    type(day(20))
    refresh_page(day: 20)
    refresh_page(day: 7)

    assert_equal [day(7), day(7), [day(7)]], [find("#dp-input").value, field, pressed_days]
  end

  def test_a_date_that_is_no_longer_allowed_gives_way_to_the_servers
    open_picker
    type(day(20))
    refresh_page(max: 15)

    assert_equal [day(5), day(5), [day(5)]], [find("#dp-input").value, field, pressed_days]
  end

  # An "add another" form comes back blank after it saves.
  def test_saving_the_form_gives_the_date_back_to_the_server
    open_picker(day: nil, path: "refresh/date_picker#{guarded}")
    type(day(20))
    expect_a_morph
    click_button "Save"
    wait_for_the_morph

    assert_equal ["", "", []], [find("#dp-input").value, field, pressed_days]
  end

  def test_a_date_picked_while_the_form_is_saving_stays
    open_picker(day: nil, path: "refresh/date_picker#{guarded}")
    type(day(20))
    save_slowly(day: 20) do
      find("#dp-trigger").click
      find("button[data-calendar-date-param='#{day(12)}']").click
    end

    assert_equal [day(12), day(12), [day(12)]], [find("#dp-input").value, field, pressed_days]
    refresh_page(day: 20)

    assert_equal [day(12), day(12), [day(12)]], [find("#dp-input").value, field, pressed_days]
  end

  def test_a_date_put_back_while_the_form_is_saving_stays_put_back
    open_picker(path: "refresh/date_picker#{guarded}")
    type(day(20))
    save_slowly(day: 20) { type(day(5)) }

    assert_equal [day(5), day(5), [day(5)]], [find("#dp-input").value, field, pressed_days]
  end

  # The refused form shows the date it was sent, which isn't saved.
  ["due_on", nil].each do |name|
    define_method(:"test_a_refused_date_stays_in_a_#{name ? "named" : "nameless"}_field_when_someone_else_changes_the_page") do
      open_picker(name: name, path: "refresh/date_picker#{guarded}")
      type(day(20))
      save_slowly(day: 20, refuse: true) { nil }

      assert_equal [day(20), [day(20)]], [find("#dp-input").value, pressed_days]
      2.times { refresh_page(name: name, day: 7) }

      assert_equal [day(20), [day(20)]], [find("#dp-input").value, pressed_days]
      assert_equal day(20), field if name
    end
  end

  # Without an id, one is generated on every render, so a refresh replaces the text field.
  def test_a_refused_date_stays_in_a_picker_without_an_id
    BrowserHarness.server_state = {id: nil, path: "refresh/date_picker#{guarded}"}
    visit_scenario("refresh/date_picker#{guarded}")
    type(day(20))
    save_slowly(day: 20, refuse: true) { nil }

    assert_equal [day(20), day(20), [day(20)]], [text_field.value, field, pressed_days]
    refresh_page(id: nil, day: 7)

    assert_equal [day(20), day(20), [day(20)]], [text_field.value, field, pressed_days]
  end

  def test_a_date_put_back_during_a_refused_save_stays_put_back
    open_picker(path: "refresh/date_picker#{guarded}")
    type(day(20))
    save_slowly(day: 20, refuse: true) { type(day(5)) }

    assert_equal [day(5), day(5), [day(5)]], [find("#dp-input").value, field, pressed_days]
  end

  def test_reset_after_a_refused_save_puts_back_the_date_the_server_has
    open_picker(path: "refresh/date_picker#{guarded}")
    type(day(20))
    save_slowly(day: 20, refuse: true) { nil }
    page.execute_script("document.forms[0].reset()")
    page.evaluate_async_script("setTimeout(arguments[0], 20)")

    assert_equal [day(5), day(5), [day(5)]], [find("#dp-input").value, field, pressed_days]
  end

  def test_a_date_changed_and_changed_back_without_a_save_follows_the_server
    open_picker
    type(day(20))
    type(day(5))
    refresh_page(day: 7)

    assert_equal [day(7), day(7), [day(7)]], [find("#dp-input").value, field, pressed_days]
  end

  def test_a_nameless_fields_date_typed_while_the_form_is_saving_stays
    open_picker(name: nil, path: "refresh/date_picker#{guarded}")
    type(day(20))
    save_slowly(day: 20) { type(day(12)) }

    assert_equal [day(12), [day(12)]], [find("#dp-input").value, pressed_days]
  end

  # Turbo's copy of the page holds the typed date in every field, so it counts as the server's.
  def test_after_the_back_button_and_a_refresh_the_field_shows_what_the_form_sends
    open_picker
    type(day(20))
    leave_and_come_back

    assert_equal [day(20), day(20), [day(20)]], [find("#dp-input").value, field, pressed_days]
    refresh_page

    assert_equal [day(5), day(5), [day(5)]], [find("#dp-input").value, field, pressed_days]
  end

  def test_reset_after_a_kept_date_puts_back_the_servers_new_one
    open_picker
    type(day(20))
    refresh_page(day: 7)

    assert_equal day(20), field
    page.execute_script("document.forms[0].reset()")
    page.evaluate_async_script("setTimeout(arguments[0], 20)")

    assert_equal [day(7), day(7), [day(7)]], [find("#dp-input").value, field, pressed_days]
  end

  # The server writes English month names, which the script can't read in another language.
  def test_a_nameless_fields_day_stays_pressed_in_a_german_browser
    in_german do
      open_picker(name: nil, format: :long)
      refresh_page

      assert_equal [day(5)], pressed_days
      refresh_page(name: nil, format: :long, day: 7)

      assert_equal [day(7)], pressed_days
    end
  end

  def test_a_nameless_field_whose_rejected_text_the_host_keeps_shows_the_servers_day
    open_picker(name: nil)
    type("not a date")
    keep_inputs
    refresh_page

    assert_equal "not a date", find("#dp-input").value
    assert_equal [day(5)], pressed_days
  end

  # A host may keep a visitor's unsaved value through a refresh.
  def test_a_value_the_host_keeps_stays_pressed
    open_picker
    type(day(20))
    keep_inputs
    refresh_page

    assert_equal day(20), field
    assert_equal [day(20)], pressed_days
    assert_no_stimulus_errors
  end
end

class DatePickerRefreshBesideAGuardSystemTest < DatePickerRefreshSystemTest
  def guarded = "/guarded"
end
