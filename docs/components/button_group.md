# Button Group

Wraps multiple buttons into a visually joined row — shared border, collapsed inner radii. Purely visual — it owns no state, JS, or keyboard behaviour; the children (`UI::Button` et al.) carry their own a11y contract. `aria_label:` is optional: a group benefits from an accessible name, but a button group is often already labelled by surrounding context, so it is left to the caller rather than required.

## Installation

```bash
rails g modelrails_ui:add button_group
```

Creates `app/components/ui/button_group_component.rb`.

## Usage

```erb
<%= ui :button_group do %>
  <%= ui :button, "Previous", variant: :outline, tone: :neutral %>
  <%= ui :button, "Current",  variant: :outline, tone: :neutral %>
  <%= ui :button, "Next",     variant: :outline, tone: :neutral %>
<% end %>
```

## Mixed variants

Each child button can use a different variant:

```erb
<%= ui :button_group do %>
  <%= ui :button, "Copy",   variant: :outline, tone: :neutral %>
  <%= ui :button, "Paste",  variant: :outline, tone: :neutral %>
  <%= ui :button, "Delete", variant: :solid, tone: :danger %>
<% end %>
```

## Notes

`ButtonGroupComponent` uses Tailwind child-selector utilities to:

- Remove border radius from all inner children (`[&>*]:rounded-none`)
- Re-apply left radius to the first child (`[&>*:first-child]:rounded-l-md`)
- Re-apply right radius to the last child (`[&>*:last-child]:rounded-r-md`)
- Collapse adjacent borders (`[&>*:not(:first-child)]:-ml-px`)

The individual `ButtonComponent` variants are preserved — only the shape is affected.

## API

| Option | Type | Default | Description |
|--------|------|---------|-------------|
| `**html_attrs` | Hash | — | Forwarded to the wrapper `<div role="group">` |

## When to use

- Several buttons act on the same thing and read better as one joined control:
  previous and next, a primary action beside its alternatives.

## When not to use

- The group holds a selection — this component owns no state. Use `toggle_group`
  when the selection changes the view, and `chip_group` or `radio_group` when it
  posts with a form.
