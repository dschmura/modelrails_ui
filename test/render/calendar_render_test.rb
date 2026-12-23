# frozen_string_literal: true

require "render_test_helper"
load_component "calendar", "calendar_component.rb.tt"

# STRUCTURE-only render tests. The `calendar` Stimulus controller's behavior
# (prev/next paging, roving-tabindex arrow-key navigation, aria-selected /
# aria-current sync on month rebuild) is verified by an app-level 0b browser
# spec — the render harness CANNOT exercise JS. Here we assert the static
# APG date-grid scaffolding the controller relies on, plus the focus/label
# contract, never the runtime behavior itself.
class CalendarRenderTest < ViewComponent::TestCase
  include ActiveSupport::Testing::TimeHelpers

  # A fixed month so the grid layout is deterministic. June 2026 begins on a
  # Monday; the 15th is a Monday in the second visible week.
  JUNE = Date.new(2026, 6, 15)

  # `travel_to` a bare Date (or an ActiveSupport::TimeWithZone) round-trips
  # through Date#to_time / TimeWithZone#to_time, which on Rails <8.1 collapses
  # back to the HOST's system-local offset (time_helpers.rb: `now.getlocal`).
  # West of UTC that lands "today" on the day BEFORE JUNE — see #117. Passing
  # an already-local ::Time (Time.local, not Date/TimeWithZone) skips that
  # conversion entirely: `getlocal` is a no-op on a Time already in the host's
  # local zone, so this is same-day regardless of Rails version or host TZ.
  JUNE_NOON = Time.local(JUNE.year, JUNE.month, JUNE.day, 12)

  def render_default(**opts)
    render_inline(UI::CalendarComponent.new(month: JUNE, **opts))
  end

  # --- The month is a named grid (APG date-grid) -----------------------------

  # The whole month is one `role="grid"` whose accessible name is the month/year
  # caption — a screen reader announces "June 2026 grid" on entry.
  def test_month_is_a_grid_named_by_the_month_and_year
    render_default

    assert_selector "div[role='grid'][aria-label='June 2026'][data-calendar-target='grid']"
  end

  # The weekday header is a row of columnheaders (not bare divs), each with a
  # full-day-name expansion via <abbr title>.
  def test_weekday_header_is_a_row_of_columnheaders
    render_default

    assert_selector "[role='grid'] [role='row'] [role='columnheader']", count: 7
    assert_selector "[role='columnheader'] abbr[title='Sunday']", text: "Su"
    assert_selector "[role='columnheader'] abbr[title='Saturday']", text: "Sa"
  end

  # 6 week rows of 7 gridcells each = a full 42-cell month grid; every gridcell
  # wraps a real day <button>.
  def test_grid_has_six_week_rows_of_seven_day_gridcells
    render_default

    # 1 weekday header row + 6 week rows.
    assert_selector "[role='grid'] [role='row']", count: 7
    assert_selector "[role='gridcell']", count: 42
    assert_selector "[role='gridcell'] button[type='button']", count: 42
  end

  # --- Today + selected must keep on-color text ------------------------------

  # Regression: when the selected day IS today, the today indicator must not
  # override the selected fill's on-color text. The today cell carried
  # `text-text-heading`, which won the cascade over DAY_SEL's
  # `text-text-on-interactive` and put heading text on the bg-interactive fill —
  # a dark-mode contrast failure the app's preview-host axe spec caught.
  def test_today_when_also_selected_keeps_on_interactive_text
    travel_to(JUNE_NOON) do # JUNE is today, so today == the selected day
      render_inline(UI::CalendarComponent.new(month: JUNE, selected: JUNE))
    end

    today = page.find("button[aria-current='date'][data-state='on']")

    assert_includes today[:class].split, "data-[state=on]:bg-interactive"
    assert_includes today[:class].split, "data-[state=on]:text-text-on-interactive"
    refute_includes today[:class].split, "text-text-heading"
  end

  # --- Day buttons carry a full-date accessible name -------------------------

  # The bare day number is not enough out of column/row context — each day
  # button's accessible name is the full date.
  def test_day_buttons_have_full_date_aria_labels
    render_default

    assert_selector "button[aria-label='15 June 2026']", text: "15"
    assert_selector "button[aria-label='1 June 2026']", text: "1"
  end

  # --- Selected / today state -------------------------------------------------

  def test_selected_day_is_marked_on_the_cell_and_the_button
    render_default(selected: JUNE)

    assert_selector "[role='gridcell'][aria-selected='true'] button[aria-pressed='true']", text: "15"
    # Sibling cells are not selected.
    assert_selector "[role='gridcell'][aria-selected='false']", minimum: 1
  end

  def test_today_carries_aria_current_date
    travel_to(JUNE_NOON) do
      render_inline(UI::CalendarComponent.new(month: JUNE))
    end

    assert_selector "button[aria-current='date']", text: JUNE.day.to_s
  end

  def test_today_and_the_days_outside_the_month_are_marked_before_the_controller_runs
    travel_to(JUNE_NOON) do
      render_inline(UI::CalendarComponent.new(month: JUNE))
    end

    assert_selector "button[data-today='true']", count: 1, text: "15"
    assert_selector "button[data-outside='true']", count: 12
    assert_selector "button[data-outside='false']", count: 30
  end

  # No selection + a month that is not the current month ⇒ no aria-current/aria-selected.
  def test_no_selection_no_today_means_no_marked_day
    render_default # June 2026, no selected:

    assert_no_selector "button[aria-pressed='true']"
    assert_no_selector "[role='gridcell'][aria-selected='true']"
  end

  # --- Roving tabindex (exactly one tabbable day) ----------------------------

  # APG: exactly one day button is in the tab order; the rest are reached with
  # the keyboard. With a selection, the selected day is the tabbable one.
  def test_exactly_one_day_is_tabbable_and_it_is_the_selected_day
    render_default(selected: JUNE)

    assert_selector "button[data-calendar-date-param][tabindex='0']", count: 1
    assert_selector "button[tabindex='0'][aria-label='15 June 2026']"
    assert_selector "button[data-calendar-date-param][tabindex='-1']", count: 41
  end

  # Without a selection (and a month that does not contain today) the first of
  # the month is the single tabbable cell.
  def test_first_of_month_is_tabbable_when_nothing_is_selected
    # A month far from "today" so today isn't shown and can't claim the roving slot.
    render_inline(UI::CalendarComponent.new(month: Date.new(2030, 3, 10)))

    assert_selector "button[data-calendar-date-param][tabindex='0']", count: 1
    assert_selector "button[tabindex='0'][aria-label='1 March 2030']"
  end

  def test_the_tab_stop_is_the_first_allowed_day_when_the_first_is_disabled
    render_inline(UI::CalendarComponent.new(month: Date.new(2030, 3, 1), min: Date.new(2030, 3, 5)))

    assert_selector "button[data-calendar-date-param][tabindex='0']", count: 1
    assert_selector "button[tabindex='0'][aria-label='5 March 2030']:not([disabled])"
  end

  def test_a_disabled_selected_day_is_not_the_tab_stop
    render_default(selected: JUNE, min: JUNE + 1)

    assert_selector "button[tabindex='0'][aria-label='16 June 2026']:not([disabled])"
  end

  def test_no_day_is_a_tab_stop_when_every_day_is_disabled
    render_default(max: Date.new(2026, 1, 1))

    assert_no_selector "button[data-calendar-date-param][tabindex='0']"
  end

  # Day buttons wire both selection and keyboard navigation actions.
  def test_day_buttons_wire_select_and_navigate_actions
    render_default

    assert_selector "button[data-action~='click->calendar#selectDay']", minimum: 1
    assert_selector "button[data-action~='keydown->calendar#navigate']", minimum: 1
  end

  # --- Prev/next month controls ----------------------------------------------

  # Prev/next are real i18n-labelled buttons (not icon-only-unlabelled) carrying
  # the AAA offset focus-ring and a 44px target.
  def test_prev_next_are_i18n_labelled_focus_ring_buttons
    render_default

    assert_selector "button.focus-ring[aria-label='Previous month'][data-action~='click->calendar#prevMonth']"
    assert_selector "button.focus-ring[aria-label='Next month'][data-action~='click->calendar#nextMonth']"
    # 44px AAA target floor.
    assert_selector "button.size-11[aria-label='Previous month']"
  end

  # The chevron SVG is decorative — hidden from the a11y tree so the button's
  # aria-label is the sole accessible name.
  def test_chevron_is_decorative
    render_default

    assert_selector "button[aria-label='Previous month'] svg[aria-hidden='true']"
  end

  # --- Focus-ring contract ----------------------------------------------------

  # Day buttons carry the offset focus-ring (not a box-shadow ring).
  def test_day_buttons_carry_the_focus_ring
    render_default

    assert_selector "[role='gridcell'] button.focus-ring", minimum: 42
  end

  # Regression guard: the box-shadow ring / outline-none anti-pattern must never
  # come back (it's clipped by overflow:hidden and vanishes in forced-colors).
  def test_no_box_shadow_ring_or_outline_none
    render_default
    html = page.native.to_html

    refute_includes html, "focus-visible:ring-"
    refute_includes html, "outline-none"
  end

  # --- weekday_start enum -----------------------------------------------------

  def test_monday_start_reorders_the_columns
    render_default(weekday_start: :monday)

    headers = page.all("[role='columnheader'] abbr").map(&:text)

    assert_equal "Mo", headers.first
    assert_equal "Su", headers.last
  end

  # Fail loud: an unknown weekday_start would silently mis-order columns.
  def test_unknown_weekday_start_raises
    assert_raises(ArgumentError) do
      render_inline(UI::CalendarComponent.new(weekday_start: :wednesday))
    end
  end

  # --- Form integration -------------------------------------------------------

  def test_renders_a_hidden_input_when_named_and_selected
    render_default(name: "event[date]", selected: JUNE)

    assert_selector "input[type='hidden'][name='event[date]'][value='2026-06-15']", visible: :all
  end

  def test_renders_an_empty_hidden_input_when_named_and_nothing_is_selected
    render_default(name: "event[date]")

    assert_selector "input[type='hidden'][name='event[date]']:not([value])", visible: :all
  end

  def test_renders_no_hidden_input_without_a_name
    render_default(selected: JUNE)

    assert_no_selector "input[type='hidden']", visible: :all
  end

  # --- What the controller redraws the grid from ------------------------------

  def test_the_tab_stop_goes_outside_the_month_when_only_those_days_are_allowed
    render_default(min: Date.new(2026, 7, 2), max: Date.new(2026, 7, 3))

    assert_selector "button[tabindex='0']", count: 1
    assert_selector "button[tabindex='0'][data-calendar-date-param='2026-07-02']"
  end

  def test_the_root_carries_the_selection_the_bounds_and_the_week_start
    render_default(selected: JUNE, min: JUNE - 5, max: JUNE + 5, weekday_start: :monday)

    assert_selector "div[data-calendar-week-start-value='1'][data-calendar-selected-value='2026-06-15']" \
                    "[data-calendar-min-value='2026-06-10'][data-calendar-max-value='2026-06-20']"
  end

  def test_a_time_is_read_as_its_date
    midnight = Time.utc(2026, 6, 10)
    render_default(name: "due", selected: midnight, min: midnight, max: Time.utc(2026, 6, 20, 17))

    assert_selector "div[data-calendar-selected-value='2026-06-10']" \
                    "[data-calendar-min-value='2026-06-10'][data-calendar-max-value='2026-06-20']"
    assert_selector "input[name='due'][value='2026-06-10']", visible: :all
    assert_selector "button[data-calendar-date-param='2026-06-20']:not([disabled])"
  end

  # --- html_attrs passthrough -------------------------------------------------

  # html_attrs pass through onto the root AND the calendar controller wiring is
  # preserved (a caller-supplied data: must not clobber data-controller).
  def test_passes_through_html_attrs_and_preserves_the_controller
    render_inline(UI::CalendarComponent.new(month: JUNE, id: "due-date", data: {testid: "cal"}))

    assert_selector "div#due-date[data-controller='calendar'][data-testid='cal']"
    assert_selector "div[data-calendar-month-value='2026-06-01']"
  end

  def test_a_callers_data_adds_to_the_wiring_and_does_not_replace_it
    render_default(selected: JUNE, data: {
      :controller => "report", :selected => "row", "calendar_selected_value" => "2026-01-01", :calendar_month_value => "2026-01-01"
    })
    root = page.find("div[data-controller]")

    assert_equal %w[calendar report], root["data-controller"].split
    assert_equal %w[2026-06-15 2026-06-01 row],
      [root["data-calendar-selected-value"], root["data-calendar-month-value"], root["data-selected"]]
    assert_equal 1, rendered_content.scan("data-calendar-selected-value").size
  end

  def test_a_callers_dashed_data_keys_do_not_replace_the_wiring_either
    render_default(selected: JUNE, data: {"calendar-month-value" => "2020-01-01", "calendar-selected-value" => "2020-01-01", "row-id" => 7})

    assert_equal 1, rendered_content.scan("data-calendar-month-value").size
    assert_selector "div[data-calendar-month-value='2026-06-01'][data-calendar-selected-value='2026-06-15'][data-row-id='7']"
  end

  def test_no_day_is_marked_pressed_or_selected_without_a_selection
    render_default

    assert_selector "[role=gridcell][aria-selected='false'] button[aria-pressed='false']", count: 42
  end

  # A caller-supplied class merges onto the root without clobbering the container tokens.
  def test_merges_caller_class_onto_the_root
    render_default(class: "mt-4")

    assert_selector "div.mt-4.bg-surface-overlay"
  end
end
