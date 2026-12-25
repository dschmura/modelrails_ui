# Tree

A nested list for things that hold other things, such as folders and pages.

## Installation

```bash
bin/rails g modelrails_ui:add tree
```

Creates `app/components/ui/tree_component.rb`.

## Usage

Give an item its own items by nesting them. An item with `href:` is a link.

```erb
<%= ui :tree, label: "Handbook" do |tree| %>
  <% tree.with_item(label: "Getting started") do |section| %>
    <% section.with_item(label: "Install", href: "/handbook/install") %>
    <% section.with_item(label: "First steps", href: "/handbook/first-steps") %>
  <% end %>
  <% tree.with_item(label: "Contact", href: "/handbook/contact") %>
<% end %>
```

Pass `"aria-current": "page"` to the item for the page the person is on.

A tree with no items renders nothing. Show an `empty_state` in its place.

### Ids

Each item gets an id made from the tree's label and the labels above it, so it is the
same on every render. If two trees on one page have the same label, give each its own
`id:`.

## API

### tree

| Option | Type | Default | Description |
|---|---|---|---|
| `label` | String | required | What the tree holds. Screen readers say it; it isn't shown |
| `**html_attrs` | Hash | — | Forwarded to the outer `<ul>` |

### with_item

| Option | Type | Default | Description |
|---|---|---|---|
| `label` | String | required | The item's text |
| `href` | String | `nil` | Makes the item a link |
| `**html_attrs` | Hash | — | Forwarded to the item's `<a>` or `<span>` |

A blank `label:` raises `ArgumentError`.

## When to use

- People look through things nested three or more levels deep, or of uneven depth.

## When not to use

- There are one or two levels. Use `list_group` or `accordion`.
- It is the main navigation of your app. Use `sidebar`.
- Each row has buttons or fields. A tree item holds only its own text, so use `table`.

## Accessibility contract

- **Guarantees:** `role="tree"` with your label as its name. Each item says its level,
  its position and how many items sit beside it. Rows are at least 44px high.
- **You supply:** a label for the tree, item labels that differ from their neighbors,
  and `"aria-current": "page"` on the current page.
