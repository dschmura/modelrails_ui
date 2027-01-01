# Form draft

Keeps what someone typed in a long form when the tab closes, the browser crashes or they
leave the page. When they open the form again, a notice offers to put it back.

The draft is encrypted and stays in the browser. It is never sent to your server.

## Installation

```bash
rails g modelrails_ui:add form_draft
```

Creates `app/views/shared/_form_draft_notice.html.erb` and
`app/javascript/controllers/form_draft_controller.js`.

**It does nothing until your layout sends a key.** There is no error either, so set this up first.

### The key

Each person needs a key of their own, 32 bytes long, and a short name for it. Make both from
your app's secret:

```ruby
# app/models/form_draft_key.rb
class FormDraftKey
  def self.for(user)
    Rails.application.key_generator.generate_key("form-draft:#{user.id}", 32)
  end

  def self.scope_for(user)
    OpenSSL::HMAC.hexdigest("SHA256", self.for(user), "form-draft-scope").first(8)
  end
end
```

Send them in the `<head>` of your layout, for someone who is signed in:

```erb
<% if Current.user %>
  <meta name="form-draft-key" content="<%= Base64.strict_encode64(FormDraftKey.for(Current.user)) %>">
  <meta name="form-draft-scope" content="<%= FormDraftKey.scope_for(Current.user) %>">
<% end %>
```

The controller takes the key out of the page as soon as it has read it. The page your server
sent still has it, so keep signed-in pages out of the browser's cache with
`Cache-Control: no-store`, and take the tag out of anything that records pages.

Browsers only encrypt on HTTPS and on `localhost`. Anywhere else, no drafts are kept.

### When your app sends someone elsewhere first

If someone's session has ended, sending the form takes them to your sign-in page and nothing is
saved. To the browser that redirect looks the same as an accepted form, so it would delete the
draft. Your app has to say otherwise, with an `X-Form-Refused: 1` header on the page they land on:

```ruby
# app/controllers/concerns/reports_refused_forms.rb
module ReportsRefusedForms
  extend ActiveSupport::Concern

  private

  def process_action(*)
    super

    if response.redirect?
      flash.keep(:form_refused)
      flash[:form_refused] = true unless request.get? || request.head? || @action_finished
    elsif flash[:form_refused]
      response.set_header("X-Form-Refused", "1")
    end
  end

  def send_action(*)
    super.tap { @action_finished = true }
  end
end
```

Include it before anything else in `ApplicationController`:

```ruby
class ApplicationController < ActionController::Base
  include ReportsRefusedForms
```

It marks a form as refused when a `before_action` or a `rescue_from` redirects before the action
has finished. An action that finishes and redirects counts as accepted, even with an alert. To
refuse a form from inside an action, render it again with a 422.

If your layout prints every flash message, leave out `form_refused`.

## Usage

```erb
<%= form_with model: @article, id: "article_form", data: form_draft do |form| %>
  <%= render "shared/form_draft_notice" %>

  <%= form.label :title %>
  <%= form.text_field :title %>
<% end %>
```

- Render the notice inside the form, before the fields.
- Give the form an `id`. Drafts are found by it. Without one, forms that send to the same
  address share a draft.
- If the form has other `data:` settings, pass them through:
  `data: form_draft(controller: "quote", turbo_frame: "_top")`. Its own controllers and actions
  are kept beside the draft's.
- It works with Lexxy as it is.

## What happens to a draft

| When | The draft |
|------|-----------|
| Someone types or chooses something | It is saved a moment later |
| They open the form again | The notice offers it |
| They press "Recover draft" | It goes back in the form, over what is in those fields |
| They press "Discard draft" | It is deleted |
| The form is sent and accepted | It is deleted |
| The server refuses the form | It stays |
| They are sent to sign in, or to another page, before the form is saved | It stays, once your app [says so](#when-your-app-sends-someone-elsewhere-first) |
| 48 hours go by | It is deleted the next time the form opens |
| Someone else signs in on that browser | It is deleted when they open a form with drafts |
| Your app's secret changes | It can't be read any more |

While a draft is on offer it stays as it is, even if the person starts typing. What they type
is backed up only after they press one of the buttons.

## Options

`form_draft` takes:

| Option | Default | Description |
|--------|---------|-------------|
| `key:` | the form's `id` | The name a draft is kept under. Set it when a page repeats a form, or when forms on different pages share an `id` |
| `expires_in:` | 48 hours | How long a draft lasts, such as `1.day` |

These go on a field:

| Attribute | Description |
|-----------|-------------|
| `data-form-draft-ignore` | Never save this field. Password fields are never saved, with or without it |
| `data-form-draft-content` | This field holds what people write. Once a form has one, a draft is kept only while one of them has something in it |

Use `data-form-draft-content` on a form that starts empty and has choices to make, such as a
role. Without it, making a choice is enough to offer a draft with nothing in it. Mark every
field people write in, because words in a field without the mark don't count.

## What it can't save

- **Files.** The browser won't let a script put them back.
- **Hidden fields.** They are never written back. If a value lives only in a hidden field, the
  person is told that some content couldn't be restored. Mark a hidden field that isn't theirs,
  such as a type from the address, with `data-form-draft-ignore`.
- **Fields outside the form** that join it with `form=`.

## Strings

| Key | Default |
|-----|---------|
| `form_draft.notice` | `You have an unsaved draft of this form.` |
| `form_draft.recover` | `Recover draft` |
| `form_draft.discard` | `Discard draft` |
| `form_draft.found` | `Recoverable draft found. Recover and Discard buttons are before the form fields.` |
| `form_draft.restored_one` | `Draft restored. 1 field updated.` |
| `form_draft.restored_other` | `Draft restored. %{count} fields updated.` |
| `form_draft.restored_partial` | `Draft restored. %{count} fields updated. Some content could not be restored and remains saved.` |
| `form_draft.restored_none` | `Draft not restored - none of its content could be written back to this form.` |
| `form_draft.discarded` | `Draft discarded.` |

## When to use

- Losing the words would hurt: an article, an application, a policy, an invitation with a
  message.
- The form takes long enough to fill in that someone may be interrupted or signed out.

## When not to use

- Signing in, changing a password, or adding a passkey.
- A short form that is quick to fill in again. The notice would cost more than it saves.
- A form that sends itself on every change. Putting a draft back would send it.
- Drafts must follow people to another device, or must never be lost: save them on your server.

## Accessibility contract

- **Guarantees:** a draft is announced when the form opens, and so is what Recover and Discard
  did; the buttons work from the keyboard and come before the fields; focus goes to the form
  after either one.
- **You supply:** a label for each field, and the notice at the top of the form.
