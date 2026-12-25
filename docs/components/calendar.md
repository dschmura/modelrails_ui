# Calendar

Month-grid calendar with selectable days, today highlight, min/max bounds, and prev/next navigation. Selected/today dates are highlighted; `min`/`max` disable days outside the range. The month label and grid contents are kept in sync by the `calendar` Stimulus controller (prev/next paging + roving-tabindex arrow-key navigation across the grid).

Requires `calendar_controller.js` (copied automatically by the generator).

## Installation

```bash
rails g modelrails_ui:add calendar
```

Creates `app/components/ui/calendar_component.rb`.

## Usage

```erb
<%# Standalone (no form) %>
<%= ui :calendar %>

<%# With selected date %>
<%= ui :calendar, selected: Date.today %>
```

## With a form

Pass `name:` to add a hidden input that submits the selected date in ISO 8601 format (`YYYY-MM-DD`). Until a day is picked it submits a blank value, as an empty text field does.

A picked date stays when Turbo refreshes the page, until its form saves, or `min:`/`max:` no longer allow it. After that, and when nobody has changed the date, the server's shows. A date picked while the form is saving stays too, and so does one whose form came back with errors. Inside a `<turbo-frame>` both are still lost: the frame replaces the calendar.

```erb
<%= form_with model: @booking do |f| %>
  <%= ui :calendar, name: "booking[date]", selected: @booking.date %>
  <%= ui :button, "Reserve", type: "submit" %>
<% end %>
```

## Specific month

```erb
<%= ui :calendar, month: Date.new(2025, 12, 1) %>
```

## Date bounds

```erb
<%= ui :calendar,
       name: "availability[date]",
       min: Date.today,
       max: Date.today + 90 %>
```

Days outside `min`/`max` are disabled in every month, not only the first one shown.
The previous and next buttons still turn to months outside the range, where every
day is disabled. The keyboard stays inside the range: an arrow key does nothing
when it would reach a disabled day, Home/End stop at the last allowed day of the
row, and PageUp/PageDown do nothing when the month they would show has no allowed
day.

## API

| Option | Type | Default | Description |
|--------|------|---------|-------------|
| `selected` | Date | `nil` | Highlighted selected day |
| `month` | Date | `Date.today` | Month displayed on load |
| `name` | String | `nil` | Form field name for the hidden input |
| `min` | Date | `nil` | Earliest selectable date (earlier days are disabled) |
| `max` | Date | `nil` | Latest selectable date (later days are disabled) |
| `weekday_start` | Symbol | `:sunday` | `:sunday` or `:monday` — first column of the grid |
| `**html_attrs` | Hash | — | Forwarded to the outer `<div>` |

## When to use

- You need an inline month picker the user navigates by mouse OR keyboard.

## When not to use

- You only need a native date field — use `<input type="date">` (the OS picker
  is already accessible and localized).

## Accessibility contract

- **Guarantees:** the month is a `role="grid"` with an accessible name (the
  month/year caption); the weekday header is a `role="row"` of
  `role="columnheader"` cells; each day is a `role="gridcell"` wrapping a real
  `<button>` whose accessible name is the full localized date ("15 June 2026");
  the selected day carries `aria-selected="true"`, today carries
  `aria-current="date"`; exactly one day is in the tab order (roving tabindex),
  never a disabled one, so a grid with no allowed day has none; the controller
  moves focus with ←/→ (day), ↑/↓ (week), Home/End (row ends), PageUp/PageDown
  (month); prev/next are i18n-labelled `<button>`s (not
  icon-only-unlabelled); and every control carries the AAA offset `focus-ring`.
- **You supply:** `selected:`/`month:` Dates and optional `min:`/`max:` bounds.
- `month:` Date — controls which month is shown (defaults to today)
