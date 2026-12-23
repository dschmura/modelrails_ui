# Stat

One headline number with its label, and optionally how it changed.

## Installation

```bash
bin/rails g modelrails_ui:add stat
```

Creates `app/components/ui/stat_component.rb`.

## Usage

```erb
<%= ui :stat, label: "Sign-ups" do %>1,204<% end %>
```

With a change since last time:

```erb
<%= ui :stat, label: "Sign-ups", delta: "12%", direction: :up,
       sentiment: :positive, hint: "Since last month" do %>1,204<% end %>
```

This reads "Up 12%". Pass the size of the change without a plus or minus sign,
because the word already says which way it went.

### Direction and sentiment are separate

`direction:` is which way the number moved. `sentiment:` is whether that is good
news. Rising costs go up and are bad:

```erb
<%= ui :stat, label: "Running costs", delta: "12%", direction: :up,
       sentiment: :negative, hint: "Over budget" do %>$4,310<% end %>
```

`sentiment:` only changes the color, so some readers won't see it. If good or bad
matters, say it in words too, as "Over budget" does here.

## API

| Option | Type | Default | Description |
|---|---|---|---|
| `label` | String | required | What the number counts |
| `delta` | String | `nil` | The size of the change |
| `direction` | Symbol | `nil` | `:up`, `:down` or `:flat`. Adds the word and an arrow |
| `sentiment` | Symbol | `:neutral` | `:neutral`, `:positive` or `:negative` |
| `hint` | String | `nil` | A short line under the number |
| `**html_attrs` | Hash | — | Forwarded to the outer `<div>` |

The value is the block. It appears exactly as you pass it, so format it first,
for example with `number_with_delimiter`.

These raise `ArgumentError`: a blank `label:`, no value, an unknown `direction:`
or `sentiment:`, and a `direction:` with no `delta:`.

The words come from `modelrails_ui.stat.up`, `.down` and `.flat` in your locale
file.

## When to use

- A dashboard or summary page leads with a few key numbers.

## When not to use

- You have several ordinary facts about one record. Use `metadata_list`.
- The number is part of a known total. Use `meter`.
- The shape of the change matters more than its size. Use `sparkline` beside the
  number, or `chart`.

## Accessibility contract

- **Guarantees:** the direction is a visible word, not only an arrow or a color;
  the arrow is hidden from screen readers; no heading element, so a row of stats
  doesn't change the page's outline; 7:1 text contrast.
- **You supply:** a label that makes sense on its own, a heading above a group of
  stats, and words for good or bad news when that matters.
