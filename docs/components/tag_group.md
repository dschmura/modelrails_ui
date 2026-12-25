# Tag group

What is chosen already, as a list of tags the person can remove: the people a message
goes to, the topics of an article.

## Installation

```bash
rails g modelrails_ui:add tag_group
```

Creates `app/components/ui/tag_group_component.rb` and its Stimulus controller.

## Usage

```erb
<%= ui :tag_group, label: "Reviewers", name: "article[reviewer_ids]" do |group| %>
  <% @article.reviewers.each do |reviewer| %>
    <% group.with_item(label: reviewer.name, value: reviewer.id) %>
  <% end %>
<% end %>
```

Each tag sends its value in a hidden `article[reviewer_ids][]`. Removing the tag removes
that field, so saving the form saves what is left. Without JavaScript the tags show and
send their values, but there are no Remove buttons.

Adding a tag is up to your form: a `combobox` beside the group, for example. Send the
whole group back with a Turbo Stream that replaces it, without `method="morph"`. Build it
from the tags the form sent. The saved ones still include the tags the person has removed.

## In a form field

`form_field` writes its own label, so hide this one. The hint and the error describe the
group.

```erb
<%= ui :form_field, label: "Reviewers", hint: "Two at most.", id: "article_reviewers" do |f| %>
  <%= ui :tag_group, name: "article[reviewer_ids]", label: "Reviewers", label_hidden: true,
        **f.input_attrs do |group| %>
    ...
  <% end %>
<% end %>
```

ARIA has no "required" for a group, so say it in the hint if one tag must stay. Clicking
the label does nothing, because a group isn't a field.

## When every tag is removed

A form with no values sends nothing, and the server would read that as "no change". So
the group also sends one empty value. Rails ignores it for `*_ids=`. Anywhere else, drop
the blank one:

```ruby
Array(params.dig(:article, :topics)).reject(&:blank?)
```

Pass `include_hidden: false` if your form already sends one.

The group says "None" when there are no tags. Use the `empty` slot for your own words:

```erb
<% group.with_empty { "Nobody yet. Add a reviewer below." } %>
```

## Tags that are links

```erb
<% group.with_item(label: "Accessibility", value: "a11y", href: topic_path("a11y")) %>
```

## Saving at once

Removing a tag sends two events that bubble from the group: `change`, as any form
control does, and `tag-group:removed`, with the tag's `value` and `label` in
`event.detail`. To save each change without a Save button, listen for `change`:

```erb
<%= form_with model: @article, data: { controller: "auto-submit", action: "change->auto-submit#submit" } do %>
```

Without `name:` nothing is sent with a form, and the event is how your app hears of it.
Such a group needs an `id:`.

## On a page that refreshes itself

A removed tag stays removed when Turbo refreshes the page with a morph, until a form sent
without it has saved. Other tags follow the server. It stays removed after the Back
button too.
A form's Reset button doesn't bring it back.

## API

| Option | Type | Default | Description |
|--------|------|---------|-------------|
| `label` | String | required | Names the group. A blank one raises `ArgumentError` |
| `name` | String | `nil` | The form field name. `[]` is added if it isn't there |
| `label_hidden` | Boolean | `false` | Names the group with `aria-label` instead of a visible label |
| `include_hidden` | Boolean | `true` | Sends one empty value, as above. Only with `name:` |
| `id` | String | from `name` | The group's id. Without `name:` it is required, or it raises `ArgumentError` |
| `describedby` | String | `nil` | Ids of the hint and the error, as `form_field` gives them |
| `invalid` | Boolean | `false` | Marks the group as invalid |
| `required` | Boolean | `false` | Accepted from `form_field`, and does nothing |
| `**html_attrs` | Hash | — | Forwarded to the outer `<div>` |

| Slot | Holds |
|------|-------|
| `with_item(label:, value:, href: nil)` | One tag. A blank label or value, or the same value twice, raises `ArgumentError` |
| `with_empty` | What shows when there are no tags |

## Strings

| Key | Default |
|-----|---------|
| `modelrails_ui.tag_group.remove` | `Remove %{label}` |
| `modelrails_ui.tag_group.removed` | `Removed %{label}` |
| `modelrails_ui.tag_group.empty` | `None` |

## When to use

- People see what is chosen and take things away: recipients, topics, filters in use.

## When not to use

- They choose from a small set that stays in view — use `chip_group`.
- They add as well as remove from a long list — put a `combobox` beside this.
- Nothing can be removed — use `badge`.

## Accessibility contract

- **Guarantees:** a named group with a real list; a 44px button on each tag, named
  "Remove Ada"; focus moves to the next tag's button, then the previous one's, then the
  group; a status region says "Removed Ada"; holding Enter down removes one tag, not
  all of them.
- **You supply:** `label:`; tags whose labels differ, because the label is what tells the
  Remove buttons apart; and an `id:` when two groups on a page have the same `name:`.
