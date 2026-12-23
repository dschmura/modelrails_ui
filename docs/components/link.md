# Link

An underlined text link to another page, inside a sentence or on its own.

## Installation

```bash
bin/rails g modelrails_ui:add link
```

Creates `app/components/ui/link_component.rb`.

## Usage

```erb
<p>Read <%= ui :link, "the setup guide", href: guide_path %> before you start.</p>
```

The text can also be a block. If you pass both, the block wins.

```erb
<%= ui :link, href: guide_path do %>The <strong>setup</strong> guide<% end %>
```

### A link that opens a new tab

```erb
<%= ui :link, "Example status page", href: "https://status.example.com", external: true %>
```

`external: true` sets `target="_blank"` and adds `noopener` to any `rel:` you
pass. A small icon after the text shows that the link opens a new tab, and screen
readers hear "(opens in a new tab)". The icon stays on the same line as the last
word.

### The current page

```erb
<%= ui :link, "Settings", href: settings_path, current: true %>
```

This sets `aria-current="page"`. It doesn't change how the link looks.

## API

| Option | Type | Default | Description |
|---|---|---|---|
| `text` | String | `nil` | The link text, passed first. Or use a block |
| `href` | String | required | Where the link goes |
| `external` | Boolean | `false` | Opens a new tab, with an icon and hidden text that say so |
| `current` | Boolean | `false` | Sets `aria-current="page"` |
| `**html_attrs` | Hash | — | Forwarded to the `<a>` |

A link with no text raises `ArgumentError`, and so does `href: nil`.

The hidden text comes from `modelrails_ui.link.new_tab` in your locale file.

## When to use

- A sentence or a short line of text points to another page.

## When not to use

- It does something, such as save, delete or open a dialog. Use `button`.
- It is the main call to action on the page. Use `button` with `href:`.
- It is part of a menu or a trail of pages. Use `navbar`, `sidebar` or
  `breadcrumb`, which space their own links.

## Accessibility contract

- **Guarantees:** always underlined, so color is never the only sign that it is a
  link; `focus-ring` on keyboard focus; 7:1 text contrast on `bg-surface` and
  `bg-surface-raised`.
- **Target size:** a link inside a sentence is exempt from the 44px target size,
  so this component doesn't set one. A link that stands alone is not exempt. Give
  it a 44px box with `class: "inline-flex min-h-input min-w-11 items-center"`.
- **You supply:** text that makes sense read on its own. "Read the setup guide"
  works, and "click here" doesn't.
- **On `bg-surface-sunken`:** pass `class: "text-text-heading"`. In the light theme
  the link color measures 6.86:1 there, which misses our 7:1 rule. The heading
  color passes, and the underline still marks the link.
