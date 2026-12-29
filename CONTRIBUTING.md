# Contributing a component

## Check it doesn't exist

It may be here under another name.

- Run `bin/rails g modelrails_ui:list` in your app. It shows every component and the "Also known as" names.
- Look through [docs/components](docs/components), or Lookbook (`/lookbook`) if your app has it.

## Request it or build it

- **Request it:** open a [component request](https://github.com/dschmura/modelrails_ui/issues/new?template=component_request.yml). Tell us what you were building.
- **Build it for your own app:** run the generator below. The component stays in your app.
- **Build it for everyone:** follow this page from "The bar" on and open a pull request.

## Build it for your own app

```bash
bin/rails g modelrails_ui:new_component price_tag
```

This writes a small component, a Lookbook preview, a component spec and a system spec. It then lists what is left to do. One example in the component spec fails on purpose, and its message says what to replace it with.

- It stops if the gem already has that name, or knows it as another library's name for one of ours. Add `--anyway` to use another library's name for something else.
- It skips the specs your app can't run and tells you what to check by hand.
- `bin/rails destroy modelrails_ui:new_component price_tag` removes the files again.

If other apps would use your component, offer it to the gem. "The bar" says what it needs first.

## The bar

Every component meets all of these.

- A failing test comes first.
- Text contrast is at least 7:1.
- Targets are at least 44px.
- Focus shows with the `focus-ring` outline, never a box-shadow ring.
- Motion stops when the reader has Reduce Motion on.
- It still works in forced colors mode.
- Colors come from semantic tokens only.
- Text the component writes goes through `I18n.t` with a `default:`.
- A missing name or an unknown option raises `ArgumentError`.
- No inline event handlers. Behavior goes in a Stimulus controller.

It also ships with:

- A doc page with "When to use", "When not to use" and "Accessibility contract".
- A Lookbook preview with at least one "Don't" scenario.
- A row in [COMPONENT_STATUS.md](COMPONENT_STATUS.md).
- A row on the "Choosing" page for its section.
- An entry in the two test lists.

## The files

This table is for a component you add to the gem. Copy an existing one: `kbd` if it only displays something, `copy` if people interact with it.

For one people interact with, start from a native `<button>` or `<input>` and write the keyboard tests first, in `test/system/`. Follow `popover_system_test.rb` there, because `copy` has no keyboard tests.

Replace `<name>` with your component's snake_case name. `templates/` below means `lib/generators/modelrails_ui/add/templates/`, and `previews/` means `lib/generators/modelrails_ui/lookbook/templates/previews/`.

| File | What goes in it |
|---|---|
| `templates/<name>/<name>_component.rb.tt` | The component. Its class comment is the same short pointer to the doc that `kbd` has. |
| `templates/<name>/<name>_controller.js` | The Stimulus controller, if it needs one. |
| `test/render/<name>_render_test.rb` | The HTML and ARIA it renders. |
| `test/system/<name>_system_test.rb` | What it does once JavaScript runs, if it has a controller. |
| `docs/components/<name>.md` | The doc page. |
| `previews/ui/<name>_component_preview.rb` | The preview class, with its `@logical_path` section. |
| `previews/ui/<name>_component_preview/<scenario>.html.erb` | One file for each scenario. A "Don't" scenario's name starts with `dont_`. |
| `previews/pages/choosing/` | A row on the page for its section. Layout and Actions have no page. |
| `COMPONENT_STATUS.md` | Its row. Also raise the component counts in the sentence under the table; `test/test_component_status_ledger.rb` checks it. |
| `test/test_generator_components.rb` | Add the name to a list (`LATER` for a new one). |
| `test/test_lookbook_logical_paths.rb` | Add the name and its section to `EXPECTED`. |
| `CHANGELOG.md` | A line under "Unreleased". |

If your component needs another component or a shared module, register that in `lib/generators/modelrails_ui/components.rb`. If its name is in `ALIASES` there, remove that entry.

## Test it

```bash
bundle install
bundle exec rake
```

This runs the tests and RuboCop. The tests run in three lanes: structural, render and browser. The browser lane needs Chrome. [docs/testing.md](docs/testing.md) says what each lane can and cannot prove.

## How it reaches an app

Once your pull request is merged, the component ships in the next tagged release. An app then:

1. Moves the `modelrails_ui` tag in its Gemfile to that release and runs `bundle install`.
2. Runs `bin/rails g modelrails_ui:add <name>`.
3. Commits the copied files. They belong to the app from then on.

To bring a release into an app that already has components, run this from a copy of this repository:

```bash
bin/update-app ../my_app            # shows what would change
bin/update-app ../my_app --write    # changes the files, and marks what clashes with the app's own changes
```

A fork of `modelrails_base` gets its components by syncing, so don't run it there.

Changing a component that already ships? [docs/versioning.md](docs/versioning.md) says what counts as breaking. Say so in the changelog line, with what an app has to do.
