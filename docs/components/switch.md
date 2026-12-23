# Switch

Toggle switch built from a styled checkbox. Thumb slides on check; no JavaScript required. The checkbox paints nothing itself, fills the 44px target and is the `peer`; the track and an `aria-hidden` thumb draw the switch and react via `peer-checked:` / `peer-focus-visible:` / `peer-disabled:`. With `label:`, one `<label>` wraps the checkbox, the track and the text.

## Installation

```bash
rails g modelrails_ui:add switch
```

Creates `app/components/ui/switch_component.rb`.

## Usage

```erb
<%# Standalone %>
<%= ui :switch, name: "notifications", id: "notifications" %>

<%# With label %>
<%= ui :switch, name: "dark_mode", id: "dark_mode", label: "Dark mode" %>

<%# No visible text: name it with aria-label %>
<%= ui :switch, name: "compact", "aria-label": "Compact view" %>
```

## Checked by default

```erb
<%= ui :switch, name: "emails", id: "emails", label: "Email notifications", checked: true %>
```

## In a form

```erb
<%= form_with model: @settings do |f| %>
  <%= ui :switch, name: "settings[dark_mode]", id: "settings_dark_mode",
                  label: "Dark mode", checked: @settings.dark_mode %>
<% end %>
```

Inside a `form_field`, the field's label names the switch, so leave `label:` off:

```erb
<%= ui :form_field, label: "Weekly digest", hint: "Sent on Mondays", id: "digest" do |f| %>
  <%= ui :switch, name: "digest", **f.input_attrs %>
<% end %>
```

## API

| Option | Type | Default | Description |
|--------|------|---------|-------------|
| `label` | String | `nil` | Visible text beside the switch. Without it the switch renders no `<label>` |
| `checked` | Boolean | `false` | Initial on/off state |
| `**html_attrs` | Hash | — | Forwarded to the `<input type="checkbox">` |

## When to use

- You need an immediate on/off setting (notifications on, dark mode on) that takes
  effect on toggle — not a value collected for later form submission.

## When not to use

- The choice is part of a form the user submits, or it isn't strictly binary —
  use a checkbox or radio group instead.

## Accessibility contract

- **Guarantees:** a real `role="switch"` checkbox whose **native `checked` state**
  conveys on/off to assistive tech (no JS, no stale ARIA), and a >=44px clickable
  target (AAA 2.5.5) even though the visual track is smaller. In forced colors, the
  thumb's position and the track's fill still tell on from off, disabled included.
- **You supply:** one accessible name: `label:`, an `aria-label:`, or the label of a
  `form_field` around it. You also supply the initial `checked:` state, and a `name:` so the value posts.

## State

`checked:` (default `false`) sets the initial on/off; the native checkbox tracks
the rest. No variant axis, so no fail-loud guard is needed.
