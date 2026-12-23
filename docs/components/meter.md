# Meter

A labeled bar showing an amount within a known range, such as storage used.

## Installation

```bash
bin/rails g modelrails_ui:add meter
```

Creates `app/components/ui/meter_component.rb`.

## Usage

```erb
<%= ui :meter, label: "Seats used", value: 18, max: 25 %>
```

The label and "18 of 25" both show above the bar. Pass `value_text:` to write the
amount yourself:

```erb
<%= ui :meter, label: "Storage used", value: 9.2, max: 10,
       value_text: "9.2 GB of 10 GB, almost full", tone: :danger %>
```

`tone:` only changes the color, so say what it means in words too, as "almost
full" does here.

### Meter or progress?

| | `meter` | `progress` |
|---|---|---|
| Shows | An amount | A task moving to completion |
| Example | 7 GB of 10 GB used | An upload that is 70% done |
| Is full good? | It depends | Yes, the task is finished |

Decimals are rounded to two places, or to more when the range is small.

When `min:` isn't `0`, "18 of 25" doesn't tell the whole story. Use `value_text:`
to give the range, such as "18 °C, between 15 °C and 25 °C".

### Values outside the range

A value below `min:` or above `max:` is moved to the nearest end. This applies to
the bar, the visible text and what a screen reader hears. To say that something is
over its limit, use `value_text:`.

## API

| Option | Type | Default | Description |
|---|---|---|---|
| `value` | Numeric | required | The amount |
| `label` | String | required | What is being measured. Shown above the bar |
| `min` | Numeric | `0` | The low end of the range |
| `max` | Numeric | `100` | The high end of the range |
| `value_text` | String | `nil` | Replaces "18 of 25", and is what a screen reader announces |
| `tone` | Symbol | `:neutral` | `:neutral`, `:info`, `:success`, `:warning` or `:danger` |
| `**html_attrs` | Hash | — | Forwarded to the outer `<div>` |

These raise `ArgumentError`: a blank `label:`, an unknown `tone:`, a `min:` that
isn't less than `max:`, and a `value:`, `min:` or `max:` that isn't a finite number.

Pass an `id:` if you need the same label id on every render. Without one, the
label gets a random id.

The "of" text comes from `modelrails_ui.meter.readout` in your locale file.

## When to use

- You are showing how much of a known total is used, filled or scored.

## When not to use

- A task is moving to completion. Use `progress`.
- There is no maximum. Use `stat`.
- Someone needs to change the value. Use `range`.

## Accessibility contract

- **Guarantees:** `role="meter"` with its value and range, named by the visible
  label; the amount is always written out, so the bar is never the only sign; the
  track and fill stay visible in forced colors mode.
- **You supply:** a label that says what is measured, and words for what the tone
  means.
