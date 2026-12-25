# Context menu

A menu of actions opened by right-clicking (or Shift+F10 / the ContextMenu key on the
keyboard) a host region, implementing the WAI-ARIA APG menu pattern. Behavior is the
shared `menu` Stimulus controller (the same one `dropdown_menu` uses); positioning is JS
(the panel is `fixed`, placed at the pointer or near the host). Positioning is JS: the
panel is `fixed` and the controller's `openAt` sets `top`/`left` from the pointer (or the
host's rect for the keyboard path).

Requires `menu_controller.js` (copied automatically by the generator).

## Installation

```bash
rails g modelrails_ui:add context_menu
```

Creates `app/components/ui/context_menu_component.rb` and
`app/javascript/controllers/menu_controller.js`.

## Usage

```erb
<%= render(UI::ContextMenuComponent.new) do |c| %>
  <% c.with_trigger do %>
    <div class="rounded border border-border p-6">Right-click this card</div>
  <% end %>
  <% c.with_item { "Edit" } %>
  <% c.with_item(disabled: true) { "Archive" } %>
  <% c.with_item(separator: true) %>
  <% c.with_item(href: "/reports/new") { "New report" } %>
<% end %>
```

`with_trigger` (the right-clickable host) is required. The host region is made
focusable (`tabindex="0"`) so keyboard users can open the menu with Shift+F10 —
**avoid placing focusable elements (links, buttons, inputs) inside the trigger slot**,
since the host div is itself the focusable unit and nested focusables create redundant
tab stops. Each `with_item` becomes a `role="menuitem"`:

| Option | Effect |
|--------|--------|
| `disabled: true` | `aria-disabled` — skipped by keyboard nav, activation rejected |
| `separator: true` | renders a divider (no content) in source order |
| `href: "/path"` | renders an `<a role="menuitem">` instead of a `<button>` |

A `data:` on an item adds to the menu's own wiring and can't replace it. An action of
yours runs after the menu's own:

```erb
<% c.with_item(data: { action: "click->report#print" }) { "Print" } %>
```

A `data:` on the menu itself works the same way, for a `controller` as well as an `action`.

Pass `label:` to name the menu explicitly (`aria-label`); omit it to name the menu by
the host region (`aria-labelledby`) — prefer `label:` when the host is large.

## Keyboard

The keyboard model (roving tabindex, type-ahead, Escape/Tab/outside-click dismissal with
focus restore) is identical to `dropdown_menu`.

| Key | Action |
|-----|--------|
| right-click on host | Open at the pointer |
| `Shift+F10` / ContextMenu key (host focused) | Open at the host, focus first item |
| `Enter` / `Space` / `↓` (host focused) | Open at the host, focus first item |
| `↑` (host focused) | Open at the host, focus last item |
| `↓` / `↑` | Move (wraps, skips disabled) |
| `Home` / `End` | First / last item |
| type a letter | Jump to the next item starting with it (1s buffer) |
| `Enter` / `Space` / click | Activate item, close |
| `Escape` | Close, return focus to the host |
| `Tab` / outside-click | Close (focus is not returned to the host) |

A right-click opens the menu at the pointer, and a key opens it at the host's bottom left
corner. If it would not fit there, it moves to stay inside the window. A menu with more items
than fit scrolls, and the keys bring the item into view.

## Accessibility

WCAG 2.2 AAA. Proven by `spec/system/ui/context_menu_component_spec.rb` in the host app.

Items are at least 44px high. A long label wraps and makes its item taller.

## When to use

- A region (a row, a card, a canvas, a file tile) exposes contextual actions on right-click.

## When not to use

- A visible trigger button should open the menu — use `dropdown_menu`.

## Accessibility contract

- **Guarantees:** the host is focusable (`tabindex="0"`) with `aria-haspopup="menu"`,
  `aria-expanded` (kept in sync) and `aria-controls`; opens on `contextmenu` AND
  Shift+F10 / the ContextMenu key (WCAG 2.1.1 keyboard parity); a `role="menu"` panel
  named by the host (or `label:`); `role="menuitem"` items with roving tabindex;
  Escape/Tab/outside-click close with focus restored to the host.
- **You supply:** a `with_trigger` slot (the right-clickable region) and one or more
  `with_item` slots.
