# Code block

Some code, shown as it was written, that people can read, scroll and copy.

## Installation

```bash
bin/rails g modelrails_ui:add code_block
```

Creates `app/components/ui/code_block_component.rb` and `copy_controller.js`, and installs
`button` and `scroll_area`.

## Usage

```erb
<%= ui :code_block, code: @example.source, language: "ruby" %>
```

Give it a title when the name of the file says more than the language:

```erb
<%= ui :code_block, code: @example.source, language: "ruby", title: "config/routes.rb" %>
```

The code, the title and the language are always escaped, also when a string is marked `html_safe`.

## Colors

Add the Rouge gem, and code with a `language:` gets colors:

```ruby
# Gemfile
gem "rouge"
```

Without Rouge the code is plain, and the rest of the block is the same. It is plain too
when Rouge doesn't know the language, and when the code is longer than 20,000 characters.
Some languages take very long to color, so choose the `language:` yourself when the code
comes from a stranger. `markdown` does that for you.

If Rouge is only in your `development` group, or another gem there brings it, the colors
are missing in production.

There are few colors on purpose, and each is at least 7:1 on the block in light and dark.
Keywords are bold and comments are italic, so they differ in forced colors too. In a
`diff`, the plus and minus signs stay.

## Copying

The Copy button copies the code exactly as you passed it, with its line breaks, and
announces "Copied code to the clipboard". With a title it says "Copied config/routes.rb to
the clipboard". When the browser refuses, a message says to select the code instead.

One character can't be copied. HTML has no way to write a NUL, so the copy has the replacement
character (U+FFFD) in its place.

Pass `copyable: false` to leave the button out. An empty block has none.

It uses `copy`'s controller, so it needs `https://` or `localhost`, and it sends the same
`copy:copied` and `copy:failed` events. The code is in the page twice, once to read and
once to copy. The copy to copy has no `name`, so a form around the block doesn't send it.

## Long lines

A long line doesn't wrap. The block scrolls sideways, by touch, with a mouse, or with the
arrow keys once it has focus.

The block is always a Tab stop, also when everything fits. The server can't know what
fits, and a script that finds out would leave people without the Tab stop until it runs.

Code reads from left to right, also on a right-to-left page.

When the page refreshes itself with a morph, the code stays scrolled to where it was.

## API

| Option | Type | Default | Description |
|---|---|---|---|
| `code` | String | required | The code. `nil` raises `ArgumentError`. An empty string shows an empty block |
| `language` | String, Symbol | `nil` | Such as `"ruby"` or `"rb"`. It is shown above the code when there is no title |
| `title` | String | `nil` | Shown above the code instead of the language |
| `copyable` | Boolean | `true` | Adds a button that copies the code |
| `**html_attrs` | Hash | — | Forwarded to the outer `<div>` |

## Strings

| Key | Default |
|---|---|
| `modelrails_ui.code_block.label` | `Code`, the name of a block without a title or a language |
| `modelrails_ui.code_block.noun` | `code`, in "Copy code" |
| `modelrails_ui.code_block.copy_failed` | `Couldn't copy %{label}. Select it, then use your browser or device copy command.` |

The Copy button's own text comes from `modelrails_ui.copy.action`, `.button_label` and `.copied`.

## When to use

- People read, compare or copy code, a command, a configuration file or some output.

## When not to use

- One word or a short name inside a sentence. Write a `<code>` tag.
- One value to copy, such as a link or a token. Use `copy`.
- A key to press. Use `kbd`.
- The person edits the code. Use `textarea`.

## Accessibility contract

- **Guarantees:** the block has a name (the title, or the language, or "Code"), takes
  focus and shows it with `focus-ring`. It is a group and not a landmark, because a page
  with ten examples would have ten landmarks with the same name. The Copy button is 44px
  high, and what it did is announced.
- **You supply:** a `title:` when a page has several blocks in the same language, so that
  people can tell them apart.
