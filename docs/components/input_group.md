# Input group

One control with text, an icon or a button attached to its start or end. The
group draws one border and one focus outline around all of it.

## Installation

```bash
rails g modelrails_ui:add input_group
```

Creates `app/components/ui/input_group_component.rb`.

## Usage

```erb
<%= ui :form_field, label: "Price", id: "product_price", hint: "Before tax.",
      error: @product.errors[:price].first do |f| %>
  <%= ui :input_group do |g| %>
    <% g.with_leading { "$" } %>
    <% g.with_trailing { "USD" } %>
    <%= ui :number_input, name: "product[price]", value: @product.price_before_type_cast,
          **g.input_attrs(**f.input_attrs) %>
  <% end %>
<% end %>
```

`price_before_type_cast` keeps what the person typed after an error, even when it
isn't a number.

The block holds one control: `input`, `select`, `textarea` or `number_input`.

## Linking the text to the control

The "$" is part of what someone needs to know, and a screen reader does not read
text that only sits next to a control. `g.input_attrs` links it.

- In a `form_field`, spread `**g.input_attrs(**f.input_attrs)`. The control is
  described by the field's error, then its hint, then the group's text. An error
  on the field also turns the group red.
- On its own, pass the control's id:

  ```erb
  <%= ui :label, "Weight", for: "weight" %>
  <%= ui :input_group do |g| %>
    <% g.with_trailing { "kg" } %>
    <%= ui :number_input, name: "weight", **g.input_attrs(id: "weight") %>
  <% end %>
  ```

Fill both slots before you call `input_attrs`. A slot filled later would have no
link, so it raises `ArgumentError`.

## With a button

```erb
<%= ui :form_field, label: "Discount code", id: "order_code" do |f| %>
  <%= ui :input_group do |g| %>
    <% g.with_trailing do %>
      <%= ui :button, "Apply", variant: :text, tone: :primary %>
    <% end %>
    <%= ui :input, name: "order[code]", value: @order.code, **g.input_attrs(**f.input_attrs) %>
  <% end %>
<% end %>
```

A button has its own name, so it does not describe the control. When it has focus,
it shows its own outline.

A slot holds text or a button, not both. Text beside a button raises
`ArgumentError`, because its link to the control would be lost. Text inside the
button's own wrapper, such as a tooltip, is fine.

## With an icon

Hide a decorative icon with `aria-hidden="true"`; it is not linked to the control. If the icon carries meaning, give
it a name with `role="img"` and `aria-label`.

## Invalid and disabled

`invalid:` and `disabled:` on the group style it and reach the control through
`input_attrs`. The group also follows a control that is marked invalid by hand, or
that a disabled `fieldset` turns off. Disabled fades the border and the control; the
added text stays easy to read. A button in a slot stays on, so disable it yourself.

## API

| Option | Type | Default | Description |
|--------|------|---------|-------------|
| `invalid` | Boolean | `false` | Shows the error state |
| `disabled` | Boolean | `false` | Shows the disabled state |
| `**html_attrs` | Hash | — | Forwarded to the outer `<div>` |

| Slot | Holds |
|------|-------|
| `with_leading` | Text, an icon or a button before the control |
| `with_trailing` | Text, an icon or a button after the control |

| Method | Returns |
|--------|---------|
| `input_attrs(id:, **attrs)` | The attributes to spread into the control. Without an id it raises `ArgumentError`: pass `id:` here, or to the `form_field` |

## When to use

- The value has a fixed unit, currency or prefix: "$", "kg", "https://".
- One button acts on this field alone: apply a code, show a password.

## When not to use

- You want people to copy a value — use `copy`.
- You are building a search box — use `search_input`.
- The text is a sentence of help — use the `hint:` on `form_field`.
- You have several buttons and no field — use `button_group`.
- The person chooses the unit. Use a second field with its own label.

## Accessibility contract

- **Guarantees:** the group's text linked to the control by `aria-describedby` when
  you use `input_attrs`; one focus outline, on the group, drawn as an outline so it
  shows in forced colors; an error border that gets thicker, not only red; a
  disabled border in the system's gray in forced colors; a control at least 44px
  tall.
- **You supply:** a label for the control (`form_field` or `label`), the spread
  `**g.input_attrs(...)`, and a name for any icon-only button.
