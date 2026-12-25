# Autocomplete

A text field that suggests answers while the person types. Any text can be sent, whether
it is a suggestion or not.

**If the person must pick from the list, use [`combobox`](combobox.md).** It keeps a
hidden value for the choice and drops text that isn't one.

## Installation

```bash
rails g modelrails_ui:add autocomplete
```

Creates `app/components/ui/autocomplete_component.rb`, its Stimulus controller and the two
modules it imports, and installs `input` and `label`.

## Usage

```erb
<%= ui :autocomplete, name: "trip[city]", label: "City",
      options: ["Amsterdam", "Lisbon", "Oslo"], value: @trip.city %>
```

`options:` are the suggestions, as plain text. Picking one puts that text in the field, and
the form sends the field as it sends any text field. There is no second value, so a
suggestion with a `value` and a `label` raises `ArgumentError`. That is a `combobox`.

The server gets whatever was typed, so check it there as you would any text.

Every suggestion is in the page's HTML. Without JavaScript none of them show, and the field
works as a plain text field.

## In a form field

`form_field` writes its own label, so hide this one. The field keeps its name.

```erb
<%= ui :form_field, label: "City", hint: "Where the trip starts.", id: "trip_city" do |f| %>
  <%= ui :autocomplete, name: "trip[city]", label: "City", label_hidden: true,
        options: @cities, **f.input_attrs %>
<% end %>
```

## How suggestions are picked

A suggestion shows when it contains what was typed, in any case. The list opens when the
person types or presses an arrow key, not when the field gets focus. Nothing is highlighted
until they press an arrow key, so Enter sends the form with their own text.

| Key | What it does |
|-----|--------------|
| Down, Up | Opens the list. In an open list, moves to the next or the previous suggestion |
| Enter | Picks the highlighted suggestion. With none highlighted, sends the form |
| Escape | Closes the list and keeps the text. With the list closed, it is left to the dialog around the field |
| Tab | Closes the list, keeps the text and moves on |
| Left, Right, Home, End | Move the cursor in the text |

## Hearing about a change

Picking a suggestion sends `input` and `change` from the field, as typing does. Picking the
text that is already there sends neither. Listen for `change` on the field or on the form.

## On a page that refreshes itself

Text that isn't saved yet stays when Turbo refreshes the page with a morph, also what was
typed while the form was saving. So do an open
list and the highlighted suggestion, while the server still offers it. New suggestions
show at once.

## API

| Option | Type | Default | Description |
|--------|------|---------|-------------|
| `name` | String | required | The form field name. A blank one raises `ArgumentError` |
| `label` | String | required | Names the field and its list. A blank one raises `ArgumentError` |
| `options` | Array of text | required | The suggestions. Blank and repeated ones are left out |
| `value` | String | `nil` | The text in the field. It doesn't have to be a suggestion |
| `label_hidden` | Boolean | `false` | Names the field with `aria-label` instead of a visible label |
| `id` | String | from `name` | The field's id |
| `**html_attrs` | Hash | — | Forwarded to the `<input>`, with `required:`, `invalid:`, `describedby:` and `class:` as in `input`. `type:` is ignored |

## Strings

| Key | Default |
|-----|---------|
| `modelrails_ui.autocomplete.results_one` | `1 suggestion available.` |
| `modelrails_ui.autocomplete.results_other` | `%{count} suggestions available.` |
| `modelrails_ui.autocomplete.empty` | `No suggestions.` |

## When to use

- Any answer is fine and suggestions save typing: a city, a job title, a tag name.

## When not to use

- The answer must come from the list — use `combobox`.
- The list is short — use `select` or `radio_group`.
- The person is looking for a page or a record — use `search_input`.

## Accessibility contract (WAI-ARIA APG editable combobox with list autocomplete)

- **Guarantees:** a real label or an `aria-label`; `role="combobox"` with `aria-expanded`,
  `aria-controls` and `aria-autocomplete="list"`; focus stays in the field, and
  `aria-activedescendant` names the highlighted suggestion; the highlight is an outline as
  well as a color, so it shows in forced colors; 44px suggestions; a status region says how
  many suggestions there are.
- **You supply:** `label:`; an `id:` when two fields on a page have the same `name:`; and a
  hint, if it isn't clear that any answer is fine.
