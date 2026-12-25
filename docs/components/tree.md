# Tree

A nested list for things that hold other things, such as folders and pages.

## Installation

```bash
bin/rails g modelrails_ui:add tree
```

Creates `app/components/ui/tree_component.rb`,
`app/javascript/controllers/tree_controller.js` and
`app/javascript/keyboard/keyboard_nav.js`, which the menus share.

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

### Opening and closing

Items start closed. Pass `expanded: true` to start one open, such as the ones around
the current page:

```erb
<% tree.with_item(label: "Guides", expanded: true) do |guides| %>
  <% guides.with_item(label: "Install", href: "/install", "aria-current": "page") %>
<% end %>
```

Clicking an item that holds others opens or closes it. If that item is also a link,
only its arrow does that, and its text follows the link.

Avoid giving `href:` to an item that holds others. A screen reader on a touch screen
can't reach the arrow, so the person using it can't open the item or learn what is
inside. Such an item starts open on its own page and on the pages inside it, whatever
`expanded:` says, but it stays closed everywhere else. Make it a plain item, and put
its own page first inside:

```erb
<% tree.with_item(label: "Lamps") do |lamps| %>
  <% lamps.with_item(label: "All lamps", href: "/lamps") %>
  <% lamps.with_item(label: "Desk lamps", href: "/lamps/desk") %>
<% end %>
```

What someone opened stays open when the page refreshes itself, and when they come back
with the Back button. An item whose count changes, such as "Inbox (3)" to "Inbox (4)",
is still the same item. So is one with a new label in the same place. If an item can get
a new label and move at once, give it its own `id:`.

Without JavaScript, everything is open and the links work. If JavaScript is on but the
tree's script doesn't load, closed items stay hidden and nothing opens them.

### Ids

Each item gets an id made from the tree's label and the labels above it, so it is the
same on every render, but changes when one of those labels does. If you link to an item,
give it its own `id:`. If two trees on one page have the same label, give each its own
`id:`.

## Keyboard

The whole tree is one Tab stop. Tab goes to the row you used last, then to the current
page, then to the first row.

| Key | What it does |
|---|---|
| Down / Up | Goes to the next or previous row |
| Right | Opens a closed item. On an open one, goes to the first item inside |
| Left | Closes an open item. On any other, goes to the item around it |
| Home / End | Goes to the first or last row |
| Enter / Space | Follows a link. On any other item, opens or closes it |
| * | Opens every item at this level |
| Letters | Goes to the next row that starts with what you type. Space counts as one while a name with a space there fits, such as "New York" after "new" |

Right and Left swap over in a right-to-left page.

## API

### tree

| Option | Type | Default | Description |
|---|---|---|---|
| `label` | String | required | What the tree holds. Screen readers say it; it isn't shown |
| `**html_attrs` | Hash | — | Forwarded to the outer `<ul>`. Your own `data-controller` and `data-action` run beside the tree's |

### with_item

| Option | Type | Default | Description |
|---|---|---|---|
| `label` | String | required | The item's text |
| `href` | String | `nil` | Makes the item a link |
| `expanded` | Boolean | `false` | Starts the item open. It does nothing on an item that holds no others |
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
  One Tab stop, and the keys above. Closing an item never loses focus: it moves from
  a row inside to the item itself.
- **You supply:** a label for the tree, item labels that differ from their neighbors,
  and `"aria-current": "page"` on the current page. Leave `href:` off items that hold
  others.
