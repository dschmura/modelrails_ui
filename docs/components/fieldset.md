# Fieldset

A group of fields with a visible name, such as "Delivery address". It is a native
`<fieldset>` with a `<legend>`, so a screen reader says the name when someone
enters the group.

## Installation

```bash
rails g modelrails_ui:add fieldset
```

Creates `app/components/ui/fieldset_component.rb`.

## Usage

```erb
<%= ui :fieldset, legend: "Delivery address", hint: "Where we send the parcel." do %>
  <%= ui :field_group do %>
    <%= ui :form_field, label: "Street", id: "order_street" do |f| %>
      <%= ui :input, name: "order[street]", **f.input_attrs %>
    <% end %>
    <%= ui :form_field, label: "City", id: "order_city" do |f| %>
      <%= ui :input, name: "order[city]", **f.input_attrs %>
    <% end %>
  <% end %>
<% end %>
```

Put the fields in a `field_group`. The fieldset spaces its own legend, hint and
error. `field_group` spaces the fields.

## An error about the whole group

```erb
<%= ui :fieldset, legend: "Delivery address", id: "order_address",
      error: "We don't deliver to this address." do %>
  ...
<% end %>
```

Use `error:` for a problem with the group. A problem with one field belongs on
that field.

## Turning a group off

```erb
<%= ui :fieldset, legend: "Billing address", disabled: true do %>
  ...
<% end %>
```

The browser disables every native form control inside: inputs, selects, textareas
and buttons. Their values are not submitted. It does not reach a rich-text editor
or a link, so turn those off yourself.

## A small legend

`legend_size: :label` makes the legend look like a field's label. Use it when the
group reads as one more field, such as a set of radio buttons.

## API

| Option | Type | Default | Description |
|--------|------|---------|-------------|
| `legend` | String | required | The group's name. A blank one raises `ArgumentError` |
| `legend_size` | Symbol | `:default` | `:default`, or `:label` to match a field's label. Anything else raises `ArgumentError` |
| `hint` | String | `nil` | Help text under the legend |
| `error` | String | `nil` | Error text after the hint, before the fields |
| `disabled` | Boolean | `false` | Disables every native form control inside, but not rich-text editors or links |
| `**html_attrs` | Hash | — | Forwarded to the `<fieldset>` |

## Spacing

The gaps follow `form_field`. The first field starts 12px below the text above it,
as a control does below its label. Lines of text sit 4px apart.

## When to use

- Several fields answer one question together: an address, a date range, a card.
- A set of checkboxes or radio buttons needs a name, and you build it by hand.

## When not to use

- You only need space between fields — use `field_group`.
- The group is one field — use `form_field`.
- You are using `radio_group`, or the form builder's `collection_checkboxes` or
  `collection_radio_buttons`. They name their own group.
- You want a heading for a section of the page. Use a real heading.

## Accessibility contract

- **Guarantees:** a real `<fieldset>` whose first child is its `<legend>`; the hint
  and error linked by `aria-describedby`, error first; native `disabled`, which
  reaches every native form control inside.
- **No live region:** the error is plain text, as in `form_field`. `error_summary`
  is what announces a failed submit.
- **You supply:** a short legend, because some screen readers repeat it with every
  field; an `id:` when two fieldsets on a page have the same legend, because the
  hint and error ids otherwise come from the legend; and, in a disabled fieldset,
  your own way to turn off rich-text editors and links.
