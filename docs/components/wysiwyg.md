# WYSIWYG

Rich-text editor wrapper. It uses **Trix**, which comes with Rails' Action Text.

Superseded in the reference app (modelrails_base) by Lexxy (Lexical-based rich text) — this app composes Lexxy directly and does not adopt this gem component; see COMPONENT_STATUS.md.

This app composes Lexxy directly, so it does NOT adopt this component — much like
pagination defers to Pagy and toasts to `shared/_toasts`. The gem template is kept
correct + button-tier accessible for OTHER consumers that still use Trix/Quill; it
is hardened gem-side only (no app adoption / no app 0b).

## Setup

```bash
bundle add actiontext
rails action_text:install
```

## Usage

```erb
<%# Trix — default, no extra setup beyond ActionText %>
<%= ui :wysiwyg, name: "body" %>

<%# Trix with initial value %>
<%= ui :wysiwyg, name: "body", value: @post.body %>
```

## Parameters

| Parameter     | Type    | Default  | Description                                              |
|---------------|---------|----------|----------------------------------------------------------|
| `name`        | String  | required | Form field name for the hidden input                     |
| `adapter`     | Symbol  | `:trix`  | Editor to use                                            |
| `value`       | String  | `nil`    | Initial HTML content                                     |
| `placeholder` | String  | `nil`    | Placeholder text shown in the empty editor               |
| `toolbar`     | Boolean | `true`   | Show the formatting toolbar                              |
| `label`       | String  | `nil`    | Accessible name for the editor region (default: i18n "Rich text editor") |
| `class`       | String  | `nil`    | Extra classes on the wrapper `<div>`                     |

## How it works

**Trix** renders `<input type="hidden">` + `<trix-editor input="…">`. The custom element is self-initializing — no Stimulus controller needed.

## Styling Trix

Override toolbar and content styles in your own CSS:

```css
trix-toolbar { /* toolbar customisation */ }
.trix-content { /* editor content area */ }
```

## Form integration

The field submits a plain HTML string via the hidden input. For ActionText's `rich_text_area`, use Rails' own helper instead — this component is for cases where you need a standalone `name:`-based field without the ActionText storage layer.

## When to use

- The user writes formatted text, and your app uses Trix.

## When not to use

- Plain text is enough — use `textarea`.
- Your app already composes another editor. The reference app uses Lexxy and
  does not adopt this component.

## Old options

Quill support was removed in 0.30, and `height:` with it, because only Quill used it.
`adapter: :quill` and `height:` raise `ArgumentError`. Text that Quill saved is HTML, so
it still loads. Quill writes every list as an `<ol>`, with the kind in `data-list`, so
check saved bullet lists before you switch.
