# Toolbar

A named row or column of buttons, toggles and inputs that act on the same thing,
such as the formatting controls above an editor.

## Installation

```bash
bin/rails g modelrails_ui:add toolbar
```

Creates `app/components/ui/toolbar_component.rb` and
`app/javascript/controllers/toolbar_controller.js`.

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

## Keyboard

Its buttons, links and fields share one Tab stop. Tab goes to the control you used last,
or to the first one.

| Key | Moves to |
|---|---|
| Right / Left | The next or previous control, in a horizontal toolbar |
| Down / Up | The next or previous control, in a vertical toolbar |
| Home / End | The first or last control |

Right and Left swap over in a right-to-left page. After the last control comes the
first again.

In a vertical toolbar, Down and Up go past a menu button instead of opening its menu.
Enter and Space still open it.

In a text box, Right and Left move the cursor first. They leave the box once the
cursor is at its end or start. Home and End stay in the box.

A number, date, email or read-only box doesn't tell us where its cursor is, so Right and
Left leave it at once. Up and Down still change a number in a horizontal toolbar. In a
vertical one they leave it.

A disabled or hidden control is passed over. If the control that held the Tab stop
goes away, the first usable one takes it. A menu or panel inside the toolbar keeps its
own keys.

The Tab stop stays where it was when the page refreshes itself, and when someone comes
back with the Back button.

Without JavaScript, every control is its own Tab stop.

### An icon button with a tooltip

`tooltip` makes a Tab stop of its own, so don't wrap a button in it. Put its bubble beside
the button instead, as the `tooltip` page shows:

```erb
<span class="group/tooltip relative inline-flex">
  <%= ui :button, "B", "aria-label": "Bold", "aria-describedby": "bold-tip" %>
  <span id="bold-tip" role="tooltip" class="<%= UI::TooltipComponent.bubble_classes(side: :bottom) %>">
    Makes the text bold
  </span>
</span>
```

Anything else you make focusable yourself, such as a `contenteditable` box or a `<div>`
with a `tabindex`, is a Tab stop of its own too.

## API

| Option | Type | Default | Description |
|---|---|---|---|
| `label` | String | required | What the controls are for. Screen readers say it; it isn't shown |
| `orientation` | Symbol | `:horizontal` | `:horizontal` or `:vertical` |
| `**html_attrs` | Hash | — | Forwarded to the `<div>`. Your own `data-controller` and `data-action` run beside the toolbar's |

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
  orientation. One Tab stop, and arrow keys between the controls.
- **You supply:** a label, and a name for each control. An icon button needs an
  `aria-label`.
