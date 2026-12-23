# Sparkline

A small line showing the shape of a trend. It is inline SVG with no JavaScript.

## Installation

```bash
bin/rails g modelrails_ui:add sparkline
```

Creates `app/components/ui/sparkline_component.rb`.

## Usage

Beside text that already gives the numbers, leave the label out:

```erb
Sign-ups: 12 today, up from 3 on Monday
<%= ui :sparkline, values: [3, 5, 4, 8, 7, 12] %>
```

On its own, say what the line shows:

```erb
<%= ui :sparkline, values: [3, 5, 4, 8, 7, 12],
       label: "Sign-ups rose from 3 to 12 this week" %>
```

### Size and color

The line takes the color of the text around it. Change either with `class:`:

```erb
<%= ui :sparkline, values: @daily_totals, class: "h-10 w-full text-success" %>
```

The line keeps its thickness at any size.

### What each set of values draws

| Values | Drawn as |
|---|---|
| Two or more | A line from the lowest value to the highest |
| All the same | A flat line in the middle |
| One | A short flat line in the middle |
| None | An empty space of the same size |

The lowest value always sits at the bottom, so two sparklines side by side don't
share a scale.

## API

| Option | Type | Default | Description |
|---|---|---|---|
| `values` | Array of Numeric | required | The points, oldest first |
| `label` | String | `nil` | What the line shows, for screen readers |
| `**html_attrs` | Hash | — | Forwarded to the `<svg>` |

A `nil`, a string or any other value that isn't a finite number raises
`ArgumentError`. Decide what a gap in your data means before you pass it: leave
the point out, or use `0`.

## When to use

- A number needs a hint of how it got there, in a table cell or beside a `stat`.

## When not to use

- People need to read exact values, compare series or see dates. Use `chart`.
- You are showing one amount out of a total. Use `meter`.

## Accessibility contract

- **Guarantees:** with a `label:`, one named image; without one, hidden from
  screen readers; the line follows the text color, including in forced colors mode.
- **You supply:** a `label:` that states the trend, such as "Sign-ups rose from 3
  to 12 this week", unless text beside the line already does. "Sparkline" or
  "chart" says nothing useful.
