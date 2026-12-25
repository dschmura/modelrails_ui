# Sensitive input

A field for a password, a token or an API key, with a button that shows what is in it.

## Installation

```bash
rails g modelrails_ui:add sensitive_input
```

Creates `app/components/ui/sensitive_input_component.rb` and its Stimulus controller, and
installs `button`, `input` and `label`.

## Usage

```erb
<%= ui :sensitive_input, name: "account[password]", label: "Password",
      autocomplete: "new-password" %>
```

`label:` is the noun for the value, such as "Password" or "API key".

## In a form field

`form_field` writes its own label, so hide this one. The input keeps its name.

```erb
<%= ui :form_field, label: "API key", hint: "From your provider's settings.", id: "service_api_key" do |f| %>
  <%= ui :sensitive_input, name: "service[api_key]", label: "API key", label_hidden: true, **f.input_attrs %>
<% end %>
```

## Showing the value

The button says what it will do: "Show API key", then "Hide API key". A person who
was typing goes on typing, with the cursor where it was. The field is masked again
when its form is sent, because a browser may keep what was in a text field and offer
it next time.

A script that calls `form.submit()` sends a shown field as it is, because that call
sends no `submit` event. Use `form.requestSubmit()`.

Without JavaScript there is no button, and the field works as a plain password field.

## The `autocomplete:` option

It is `"off"` unless you set it. Use `"current-password"` to sign in and
`"new-password"` to choose one, so a password manager can help.

## API

| Option | Type | Default | Description |
|--------|------|---------|-------------|
| `name` | String | required | The form field name. A blank one raises `ArgumentError` |
| `label` | String | required | The noun for the value. A blank one raises `ArgumentError` |
| `value` | String | `nil` | What the field holds. It is in the page's HTML for anyone who can open it, so leave it out unless the person may read the secret |
| `label_hidden` | Boolean | `false` | Names the input with `aria-label` instead of a visible label |
| `autocomplete` | String | `"off"` | See above |
| `id` | String | from `name` | The input's id |
| `**html_attrs` | Hash | — | Forwarded to the `<input>`, with `required:`, `invalid:`, `describedby:` and `class:` as in `input`. `type:` is ignored |

## On a page that refreshes itself

When Turbo refreshes the page with a morph, what the person typed stays, and so does
whether it is shown. A field nobody typed in follows the server. Once the form has
saved, the field follows the server too, unless the person typed while it was saving.

## Strings

| Key | Default |
|-----|---------|
| `modelrails_ui.sensitive_input.show` | `Show` |
| `modelrails_ui.sensitive_input.hide` | `Hide` |
| `modelrails_ui.sensitive_input.button_label` | `%{action} %{label}`, the button's spoken name |

## When to use

- The person types or pastes a secret and needs to check it: a new password, an API key.

## When not to use

- The value isn't secret — use `input`.
- The person only copies the value and may see it — use `copy`.
- It is a short code sent to a phone or an email address — use `input_otp`.

## Accessibility contract

- **Guarantees:** a real label or an `aria-label`; a button named by what it will do,
  which changes with the state, so it has no pressed state; the error state, the hint link and
  the 44px height of `input`; no spelling check and no automatic capitals, because
  some browsers send the text they check to a server.
- **You supply:** `label:` as a noun; an `id:` when two fields on a page have the same
  `name:`; and the right `autocomplete:` for a password.
