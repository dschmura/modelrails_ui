# WYSIWYG

A rich-text field that sends HTML with its form. It works with two editors: **Trix**,
which comes with Rails' Action Text, and **Lexxy**, from the `lexxy` gem.

## Setup

The component doesn't load the editor, so set that up first.

Trix:

```bash
bundle add actiontext
rails action_text:install
```

Lexxy:

```bash
bundle add lexxy
```

Then follow the [Lexxy README](https://github.com/basecamp/lexxy) to load its script and
stylesheet.

## Usage

```erb
<%# Trix, the default %>
<%= ui :wysiwyg, name: "body", value: @post.body %>

<%# Lexxy %>
<%= ui :wysiwyg, name: "body", value: @post.body, adapter: :lexxy %>

<%# In a form field, which gives it a label, a hint and an error %>
<%= ui :form_field, id: "post_body", label: "Your story", error: @post.errors[:body].first do |f| %>
  <%= ui :wysiwyg, name: "post[body]", value: @post.body, **f.input_attrs %>
<% end %>
```

## Parameters

| Parameter     | Type    | Default          | Description                                                        |
|---------------|---------|------------------|--------------------------------------------------------------------|
| `name`        | String  | required         | The form field's name                                              |
| `adapter`     | Symbol  | `:trix`          | `:trix` or `:lexxy`                                                |
| `value`       | String  | `nil`            | The HTML to start with                                             |
| `placeholder` | String  | `nil`            | Text shown while the editor is empty                               |
| `toolbar`     | Boolean | `true`           | Show the formatting toolbar                                        |
| `label`       | String  | "Rich text editor" | The editor's name for screen readers, when no `<label>` gives it one |
| `id`          | String  | from `name`      | The editor's id. Pass it with a `<label for>`; the label then names the editor |
| `describedby` | String  | `nil`            | The ids of its hint and error                                      |
| `invalid`     | Boolean | `false`          | Shows the field as wrong, and says so to screen readers            |
| `required`    | Boolean | `false`          | The form can't be sent while it is empty                           |
| `class`       | String  | `nil`            | Extra classes on the wrapper `<div>`                               |

Two fields with the same `name` on one page need an `id` each.

## No files

The field sends HTML and nothing else, so it refuses files that are dropped or pasted in.
When people need to add files, use Rails' own `rich_text_area`, which uploads them.

## Styling

Trix's text is in `.trix-content` and Lexxy's is in `.lexxy-content`. Lexxy also draws its
own toolbar and border, from its own stylesheet.

## When to use

- People write text with bold, links or lists in it, and your app uses Trix or Lexxy.

## When not to use

- Plain text is enough: use `textarea`.
- People add files: use `rich_text_area`.

## Accessibility contract

With Trix, the component guarantees:

- The toolbar is one Tab stop. The arrow keys move between its buttons, and Enter or Space
  presses one. Focus then goes back to the text.
- Each button has a translated name, says whether it is on, and is at least 44px.
- The link button opens a labelled box for the address. A wrong address gets a message, and
  Escape closes the box.
- What someone has typed stays when the page refreshes itself.

With Lexxy, the toolbar and its keys are Lexxy's own.

You supply a name: a `<label>` with `id:`, or `label:`.

## Old options

Quill support was removed in 0.30, and `height:` with it, because only Quill used it.
`adapter: :quill` and `height:` raise `ArgumentError`. Quill writes every list as an `<ol>`,
with the kind in `data-list`, so check saved bullet lists before you switch.

`id:` now goes on the editor. Before 0.30 it went on the wrapper `<div>`.
