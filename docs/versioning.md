# Versions and updates

Your app holds its own copies of our components. Raising the gem's version does not change them. They change when you run `add` again.

So a breaking change here is one that can break your app once you take the new copy, or that stops you from installing the new version.

## What counts as breaking

| Change | Example |
|---|---|
| Removing or renaming a component, option, slot or generator | 0.27.0 removed `pagination` |
| Changing a `data-slot` name or a role that your CSS or tests may use | 0.18.0 moved `role="alert"` to an inner element in `error_summary` |
| Moving `class:` to a different element | 0.12.0 moved it from the `<ol>` to the `<nav>` in `breadcrumb` |
| Removing or renaming a translation key | 0.19.0 replaced `form_draft.restored` with four keys |
| Removing or renaming a color token | Renaming `--color-surface` would be one |
| Removing or renaming a Stimulus controller, target, value or event | Renaming the `copy:copied` event would be one |
| Removing or renaming a constant from the list below | Renaming `TH` in `table` would be one |
| Raising the lowest supported Ruby, Rails or ViewComponent | 0.26.0 dropped Ruby 3.2 |

### Constants you can use

Some components give you a constant with the classes for a part you write yourself, such as a table's header cell. These names are part of the promise:

- `UI::TableComponent::TH`
- `UI::CommandComponent::GROUP_WRAPPER`
- `UI::CommandComponent::GROUP`
- `UI::CommandComponent::ITEM`
- `UI::CommandComponent::SHORTCUT`
- `UI::CommandComponent::SEPARATOR`

The classes inside them can change in any release, like the rest of a component's classes.

## What doesn't

- **A new component.**
- **A new option with a safe default.** `separator` gained `label:` in 0.27.0. Without it, nothing changes.
- **A fix that makes a component do what its page already says.** The `chip_group` page said `aria_label:` was the spoken name, but a screen reader could ignore it. 0.27.0 fixed that.

An accessibility fix may change how a component looks. In 0.22.0 the links in `navigation_menu` panels grew to 44px. The changelog says when this happens.

## What the promise leaves out

These can change in any release, including a patch:

- private methods
- every other constant, such as `COMBOS` in `button`
- the Tailwind classes inside a component

If your app overrides or edits any of these, check the diff when you update.

## What we promise

| | Before 1.0 | From 1.0 |
|---|---|---|
| Patch release, such as 0.27.0 to 0.27.1 | No breaking changes | No breaking changes |
| Minor release, such as 0.27 to 0.28 | May have breaking changes | No breaking changes |
| Major release, such as 1.0 to 2.0 | | May have breaking changes |

The [changelog](../CHANGELOG.md) names every breaking change and says what to do about it.

## Update a copy

1. Read the [changelog](../CHANGELOG.md) from your version to the new one.
2. Commit your work, so the update is a separate diff.
3. Raise the `modelrails_ui` tag in your Gemfile and run `bundle install`.
4. Run `add` for each component you want to update:

   ```bash
   bin/rails g modelrails_ui:add table scroll_area
   ```

   It stops at each file that differs from the new version. Press `d` to see the difference, `y` to take the new file or `n` to keep yours.
5. Review `git diff`, run your tests and commit.

Things to know:

- **`y` replaces the whole file.** It does not merge, so put your own edits back from the diff. [Keeping components up to date](customization.md#keeping-components-up-to-date) shows where to put a change so an update leaves it alone.
- **Name the components it depends on too.** `add table` leaves a `scroll_area` you already have alone, which is why the example names both.
- **Some files are shared.** `dialog`, `sheet`, `drawer` and `gallery` use the same `modal_controller.js`. If you take a new shared file, update every component you have that uses it.
- **Tokens and translations come from `install`.** Run `bin/rails g modelrails_ui:install` to update `modelrails_ui.css` and `modelrails_ui.en.yml`. It stops at files that differ, as `add` does. It skips the CSS if your main Tailwind file defines the tokens itself, and it never replaces your `ApplicationComponent` or `ui_helper.rb`.
