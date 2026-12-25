# Toast Trigger

A button that shows a toast you wrote in the page, with no request to the server.

## Installation

```bash
bin/rails g modelrails_ui:add toast_trigger
```

Creates `app/components/ui/toast_trigger_component.rb` and
`app/javascript/controllers/toast_trigger_controller.js`, and installs `button`.

## Usage

It needs three things on the page: a region that is there from the start, a
`<template>` holding the toast, and the button.

```erb
<%= ui :toaster, id: "toasts" %>

<template id="tour-toast">
  <%= render UI::ToasterComponent::ToastComponent.new(message: "The tour starts on Monday") %>
</template>

<%= ui :toast_trigger, template: "tour-toast", region: "toasts" do %>
  When is the tour?
<% end %>
```

The button takes the options of `button`, such as `variant:` and `tone:`.

### With your own toasts

Any region and any markup will do. The region has to be a live region, and has to be on
the page, empty, before the toast arrives. Screen readers say nothing otherwise.

```erb
<div id="toasts" role="status" aria-atomic="false"></div>
<template id="tour-toast"><p class="toast">The tour starts on Monday</p></template>
```

`aria-atomic="false"` lets a screen reader read only the new toast. Without it, the browser
tells screen readers to read the whole region again each time.

A toast stays when the page refreshes itself with a morph, unless the refresh brings a
toast from the server. That one then takes its place. A template with only words in it,
and no element around them, doesn't stay.

In your own region, removing a toast is up to you.

Leave ids out of the template. Each press adds another copy, and an id may only be on
the page once.

## API

| Option | Type | Default | Description |
|---|---|---|---|
| `template` | String | required | The id of the `<template>` to copy |
| `region` | String | required | The id of the element the copy goes into |
| `**html_attrs` | Hash | — | Forwarded to `button`, its `variant:`, `tone:` and `size:` included |

The block is the button's text. A blank `template:` or `region:` raises `ArgumentError`,
and so does a button with neither text nor an `aria-label`. Your own `data:` is kept, and
a `controller` or `action` in it runs beside the component's.

In development and test, pressing the button logs an error in the browser's console when
the template or the region is missing, or when the region isn't a live region.

## When to use

- Pressing a button only needs a short answer, and the page already knows it.

## When not to use

- The server decides what to say, as after saving a form. Send the toast from there. See
  `toaster`.
- People need the text later. Put it on the page: a toast goes away.
- The text explains a control. Use `tooltip` or `popover`.

## Accessibility contract

- **Guarantees:** a real button, at least 44px high, with the `focus-ring` outline.
  Focus stays on it when the toast shows. The toast is added inside your live region, so
  screen readers read it out.
- **Without JavaScript** the button does nothing, so nothing people need may be only in
  the toast.
- **You supply:** the button's text, and a live region that is on the page from the
  start. `toaster` is one.
