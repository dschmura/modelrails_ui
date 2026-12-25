# Command

Command palette dialog with a search input and filterable item list. Opens over an overlay on trigger click.
Opened on a `with_trigger` click or the global `⌘K` / `Ctrl+K` shortcut; filtering and
keyboard navigation live in the `command` Stimulus controller shipped alongside this
component.

With several palettes on a page, the shortcut closes the open one. If none is open, it
opens the first one that can be used, skipping any behind a modal dialog or in a closed
one. A palette left open behind a modal dialog stays open, and no other opens.

Requires `command_controller.js` (copied automatically by the generator).

## Installation

```bash
rails g modelrails_ui:add command
```

Creates `app/components/ui/command_component.rb`.

## Usage

```erb
<%= ui :command do |cmd| %>
  <% cmd.with_trigger { ui :button, "⌘K", variant: :outline, tone: :neutral } %>

  <%# Group heading + items %>
  <div class="<%= UI::CommandComponent::GROUP_WRAPPER %>" data-command-group>
    <p class="<%= UI::CommandComponent::GROUP %>">Pages</p>
    <button class="<%= UI::CommandComponent::ITEM %>" type="button" data-command-value="Dashboard">
      Dashboard
      <span class="<%= UI::CommandComponent::SHORTCUT %>">⌘D</span>
    </button>
    <button class="<%= UI::CommandComponent::ITEM %>" type="button" data-command-value="Settings">Settings</button>
  </div>

  <hr class="<%= UI::CommandComponent::SEPARATOR %>">

  <div class="<%= UI::CommandComponent::GROUP_WRAPPER %>" data-command-group>
    <p class="<%= UI::CommandComponent::GROUP %>">Actions</p>
    <button class="<%= UI::CommandComponent::ITEM %>" type="button" data-command-value="New document">New document</button>
  </div>
<% end %>
```

## Filtering

The search input filters visible items client-side. Any item whose `data-command-value` does not match the query is hidden, and so is a `data-command-group` with no visible items. When no items match, a "No results found." message is shown automatically.

## Keyboard

`Tab` and `Shift+Tab` go around the search field and the visible items, and never
leave the open palette.

Closing returns focus to what had it before the palette opened, unless something else
on the page has taken focus.

`Escape` closes one layer at a time: a dialog opened over the palette first, then the
palette, then a dialog the palette is in.

## Panel CSS constants

| Constant | Use for |
|----------|---------|
| `GROUP_WRAPPER` | Container `<div>` for a group |
| `GROUP` | Group heading `<p>` |
| `ITEM` | Actionable `<button>` or `<a>` items |
| `SHORTCUT` | Keyboard shortcut hint placed inside an item |
| `SEPARATOR` | `<hr>` rule between groups |

## API

| Option | Type | Default | Description |
|--------|------|---------|-------------|
| `**html_attrs` | Hash | — | Forwarded to the outer `<div>` |

| Slot | Required | Description |
|------|----------|-------------|
| `trigger` | No | Element that opens the command palette on click |

## When to use

- You need a keyboard-first launcher to jump to pages or fire actions
  (the spotlight / ⌘K pattern).

## When not to use

- A trigger opens a short list of *actions* with no search — use
  `dropdown_menu` (the APG menu-button pattern).
- You're selecting a value to submit in a form — use a `select`/listbox.

## Accessibility contract (WAI-ARIA APG combobox + listbox)

- **Guarantees:** the search input is a `role="combobox"` with
  `aria-expanded`, `aria-controls` (→ the list) and `aria-autocomplete="list"`;
  the list is a named `role="listbox"`; the controller promotes each
  `[data-command-value]` item to `role="option"` with a stable id and tracks
  the highlighted option via `aria-activedescendant` (DOM focus stays on the
  input — ↑/↓ move the active option, Enter activates it, Escape closes).
  The search input and the items are at least 44px high. The input's row shows the focus outline while the
  input has focus, and items carry the AAA `focus-ring`; the empty-state message is an
  i18n-labelled live region.
  In a short window the list gets lower, so that its last item can still be reached.
- **You supply:** an optional `with_trigger` slot and the grouped item markup
  (use the exposed `GROUP_WRAPPER` / `GROUP` / `ITEM` / `SHORTCUT` /
  `SEPARATOR` constants). Each actionable item must carry a
  `data-command-value` (the text the filter matches on). Optional
  `data-command-keywords` adds synonyms an item can be found by without
  showing them in its label ("configuration" finding Settings).

## Sizes

`sm` · `md` · `lg` — the centered panel's max width.
