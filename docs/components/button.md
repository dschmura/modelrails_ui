# Button

Clickable element with variant and size support. Renders as a `<button>` by default and can be switched to any HTML tag via the `href:` shorthand or `tag:` option. Reproduces the host app's `.btn-*` button system (`app/assets/tailwind/application.css` `@layer components`).

## Installation

```bash
rails g modelrails_ui:add button
```

Creates `app/components/ui/button_component.rb`.

## Usage

```erb
<%# Positional label — no block needed %>
<%= ui :button, "Save changes" %>

<%# Block — for icons or complex content %>
<%= ui :button do %>Save changes<% end %>
```

## Variants (variant × tone)

Two axes — `variant:` (shape) × `tone:` (signal). Only the AAA-proven cells ship, because
a new fill is an untested text-on-* pairing. Anything else raises `ArgumentError`:

- **In every environment:** `text` with a tone other than `primary` or `danger`, and the six
  names from before 0.28: `primary`, `secondary`, `danger`, `destructive`, `text_interactive`
  and `text_danger`. The message says what to write instead.
- **Outside production:** any other combination. In production it shows as `[:solid, :primary]`.

| Cell | Class | Reach for it when |
| --- | --- | --- |
| `variant: :solid, tone: :primary` (default) | `btn-primary` | the primary action |
| `variant: :solid, tone: :danger` | `btn-danger` | a destructive action |
| `variant: :outline, tone: :neutral` | `btn-secondary` | a secondary action |
| `variant: :text, tone: :primary` | `btn-touch-target btn-text btn-text-interactive` | a link-styled action |
| `variant: :text, tone: :danger` | `btn-touch-target btn-text btn-text-danger` | a link-styled destructive action |

```erb
<%= ui :button, "Save" %>
<%= ui :button, "Delete", variant: :solid, tone: :danger %>
<%= ui :button, "Cancel", variant: :outline, tone: :neutral %>
<%= ui :button, "Skip", variant: :text, tone: :primary %>
```

The proven cells:

```
[:solid,   :primary]  filled brand
[:solid,   :danger]   filled danger
[:outline, :neutral]  bordered neutral
[:text,    :primary]  text/link brand
[:text,    :danger]   text/link danger
```

## Sizes

| Size | Description |
| --- | --- |
| `default` | standard horizontal padding; the 44px min-height comes from the `.btn-*` class |
| `icon` | a 44×44 square (`px-0 min-w-[var(--form-input-height)]`) for icon-only buttons — give it an `aria-label` |

size: :default | :icon — :icon (A8) is a 44×44 square (WCAG 2.5.5): adds min-w
and drops horizontal padding (min-h is already carried by the .btn-* classes).

```erb
<%= ui :button, "Normal" %>
<%= ui :button, size: :icon, "aria-label": "Close" do %><!-- svg --><% end %>
```

## Links

Pass `href:` to render an `<a>` tag automatically:

```erb
<%= ui :button, "Go home",      href: root_path %>
<%= ui :button, "Edit profile", href: edit_profile_path, variant: :text, tone: :primary %>
<%= ui :button, "Delete",       href: item_path(@item), variant: :solid, tone: :danger,
                                 data: { turbo_method: :delete, turbo_confirm: "Are you sure?" } %>
```

To use a different element explicitly, use `tag:`:

```erb
<%= ui :button, tag: :a, href: root_path do %>Home<% end %>
```

## HTML attributes

Any extra keyword arguments are forwarded to the element:

```erb
<%= ui :button, "Submit", disabled: true %>
<%= ui :button, "Confirm", data: { turbo_confirm: "Are you sure?" } %>
<%= ui :button, "Submit", form: "my-form", type: "submit" %>
```

## API

| Option | Type | Default | Description |
| --- | --- | --- | --- |
| `label` | String | `nil` | Plain-text label — positional (`"text"`) or keyword (`label: "text"`), alternative to block |
| `variant` | Symbol | `:solid` | Shape axis — `:solid`, `:outline`, `:text` (see Variants) |
| `tone` | Symbol | `:primary` | Signal axis — `:primary`, `:neutral`, `:danger` (see Variants) |
| `size` | Symbol | `:default` | `:default` or `:icon` (see Sizes) |
| `href` | String | `nil` | Renders `<a>` with this href; sets `tag: :a` automatically |
| `tag` | Symbol | `:button` | Override HTML element |
| `type` | String | `"button"` | Set automatically for `<button>`; pass `type: "submit"` for form submit |
| `**html_attrs` | Hash | — | Forwarded to the element |

## When to use

- The user triggers an action: save, open, send, delete.
- A link should carry the weight of an action — pass `href:` and it renders an `<a>`.

## When not to use

- The element classifies or labels and does nothing when clicked — use `badge`.
- The control holds an on/off state — use `toggle`, or `switch` for a setting.
- You are submitting a form built with the form builder — `f.submit` carries the
  same `btn-*` styling.
