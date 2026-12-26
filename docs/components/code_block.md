# Code block

Some code, shown as it was written, that people can read, scroll and copy.

## Installation

```bash
bin/rails g modelrails_ui:add code_block
```

Creates `app/components/ui/code_block_component.rb` and installs `scroll_area`.

## Usage

```erb
<%= ui :code_block, code: @example.source, language: "ruby" %>
```

Give it a title when the name of the file says more than the language:

```erb
<%= ui :code_block, code: @example.source, language: "ruby", title: "config/routes.rb" %>
```

The code is always escaped, also when the string is marked `html_safe`.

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

## Long lines

A long line doesn't wrap. The block scrolls sideways, by touch, with a mouse, or with the
arrow keys once it has focus.

The block is always a Tab stop, also when everything fits. The server can't know what
fits, and a script that finds out would leave people without the Tab stop until it runs.

Code reads from left to right, also on a right-to-left page.

## API

| Option | Type | Default | Description |
|---|---|---|---|
| `code` | String | required | The code. `nil` raises `ArgumentError`. An empty string shows an empty block |
| `language` | String, Symbol | `nil` | Such as `"ruby"` or `"rb"`. It is shown above the code when there is no title |
| `title` | String | `nil` | Shown above the code instead of the language |
| `**html_attrs` | Hash | — | Forwarded to the outer `<div>` |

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
  with ten examples would have ten landmarks with the same name.
- **You supply:** a `title:` when a page has several blocks in the same language, so that
  people can tell them apart.
