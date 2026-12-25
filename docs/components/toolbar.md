# Toolbar

A named row or column of buttons, toggles and inputs that act on the same thing,
such as the formatting controls above an editor.

## Installation

```bash
bin/rails g modelrails_ui:add toolbar
```

Creates `app/components/ui/toolbar_component.rb`.

## Usage

Put your own controls in the block:

```erb
<%= ui :toolbar, label: "Formatting" do %>
  <%= ui :toggle, "Bold" %>
  <%= ui :toggle, "Italic" %>
  <%= ui :separator, orientation: :vertical, class: "h-6" %>
  <%= ui :button, "Clear", variant: :outline, tone: :neutral %>
<% end %>
```

The controls wrap onto a new line when there is no room. Pass
`orientation: :vertical` to stack them.

## API

| Option | Type | Default | Description |
|---|---|---|---|
| `label` | String | required | What the controls are for. Screen readers say it; it isn't shown |
| `orientation` | Symbol | `:horizontal` | `:horizontal` or `:vertical` |
| `**html_attrs` | Hash | — | Forwarded to the `<div>` |

A blank `label:` or an unknown `orientation:` raises `ArgumentError`.

## When to use

- Three or more controls act on the same thing: an editor, a list, a picture.

## When not to use

- There are only one or two controls. Put them on the page as they are.
- The items are links to other pages. Use `navbar` or `sidebar`.
- The buttons only need to look joined. Use `button_group`.
- The commands belong in menus, such as File and Edit. Use `menubar`.

## Accessibility contract

- **Guarantees:** `role="toolbar"` with your label as its name, and its
  orientation.
- **You supply:** a label, and a name for each control. An icon button needs an
  `aria-label`.
