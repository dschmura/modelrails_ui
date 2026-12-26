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

Refusing the address doesn't take away what is already on the screen. Someone who loses
permission keeps seeing the old content, with "This section couldn't load." under it. If
they had typed in the part, they don't even see that, because the address isn't asked. To
take a part away from someone, leave it out of the page: the next refresh then removes it,
with anything typed in it.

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

It also covers an app that says "not found" or "not allowed" by redirecting back to the
page someone was on. That page brings back only the placeholder. The part knows it by a
comment inside, `<!--deferred-placeholder-->`, so don't strip comments from your HTML. A
different deferred part inside the answer loads as usual.

If the answer has `<meta name="turbo-visit-control" content="reload">`, as some sign-in
pages do, Turbo opens it in place of the whole page instead. Leave that tag out if people
could lose what they typed elsewhere on the page.

If an answer had begun to arrive before the component's script started, it gets ten seconds
more. Then the message shows, and an answer that still comes takes its place.

A form is different. If its answer is an error page, an empty error, a sign-in page or
the page the part is on, or never comes, the part says "We can't tell if that worked.
Anything you typed is still here." What was typed stays, and there is no "Try again",
because that would load the part again and empty the form. People press your own button
again. A form with only a button, such as "Delete", says the same, and the part keeps
updating. So after a save that worked, redirect to the part's own address, not to the
page around it. To go back to the whole page, give the form `data-turbo-frame="_top"`.
An error you send as a Turbo Stream speaks for itself. A form in another frame inside
the part is that frame's business, and Turbo writes "Content missing" there.

### When the page refreshes itself

What has loaded stays on the page, and the frame asks its address for anything new. It
doesn't ask once someone has followed a link inside it, or once the address has led to
another page with the part's content in it. After a redirect to a page without it, such
as your sign-in page, the next refresh asks again. A part that hasn't loaded yet isn't
asked for again, so a refresh never holds it up. If it had failed, it waits for "Try
again".

What someone typed or picked stays. From the first key, the part shows nothing new, even
if the server gives it another `src:`, until one of these happens:

- They save the form, and the answer is a success. It doesn't have to load the part again.
  A form in another frame inside the part counts too.
- They reset the form, or the form leaves the page.
- They follow a link in the part. If the link can't load, the form stays and the message
  shows without "Try again", because that would empty the form.

With two forms filled in, saving one empties the other if the answer loads the part again,
as in any Turbo Frame. Give each form a frame of its own if both should stay. An answer
that doesn't load the part, such as a Turbo Stream, leaves the other form alone. A field outside any form can't be
saved as far as the part can tell, so put fields in a form. Emptying a field by hand
doesn't count as a reset. A form that comes back with an error (a 4xx or 5xx status)
stays, with its messages.

If keeping the form would leave the wrong one on the page, give the new part another
`id:`. Turbo then puts it in place of the old one, with what was typed.

This works with any field that sends `input` or `change`, and with the Lexxy editor. A
change made by a script counts only after someone has pressed a key or clicked since the
part loaded, because some editors send one as they start. For an editor with an event of
its own, pass it along: `data: { action: "my-editor:change->deferred#leaveAlone" }`.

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
