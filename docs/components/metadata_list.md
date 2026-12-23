# Metadata list

A list of facts about one thing: each label with its value, in a real `<dl>`.

## Installation

```bash
bin/rails g modelrails_ui:add metadata_list
```

Creates `app/components/ui/metadata_list_component.rb`.

## Usage

```erb
<%= ui :metadata_list, columns: 2 do |list| %>
  <% list.with_item(label: "Owner") { "Robin Example" } %>
  <% list.with_item(label: "Seats") { 12 } %>
  <% list.with_item(label: "Website") do %>
    <%= ui :link, "example.com", href: "https://example.com" %>
  <% end %>
  <% list.with_item(label: "Closed on") %>
<% end %>
```

### Empty values

An item with no block, or a blank one, shows a dash. Screen readers hear "None"
instead.

Anything else the block returns is turned into text with `to_s`, so a date, `0` or
`false` shows up. Use `l(date)` to show a date the way your readers write it. A
list is not a value: join it first, for example with `to_sentence`.

If every value could be missing, you still get a full list of dashes. Leave out
the items that don't apply when that says more.

### Layout

| `layout:` | Where the value goes |
|---|---|
| `:stacked` *(default)* | Under its label |
| `:inline` | Beside its label, moving below when there isn't room |
| `:aligned` | Beside its label, with every value starting at the same place; all of them move below when the list is narrow |

Use `:aligned` when labels differ in length and people scan down the values. A
label longer than 8rem wraps. It goes by the width of the list and not of the
screen, so it also works in a table cell or a sidebar.

`columns:` is how many columns a wide screen gets. A phone always gets one, and
three columns become two on a medium screen.

## API

| Option | Type | Default | Description |
|---|---|---|---|
| `columns` | Integer | `1` | `1`, `2` or `3` |
| `layout` | Symbol | `:stacked` | `:stacked`, `:inline` or `:aligned` |
| `**html_attrs` | Hash | — | Forwarded to the `<dl>` |

`with_item`:

| Option | Type | Default | Description |
|---|---|---|---|
| `label` | String | required | The name of the fact |
| `**html_attrs` | Hash | — | Forwarded to the `<div>` around the pair |

The value is the block. These raise `ArgumentError`: an unknown `columns:` or
`layout:`, a blank `label:`, and a list with no items.

The word "None" comes from `modelrails_ui.metadata_list.none` in your locale file.

## When to use

- A detail page shows a handful of facts about one record, such as its owner,
  status and dates.

## When not to use

- You are comparing the same facts across several records. Use `table`.
- The rows are links or have no labels. Use `list_group`.
- One number is the headline. Use `stat`.
- There may be nothing to show at all. Use `empty_state` for that case.

## Accessibility contract

- **Guarantees:** a real `<dl>`, with each `<dt>` and its `<dd>` in one `<div>`, so
  a screen reader ties each value to its label; the dash is hidden from screen
  readers, which hear "None"; 7:1 text contrast.
- **You supply:** short labels, and a heading above the list if the page needs one.
