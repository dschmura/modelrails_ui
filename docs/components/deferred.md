# Deferred

A part of a page that loads after the rest, in a Turbo Frame.

## Installation

```bash
bin/rails g modelrails_ui:add deferred
```

Creates `app/components/ui/deferred_component.rb` and
`app/javascript/controllers/deferred_controller.js`, and installs `button` and
`skeleton`. Your app needs Turbo, which comes with Rails.

## Usage

Give it an id and the address to load:

```erb
<%= ui :deferred, id: "visits", src: visits_path %>
```

The page at that address answers with a frame of the same id:

```erb
<%# app/views/visits/index.html.erb %>
<%= turbo_frame_tag "visits" do %>
  <p>1,204 visits this week</p>
<% end %>
```

It loads when it scrolls into view. Pass `loading: :eager` to load it as soon as the
page opens.

### Who may see it

The address is a page of its own, and anyone can open it directly. Check there that the
person may see it, as you would for any other page.

Never build `src:` from something a person sent, such as `params[:url]`. What the address
answers goes into your page, scripts and all.

### While it loads

A grey block holds the space. Pass your own placeholder as the block, in the shape of
what will arrive, so the page doesn't jump:

```erb
<%= ui :deferred, id: "visits", src: visits_path do %>
  <%= ui :skeleton, class: "h-6 w-48" %>
<% end %>
```

### When it can't load

"This section couldn't load." and a "Try again" button take the placeholder's place. That
covers a lost connection, an error page, and any page without the frame in it, such as
your sign-in page after a redirect. "Try again" asks for the first address again, as
often as it takes. What had loaded before stays on the page.

If the answer has `<meta name="turbo-visit-control" content="reload">`, as some sign-in
pages do, Turbo opens it in place of the whole page instead. Leave that tag out if people
could lose what they typed elsewhere on the page.

If an answer had begun to arrive before the component's script started, it gets ten seconds
more. Then the message shows, and an answer that still comes takes its place.

### When the page refreshes itself

What has loaded stays on the page, and the frame asks its address for anything new. It
doesn't ask once someone has followed a link inside it, or if the address redirects. A
part that hasn't loaded yet isn't asked for again, so a refresh never holds it up. If it
had failed, it waits for "Try again".

If a refresh can't reach the address, what was there stays, with the message above. The
message is said once, however often the page refreshes.

What this costs:

- Each loaded part makes one request on every refresh, so 20 parts make 20. For many
  parts, or a page that refreshes often, render them together or update them with a stream.
- A new refresh stops the request before it. A part slower than the refreshes shows
  nothing new until they pause.
- An address that is different on every render, such as one with the time in it, loads as a
  new part each time. Keep it the same.
- A `<details>` someone opened in the part closes when the answer comes.

Coming back with the Back button shows what had loaded. A part that had failed loads
again.

### Without JavaScript

An "Open this section" button goes to the address itself, so that page has to make
sense on its own.

### Links inside

A link in what arrives loads inside the frame, as in any Turbo Frame. Give it
`data-turbo-frame="_top"` to open the whole page.

## API

| Option | Type | Default | Description |
|---|---|---|---|
| `id` | String | required | The frame's id, the same in the page and in the answer |
| `src` | String | required | The address to load |
| `loading` | Symbol | `:lazy` | `:lazy` loads when it scrolls into view, `:eager` at once |
| `**html_attrs` | Hash | — | Forwarded to the outer `<div>`. Your own `data-controller` and `data-action` run beside ours |

A blank `id:` or `src:`, or an unknown `loading:`, raises `ArgumentError`.

## When to use

- One part of a page is slow, and the rest is useful without it.
- A part far down the page is one that many people never reach.

## When not to use

- It is what people came for. Render it with the page.
- It is quick to render. Another request makes it slower.
- You are waiting for a task to finish. Use `progress` or `spinner`.

## Accessibility contract

- **Guarantees:** the placeholder is hidden from screen readers when it is ours. The
  frame is marked busy while it loads, and screen readers hear "Loading…" once. Links
  you follow inside it afterwards say nothing extra. They hear at once when it can't load.
  When "Try again" works, focus goes from the button to what arrived.
- **You supply:** a heading outside it, so people know what is on its way, and a
  placeholder about as big as what arrives.
