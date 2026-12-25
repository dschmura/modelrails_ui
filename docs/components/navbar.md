# Navbar

A responsive top navigation bar (a `<nav>` landmark) — a brand, inline desktop links, an
optional right-aligned action area, and a mobile disclosure (a hamburger toggles a stacked
menu). The disclosure follows the WAI-ARIA APG disclosure pattern. The disclosure follows the WAI-ARIA APG disclosure pattern (aria-expanded/controls + Escape + outside-click), driven by the `navbar` Stimulus controller.

Requires `navbar_controller.js` (copied by the generator).

## Installation

```bash
rails g modelrails_ui:add navbar
```

## Usage

```erb
<%= render(UI::NavbarComponent.new(
  brand: "Acme",
  brand_href: root_path,
  label: "Main",
  items: [
    { label: "Dashboard", href: "/dashboard", active: true },
    { label: "Pricing", href: "/pricing" }
  ]
)) do %>
  <%= link_to "Sign in", "/login", class: "btn-primary" %>
<% end %>
```

`label:` is the `<nav>` accessible name (i18n; defaults to `t("ui.navbar.label", default: "Main")`).
`items:` are the links (`active: true` → `aria-current="page"`). Block content goes in the
right-aligned action area (desktop). On narrow screens the inline links collapse behind a
hamburger that discloses a stacked menu.

## Keyboard

| Key | Action |
|-----|--------|
| `Enter` / `Space` on the hamburger | Toggle the mobile menu (syncs `aria-expanded`) |
| `Escape` | Close the mobile menu, return focus to the hamburger. A tooltip under the mouse, or a dialog on top, goes first |
| `Tab` out of the navbar | Close the mobile menu |
| click outside | Close the mobile menu |

## When to use

- The site has a brand and a few top-level destinations that fit across the top
  of the page.

## When not to use

- The destinations are many, or grouped — use `sidebar`.
- Entries open flyout panels — use `navigation_menu`, or `mega_menu` for one
  large panel.
- A mobile layout wants its destinations along the bottom — use `bottom_nav`.

## Accessibility

WCAG 2.2 AAA. Proven by `spec/system/ui/navbar_component_spec.rb` in the host app (at a
mobile viewport).

## Accessibility contract

- **Guarantees:** `<nav>` named by `label:` (i18n default "Main"); the hamburger is a
  `<button>` with synced `aria-expanded` + `aria-controls`; the mobile panel toggles
  `hidden`; Escape closes it (focus returns to the toggle); an outside click closes it; the
  active link carries `aria-current="page"`.
- **You supply:** `items:` (`[{ label:, href:, active: }]`); optional `brand:`/`brand_href:`;
  optional block content for the right action area.
- **Scope:** the action-area block is desktop-only; the mobile menu shows `items:` only.
