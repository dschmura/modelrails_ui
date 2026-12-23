# Contributing a component

## Check it doesn't exist

It may be here under another name.

- Run `bin/rails g modelrails_ui:list` in your app. It shows every component and the "Also known as" names.
- Look through [docs/components](docs/components), or Lookbook (`/lookbook`) if your app has it.

## Request it or build it

- **Request it:** open a [component request](https://github.com/dschmura/modelrails_ui/issues/new?template=component_request.yml). Tell us what you were building.
- **Build it:** follow this page and open a pull request.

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

Copy an existing component. Use `kbd` for one that only displays something, and `copy` for one people interact with.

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
