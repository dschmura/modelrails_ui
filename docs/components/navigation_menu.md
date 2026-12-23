# NavigationMenu

A horizontal bar of site links, where some entries open a flyout panel with more links.
It is a `<nav>` that follows the WAI-ARIA APG
[disclosure navigation](https://www.w3.org/WAI/ARIA/apg/patterns/disclosure/examples/disclosure-navigation/)
pattern, not a `role="menu"` widget.

Requires `navigation_menu_controller.js` (copied automatically by the generator).

## Installation

```bash
rails g modelrails_ui:add navigation_menu
```

Creates `app/components/ui/navigation_menu_component.rb`.

## Usage

### Plain links

```erb
<%= ui :navigation_menu do |nav| %>
  <% nav.with_item(label: "Home",     href: root_path, active: true) %>
  <% nav.with_item(label: "Products", href: products_path) %>
  <% nav.with_item(label: "Pricing",  href: pricing_path) %>
<% end %>
```

### Item with flyout panel

Omit `href:` to render a trigger button. Add any HTML content to the block — it becomes the flyout.

```erb
<%= ui :navigation_menu do |nav| %>
  <% nav.with_item(label: "Home", href: root_path) %>
  <% nav.with_item(label: "Products") do %>
    <ul class="space-y-1 p-2">
      <li><%= link_to "Widget Pro", widget_pro_path %></li>
      <li><%= link_to "Widget Lite", widget_lite_path %></li>
    </ul>
  <% end %>
<% end %>
```

## Opening and closing a flyout

| Input | What it does |
|---|---|
| Enter or Space on the button | Opens the flyout, or closes it. Focus stays on the button |
| Tab, with the flyout open | Goes into its links |
| Escape | Closes it. Focus goes back to the button if it was in the panel. A dialog or `dropdown_menu` open on top closes first |
| Focus moving out of the entry | Closes it |
| Mouse over the entry | Opens it. It closes shortly after the mouse leaves, unless the keyboard opened it, the keyboard is in the panel or a text field there has focus |
| Mouse click on the button | Opens or closes it. The first click after a hover leaves it open |
| Tap on the button | Opens or closes it |
| Click or tap outside | Closes it |
| Opening a dialog from the panel | Leaves it open behind the dialog, so focus can come back to it |

Opening one flyout closes any other, except one behind an open dialog.

## API

### NavigationMenuComponent

| Option | Type | Default | Description |
|--------|------|---------|-------------|
| `**html_attrs` | Hash | — | Forwarded to the `<nav>` element |

### ItemComponent (via `with_item`)

| Option | Type | Default | Description |
|--------|------|---------|-------------|
| `label` | String | required | Link or trigger text |
| `href` | String | `nil` | Present → plain link; absent → trigger with flyout |
| `active` | Boolean | `false` | Applies `aria-current="page"` styling |
| `**html_attrs` | Hash | — | Forwarded to the `<a>` or `<button>` element. On a `<button>`, a `data:` adds to the wiring that opens the flyout and can't replace it |

## When to use

- Top-level site navigation where some sections reveal a small set of links.

## When not to use

- You need a *command/action menu* (Edit, Delete…) — use `dropdown_menu`.
- You need an application rail with grouped sections — use `sidebar`.

## Accessibility contract

- **Guarantees:** a **named** `<nav>` landmark (i18n default, override via `label:`);
  flyout triggers are real `<button>`s carrying `aria-expanded` (synced) +
  `aria-controls` → their `id`'d panel, and no `aria-haspopup`, which would announce a
  menu; every flyout opens and closes [without a mouse](#opening-and-closing-a-flyout);
  the AAA offset
  `focus-ring` on every trigger, link and panel link; `aria-current="page"` on the
  active link; the chevron is decorative (`aria-hidden`).
  The `<ul>` carries an explicit `role="list"`: Tailwind's preflight sets
  `list-style: none`, and Safari/VoiceOver drop the implicit list role once the
  marker is gone — taking the item count and per-item set position with it. No
  axe rule covers this.
- **You supply:** items (label, optional href, optional active) and — for flyout
  items — the panel links via the slot block.
