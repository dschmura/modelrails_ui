# SpeedDial

Floating action button (FAB) that expands into a stack of sub-action buttons on click.

Requires `speed_dial_controller.js` (copied automatically by the generator).

## Installation

```bash
rails g modelrails_ui:add speed_dial
```

Creates `app/components/ui/speed_dial_component.rb`.

## Usage

```erb
<%= ui :speed_dial do |dial| %>
  <% dial.with_action(label: "New document", href: new_document_path) %>
  <% dial.with_action(label: "Upload file",  href: uploads_path) %>
  <% dial.with_action(label: "New folder",   href: new_folder_path) %>
<% end %>
```

```ruby
ui :speed_dial do |dial|
  dial.with_action(label: "New document", href: "/docs/new")
  dial.with_action(label: "Upload", data: { action: "..." })
end
```

## Position

| Position | Description |
|----------|-------------|
| `:bottom_right` | Fixed bottom-right (default) |
| `:bottom_left` | Fixed bottom-left |
| `:bottom_center` | Fixed bottom-center |

The actions line up with the button: with its right edge, its left edge or its middle. A label
too long for the screen wraps.

```erb
<%= ui :speed_dial, position: :bottom_left do |dial| %>
  <% dial.with_action(label: "Add item", href: new_item_path) %>
<% end %>
```

## Button actions (no link)

Pass a block with `data-*` attributes instead of `href:` for JavaScript-triggered actions:

```erb
<%= ui :speed_dial do |dial| %>
  <% dial.with_action(label: "Share", data: { action: "click->share#open" }) %>
<% end %>
```

## Keyboard

| Key | What it does |
|---|---|
| Enter or Space on the button | Opens the actions, or closes them |
| Tab, with the actions open | Goes from the button into the actions, starting with the one next to it |
| Tab, on the last action | Leaves and closes the actions |
| Escape | Closes the actions. Focus goes back to the button if it was on an action. A dialog open on top closes first |

## API

### SpeedDialComponent

| Option | Type | Default | Description |
|--------|------|---------|-------------|
| `position` | Symbol | `:bottom_right` | `:bottom_right`, `:bottom_left`, or `:bottom_center` |
| `**html_attrs` | Hash | — | Forwarded to the outer `<div>` |

### ActionComponent (via `with_action`)

| Option | Type | Required | Description |
|--------|------|----------|-------------|
| `label` | String | Yes | Button text |
| `href` | String | No | Renders `<a>` when present; otherwise renders `<button>` |
| `**html_attrs` | Hash | — | Forwarded to the `<a>` or `<button>` |

## When to use

- A screen has one floating primary action that fans out into a few related ones.

## When not to use

- There is one action — use `button`.
- The actions belong to a row or a control rather than to the screen — use
  `dropdown_menu`.

## Accessibility contract

- The FAB is a **disclosure trigger**: it carries `aria-expanded` (synced to the
  open state by the `speed-dial` controller) + `aria-controls` pointing at the
  hidden action panel, and an i18n accessible name (it's an icon-only button).
- The FAB and every action carry the AAA offset `focus-ring` (never a box-shadow
  `ring`, which is clipped by `overflow:hidden` ancestors and vanishes in
  forced-colors mode).
- The FAB and every action are at least 44px high.
- The `+` glyph is decorative (`aria-hidden`); the accessible name comes from
  `aria-label`.
- `position:` is fail-loud — an unknown value raises in dev rather than silently
  falling back.
