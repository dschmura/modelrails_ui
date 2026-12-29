# Chart

Canvas-based chart powered by Chart.js. Renders bar, line, pie, doughnut, radar, and polar area charts.

Requires `chart_controller.js` (copied automatically by the generator) and the Chart.js library in your importmap.

## Setup

Download Chart.js and add it to your importmap before using this component:

```bash
bin/importmap pin chart.js
```

This saves the library in `vendor/javascript`, so it works under a Content Security Policy that blocks CDNs.

## Installation

```bash
rails g modelrails_ui:add chart
```

Creates:
- `app/components/ui/chart_component.rb`
- `app/javascript/controllers/chart_controller.js`

## Usage

```erb
<%= ui :chart,
       type: :bar,
       labels: ["Jan", "Feb", "Mar", "Apr", "May"],
       datasets: [
         { label: "Revenue", data: [120, 190, 80, 210, 150] }
       ] %>
```

```ruby
ui :chart, type: :bar, label: "Quarterly revenue vs. costs",
  labels: ["Jan", "Feb", "Mar"],
  datasets: [
    { label: "Revenue", data: [100, 200, 150] },
    { label: "Costs",   data: [80,  140, 110] }
  ]
```

## Chart types

| Type | Description |
|------|-------------|
| `:bar` | Vertical bar chart (default) |
| `:line` | Line chart |
| `:pie` | Pie chart |
| `:doughnut` | Doughnut chart |
| `:radar` | Radar/spider chart |
| `:polarArea` | Polar area chart |

## Multiple datasets

```erb
<%= ui :chart,
       type: :line,
       labels: ["Q1", "Q2", "Q3", "Q4"],
       datasets: [
         { label: "2024", data: [100, 140, 130, 180] },
         { label: "2025", data: [110, 160, 150, 200],
           background_color: "#3b82f6", border_color: "#3b82f6" }
       ] %>
```

Dataset keys use snake_case and are automatically camelized for Chart.js (e.g. `background_color:` becomes `backgroundColor`).

## Chart.js options

Pass any Chart.js `options` hash to override defaults:

```erb
<%= ui :chart,
       type: :bar,
       labels: ["A", "B", "C"],
       datasets: [{ label: "Score", data: [70, 85, 90] }],
       options: { responsive: false, plugins: { legend: { display: false } } } %>
```

## The legend

The legend is a row of buttons, one for each series, or one for each label in a pie,
doughnut or polar area chart. Pressing one hides or shows it in the drawing. A hidden one
is struck through and its button is no longer pressed.

The buttons sit above the chart, or below it with
`options: { plugins: { legend: { position: "bottom" } } }`. With `display: false` there is
no legend.

**These settings keep the legend Chart.js draws, which works with a mouse only:**

- `position: "left"`, `"right"` or `"chartArea"`
- any other legend setting, such as `align`, `labels`, `title` or `reverse`
- any of those set for every chart, in `Chart.defaults.plugins.legend`, or for every chart
  of one type, in `Chart.overrides`
- a default position for every chart that differs from where the buttons would go

Leave them out when people have to hide a series from the keyboard. A default of
`display: false` for every chart means no legend, unless a chart sets `display: true`.

Each row of buttons makes the chart 44px taller, and there are more rows on a narrow
screen. In a fixed height, such as `class: "h-64"`, the drawing keeps at least three fifths
of it and a longer legend scrolls.

Copy both files together. With only one of them new, you get the drawn legend.

## API

| Option | Type | Default | Description |
|--------|------|---------|-------------|
| `type` | Symbol | `:bar` | Chart type — see Chart types table. An unknown type FAILS LOUD (raises `ArgumentError`) — no silent fallback |
| `labels` | Array | `[]` | X-axis or category labels |
| `datasets` | Array | `[]` | Array of dataset hashes (snake_case keys are camelized) |
| `options` | Hash | `{}` | Merged into the Chart.js `options` object |
| `label` | String | `nil` | One-line summary of what the chart shows (REQUIRED for AT — see the accessibility contract). Falls back to an i18n default |
| `**html_attrs` | Hash | — | Forwarded to the `<canvas>` element |

Series with no explicit color are auto-assigned from an AAA-tuned
OKLCH palette (DEFAULT_SERIES) — never a raw hex.

## On a page that refreshes itself

When Turbo refreshes the page, the chart moves from the old numbers to the new ones. With
Reduce Motion on, it changes at once, and the first drawing and the tooltip appear at once
too. A series someone hid stays hidden while it is still there. A new `type:` or new `options:` show at
the next visit to the page.

## When to use

- A trend, a comparison or a proportion is easier to see than to read, and Chart.js
  is pinned in your importmap.

## When not to use

- The exact figures are the point — use `table`.
- There is one value against a maximum — use `progress`.

## Accessibility contract

A `<canvas>` is an opaque bitmap — pixels carry no semantics, so a chart drawn
to it is invisible to assistive tech (a WCAG 1.1.1 non-text-content failure).
We give AT THREE things, mirroring the WAI/APG "complex image" pattern:

- **Guarantees:**
  1. The canvas is a labelled graphic: `role="img"` + an `aria-label` summary
     (from `label:`, i18n-defaulted) so AT announces *what the chart is*, not an
     anonymous canvas. The component owns this — a caller can't clobber it.
  2. A **visually-hidden data table** (`.sr-only`) renders the same numbers as
     a real `<table>` (caption + `<th scope>` row/column headers), wired to the
     canvas via `aria-describedby`. Screen-reader users get the actual data, not
     just the summary — the textual equivalent the bitmap can't provide.
  3. The legend is real buttons with `aria-pressed`, so the keyboard can hide and show a
     series, and a screen reader hears which are hidden. The table keeps every number.
     The drawn legend, kept by the settings listed above, has none of this.
  - Decorative SVG/canvas chrome is `aria-hidden`; the only AT-visible content
    is the label + the table.
- **You supply:** a meaningful `label:` and well-formed `datasets:` (each with a
  `label:` so the table columns are named). Color is optional — the palette is
  AAA-tuned by default; if you override, keep series ≥3:1 against the surface
  (WCAG 1.4.11, graphics) and don't rely on color alone to distinguish series.
