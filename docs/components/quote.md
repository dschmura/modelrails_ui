# Quote

Text that people can quote in a field on the same page: a post, a comment, a ticket. They
quote all of it, or the part they select.

## Installation

```bash
rails g modelrails_ui:add quote
```

Creates `app/components/ui/quote_component.rb` and
`app/javascript/controllers/quote_controller.js`, and installs `button`.

## Usage

```erb
<%= ui :quote, to: "comment_body", author: @post.author.name do %>
  <%= ui :markdown, @post.body %>
<% end %>

<%= form_with model: [@post, @comment] do |f| %>
  <%= f.text_area :body, id: "comment_body" %>
<% end %>
```

Each passage has its own, and many can share a field:

```erb
<% @comments.each do |comment| %>
  <%= ui :quote, to: "comment_body", author: comment.author.name do %>
    <%= ui :markdown, comment.body %>
  <% end %>
<% end %>
```

## Two buttons

- **Under the passage,** always there. It quotes the selected part, or the whole passage when
  nothing is selected.
- **Beside the selection,** while there is one. It is a shortcut for the mouse, so it is no Tab
  stop. Escape hides it. On touch screens it is below the text, away from the phone's own menu.

## What goes in the field

| Field | What arrives |
|-------|--------------|
| `<textarea>` | `> ` in front of each line, which `markdown` shows as a quote |
| Trix or Lexxy | A quote block |

The quote goes after what is already typed, with "Ana wrote:" above it when there is an
`author:`. Focus moves to the field, with the cursor below the quote. The field sends its
usual event, so drafts and unsaved changes are noticed.

Only text is taken from the passage. Bold, links and pictures don't come along, and anything
that looks like HTML stays text.

While Lexxy uploads a file, a press adds nothing and shows Lexxy's own "Please wait" message,
because adding the quote would cancel the upload. The same goes for any message you set with
`setCustomValidity`.

Show the field only to people who can use it, and leave `quote` out for the rest. A press with
no field on the page raises an error in the browser's console.

## API

| Option | Type | Default | Description |
|--------|------|---------|-------------|
| `to` | String | required | The id of the field: a `<textarea>`, or a Trix or Lexxy editor |
| `author` | String | `nil` | Who wrote the text. Goes above the quote, and in the button's spoken name |
| `label` | String | "Quote" | The button's text. It takes the place of the spoken name too |
| `**html_attrs` | Hash | — | Forwarded to the wrapper. Your `controller` and `action` run after its own |

A blank `to:` or an empty block raises `ArgumentError`.

## When to use

- People answer something they can read on the same page.

## When not to use

- You show a quote: use `markdown`, or a `<blockquote>`.
- People copy text to take it elsewhere: use `copy`.

## Accessibility contract

- **Guarantees:** the button under the passage does all that the one beside the selection
  does, from the keyboard too; it is at least 44px; with `author:` its name says whose text it
  is; focus goes to the field.
- **You supply:** a field with a label, and `author:` or `label:` when a page has more than one
  passage.
