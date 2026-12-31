# FileInput

Styled `<input type="file">` with support for MIME-type filtering and multiple file selection. It also accepts `invalid:`/`describedby:` a11y params so the form builder can wire `aria-invalid`/`aria-describedby` — closing the gap where the app's plain `file_field` skipped ARIA.

## Installation

```bash
rails g modelrails_ui:add file_input
```

Creates `app/components/ui/file_input_component.rb`.

## Usage

```erb
<%= ui :file_input, name: "avatar" %>
```

## Accept filter

```erb
<%# Images only %>
<%= ui :file_input, name: "photo", accept: "image/*" %>

<%# Specific extensions %>
<%= ui :file_input, name: "document", accept: ".pdf,.docx" %>
```

## Multiple files

```erb
<%= ui :file_input, name: "attachments[]", multiple: true %>
```

## Showing which files are selected

A native `<input type="file" multiple>` only shows a count — "3 files" — never
which files. `show_selection: true` fixes that dead end: the input is wrapped with
a pill list (one badge-style chip per file name) and an sr-only live region, kept
in sync by the vendored `file-input` Stimulus controller. Re-selecting replaces
the pills; clearing the selection hides the list and announces the `none` string.

The names stay when Turbo refreshes the page. Give the input the same `id:` on every
render: with a new one, the browser drops the chosen files, and the names go too.

```erb
<%= ui :file_input, name: "attachments[]", multiple: true, show_selection: true %>
```

The default mode (no `show_selection:`) still renders the bare `<input>`,
unchanged.

### Selection strings (`selection_labels:`)

The announcement/label strings are host-supplied (i18n lives in your app; the
defaults are English). Pass any subset — it merges over the defaults:

```erb
<%= ui :file_input, name: "attachments[]", multiple: true, show_selection: true,
      selection_labels: {
        one:  t("uploads.one_selected"),   # e.g. "1 file selected: %{names}"
        many: t("uploads.many_selected"),  # e.g. "%{count} files selected: %{names}"
        none: t("uploads.none_selected")   # e.g. "No files selected"
      } %>
```

`%{count}` and `%{names}` are substituted client-side (names joined with `", "`),
so keep the placeholders literal in your locale files.

### Design note: why the live region is separate from the list

The sr-only status `<span aria-live="polite">` is always present in the DOM, even
while empty. A live region that exists from page load announces reliably;
un-hiding an already-populated live region often does not. The visible pill list
is therefore a separate element that starts `hidden` and carries no live-region
semantics.

## Showing the chosen images

`preview: true` shows a small picture of each chosen image, with its name and a button to
remove it. A file that isn't an image, or that the browser can't read, shows its name alone.

```erb
<%= ui :file_input, name: "photos[]", id: "photos", accept: "image/*", multiple: true, preview: true %>
```

It does what `show_selection:` does too, so you don't need both. Removing a file sends the
field's `input` and `change` events, as choosing one does. Focus goes to the next remove
button, or to the field after the last one.

Two more `selection_labels:` go with it: `remove:` (`"Remove %{name}"`), the spoken name of
each button, and `removed:` (`"Removed %{name}."`), read out before what is left.

The pictures use `blob:` addresses. If your app has a content security policy, allow them:

```ruby
policy.img_src :self, :blob
```

## Pasting a file

`paste: true` lets people paste a file, such as a screenshot, instead of choosing one.

```erb
<%= ui :file_input, name: "ticket[screenshot]", accept: "image/*", paste: true, preview: true %>
```

- A paste anywhere in the field's own form counts. With nothing focused, it counts if this is
  the only such field a person can use on the page. With more than one in a form, the first
  takes it, unless another has focus.
- In a text field, a picture that comes with text is left alone. Copied spreadsheet cells do
  that, and the person wants the text.
- With `multiple:`, the file is added to those already chosen. Without, it takes their place.
- A screenshot has no name of its own, so it gets one with the date and time.
- `accept:` is checked. A file it leaves out is refused with a message.

It does what `show_selection:` does too, and needs an `id:` or a `name:`. Its texts are two
more `selection_labels:`. `paste_hint:` (`"You can also paste a file here."`) shows under the
field, and `refused:` is `"That kind of file can't be added here."`.

Check the file on the server as you would any other. `accept:` only helps people choose.

## With FormField

```erb
<%= ui :form_field, label: "Profile picture" do %>
  <%= ui :file_input, name: "user[avatar]", accept: "image/*" %>
<% end %>
```

## API

| Option | Type | Default | Description |
|--------|------|---------|-------------|
| `accept` | String | `nil` | MIME types or file extensions, e.g. `"image/*"` or `".pdf,.docx"` |
| `multiple` | Boolean | `false` | Allow selecting multiple files |
| `show_selection` | Boolean | `false` | Also render the selected file names as pills plus an sr-only announcement (Stimulus `file-input` controller); default is the bare input, unchanged |
| `preview` | Boolean | `false` | As `show_selection:`, with a picture of each image and a button to remove each file |
| `paste` | Boolean | `false` | As `show_selection:`, and takes a file pasted in its form. Needs `id:` or `name:` |
| `selection_labels` | Hash | `{}` | Selection strings merged over the English defaults (i18n; defaults to `one: "1 file selected: %{names}"`, `many: "%{count} files selected: %{names}"`, `none: "No files selected"`) |
| `**html_attrs` | Hash | — | Forwarded to the `<input type="file">` element |

## When to use

- The user uploads one or more files and you are composing the field by hand,
  usually inside `form_field`.

## When not to use

- You are inside a model-backed `form_with` — call `f.file_field`, which wires the
  label, hint and error for you.

## Accessibility

The selection pill list (`show_selection: true`) carries an explicit `role="list"`.
Tailwind's preflight sets `list-style: none`, and Safari/VoiceOver drop the implicit list
role once the marker is gone, taking the "N items" count with it — which here is the count
of files the user just chose. No axe rule covers this.
