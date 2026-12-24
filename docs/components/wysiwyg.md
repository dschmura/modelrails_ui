# WYSIWYG

Rich-text editor wrapper. Defaults to **Trix** (bundled with Rails via ActionText). Switch to **Quill** by passing `adapter: :quill`.

Superseded in the reference app (modelrails_base) by Lexxy (Lexical-based rich text) — this app composes Lexxy directly and does not adopt this gem component; see COMPONENT_STATUS.md.

This app composes Lexxy directly, so it does NOT adopt this component — much like
pagination defers to Pagy and toasts to `shared/_toasts`. The gem template is kept
correct + button-tier accessible for OTHER consumers that still use Trix/Quill; it
is hardened gem-side only (no app adoption / no app 0b).

## Setup

### Trix (default)

```bash
bundle add actiontext
rails action_text:install
```

### Quill

```ruby
# config/importmap.rb
pin "quill", to: "https://cdn.jsdelivr.net/npm/quill@2/+esm"
```

```css
/* your CSS entry point */
@import url("https://cdn.jsdelivr.net/npm/quill@2/dist/quill.snow.css");
```

## Usage

```erb
<%# Trix — default, no extra setup beyond ActionText %>
<%= ui :wysiwyg, name: "body" %>

<%# Trix with initial value %>
<%= ui :wysiwyg, name: "body", value: @post.body %>

<%# Quill with placeholder and custom height %>
<%= ui :wysiwyg, name: "body", adapter: :quill,
      placeholder: "Write something...",
      height: 400 %>

<%# Quill without toolbar %>
<%= ui :wysiwyg, name: "notes", adapter: :quill, toolbar: false %>
```

The original header's usage examples, verbatim:

```
Usage:
  ui :wysiwyg, name: "body"                            # Trix (default)
  ui :wysiwyg, name: "body", adapter: :quill
  ui :wysiwyg, name: "body", adapter: :quill,
    placeholder: "Write something...", height: 400
```

## Parameters

| Parameter     | Type    | Default  | Description                                              |
|---------------|---------|----------|----------------------------------------------------------|
| `name`        | String  | required | Form field name for the hidden input                     |
| `adapter`     | Symbol  | `:trix`  | Editor to use — `:trix` or `:quill`                      |
| `value`       | String  | `nil`    | Initial HTML content                                     |
| `placeholder` | String  | `nil`    | Placeholder text shown in the empty editor               |
| `toolbar`     | Boolean | `true`   | Show the editor toolbar (Quill only)                     |
| `height`      | Integer | `200`    | Editor content area height in px (Quill only)            |
| `label`       | String  | `nil`    | Accessible name for the editor region (default: i18n "Rich text editor") |
| `class`       | String  | `nil`    | Extra classes on the wrapper `<div>`                     |

The original header's option list, verbatim:

- `name:`        form field name (required)
- `adapter:`     :trix (default) | :quill
- `value:`       initial HTML content
- `placeholder:` placeholder text
- `toolbar:`     show editor toolbar (default: true)
- `height:`      editor content area height in px (default: 200; Quill only)
- `label:`       accessible name for the editor region (default: i18n "Rich text editor")

## How it works

**Trix** renders `<input type="hidden">` + `<trix-editor input="…">`. The custom element is self-initializing — no Stimulus controller needed.

**Quill** renders a `<div data-controller="wysiwyg">` with an editor target and a hidden input. `wysiwyg_controller.js` dynamically imports Quill and syncs the editor HTML back to the hidden input on every change, so the value is submitted with the form normally.

A saved `value:` is converted to Quill's own markup as it loads, so a plain `<ul>` list from another editor works. Once someone types, the field holds Quill's markup, where every list is an `<ol>` and each item says its kind in `data-list`.

Tab and Shift+Tab leave the Quill editor. They don't type a tab, indent a list or code, or move between table cells. The toolbar has buttons to indent and outdent a list; with `toolbar: false` there is no way to do it.

## Styling Trix

Override toolbar and content styles in your own CSS:

```css
trix-toolbar { /* toolbar customisation */ }
.trix-content { /* editor content area */ }
```

## Form integration

Both adapters submit a plain HTML string via the hidden input. For ActionText's `rich_text_area`, use Rails' own helper instead — this component is for cases where you need a standalone `name:`-based field without the ActionText storage layer.

## When to use

- The user writes formatted text, and your app uses Trix or Quill.

## When not to use

- Plain text is enough — use `textarea`.
- Your app already composes another editor. The reference app uses Lexxy and
  does not adopt this component.
