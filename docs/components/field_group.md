# Field group

Even space between the fields, fieldsets and separators of a form.

## Installation

```bash
rails g modelrails_ui:add field_group
```

Creates `app/components/ui/field_group_component.rb`.

## Usage

```erb
<%= form_with model: @order, builder: UI::FormBuilder do |f| %>
  <%= ui :field_group do %>
    <%= f.text_field :name %>
    <%= f.email_field :email %>
    <%= ui :separator %>
    <%= ui :fieldset, legend: "Delivery address" do %>
      <%= ui :field_group do %>
        <%= f.text_field :street %>
        <%= f.text_field :city %>
      <% end %>
    <% end %>
    <%= f.submit "Place order" %>
  <% end %>
<% end %>
```

Everything directly inside is 24px apart. The group spaces only its direct
children, so give a fieldset its own `field_group`.

The form builder's checkbox puts its hint and error beside its row. The group
keeps those lines close to the checkbox.

## API

| Option | Type | Default | Description |
|--------|------|---------|-------------|
| `**html_attrs` | Hash | — | Forwarded to the `<div>` |

## When to use

- You are stacking two or more fields, in a form or inside a `fieldset`.

## When not to use

- The fields need a shared name — use `fieldset`, with a `field_group` inside it.
- The fields sit side by side. Use a grid.
- You want space between a label and its control — `form_field` does that.

## Accessibility contract

- **Guarantees:** a plain `<div>` with no role and no name, so it adds nothing for a
  screen reader to say. Reading order is the order you write.
- **You supply:** a `fieldset` when the grouping has a meaning people need to hear.
