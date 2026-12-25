# frozen_string_literal: true

require "system_test_helper"
load_component "context_menu", "context_menu_component.rb.tt"

BrowserHarness.scenario("context_menu_data", controllers: %w[menu],
  modules: %w[overlays/top_layer keyboard/keyboard_nav]) do
  view = ActionController::Base.new.view_context
  menu = UI::ContextMenuComponent.new.render_in(view) do |c|
    c.with_trigger { "Report" }
    c.with_item(data: {action: "click->shop#track"}) { "Edit" }
    c.with_item("data-action": "click->shop#track") { "Copy" }
    c.with_item(data: {action: "click->menu#activate click->shop#track"}) { "Share" }
    nil
  end
  view.safe_join([view.tag.div(menu, data: {controller: "shop"}), <<~HTML.html_safe])
    <script type="module">
      import { Application, Controller } from "@hotwired/stimulus"
      window.tracked = []
      Application.start().register("shop", class extends Controller {
        track({ target }) { window.tracked.push(target.textContent) }
      })
    </script>
  HTML
end

# The caller's data on the menu itself, and something outside it to click.
{nested: {data: {controller: "shop", action: "click->shop#track"}},
 flat: {"data-controller": "shop", "data-action": "click->shop#track"}}.each do |spelling, attrs|
  BrowserHarness.scenario("context_menu_data/#{spelling}", controllers: %w[menu],
    modules: %w[overlays/top_layer keyboard/keyboard_nav]) do
    view = ActionController::Base.new.view_context
    menu = UI::ContextMenuComponent.new(**attrs).render_in(view) do |c|
      c.with_trigger { "Report" }
      c.with_item { "Edit" }
      nil
    end
    view.safe_join([menu, view.tag.button("elsewhere", type: "button"), <<~HTML.html_safe])
      <script type="module">
        import { Application, Controller } from "@hotwired/stimulus"
        window.tracked = []
        Application.start().register("shop", class extends Controller {
          track({ target }) { window.tracked.push(target.textContent) }
        })
      </script>
    HTML
  end
end

# A caller's own action on an item must not cost the item the menu's.
class ContextMenuDataSystemTest < BrowserTestCase
  {"Edit" => 0, "Copy" => 1, "Share" => 2}.each do |label, steps|
    define_method(:"test_choosing_#{label}_runs_the_callers_action_and_closes_the_menu") do
      visit_scenario("context_menu_data")
      find("[data-menu-target=trigger]").execute_script("this.focus()")
      press(:Down)
      steps.times { press(:Down) }
      press(:Enter)

      assert_no_selector "[role=menu]"
      assert_equal "Report", page.evaluate_script("document.activeElement.textContent.trim()")
      assert_equal [label], page.evaluate_script("window.tracked")
    end
  end

  def test_an_action_the_caller_repeats_is_wired_once
    visit_scenario("context_menu_data")

    assert_equal "click->menu#activate click->shop#track", find_button("Share", visible: :all)["data-action"]
  end
end

# A caller's own controller and action on the menu run beside the menu's.
class ContextMenuWrapperDataSystemTest < BrowserTestCase
  %w[nested flat].each do |spelling|
    define_method(:"test_#{spelling}_data_runs_the_callers_action_and_the_menu_still_works") do
      visit_scenario("context_menu_data/#{spelling}")
      find("[data-menu-target=trigger]").execute_script("this.focus()")
      press(:Down)

      assert_selector "[role=menu]"
      click_button "Edit"

      assert_no_selector "[role=menu]"
      assert_equal ["Edit"], page.evaluate_script("window.tracked")
      press(:Down)

      assert_selector "[role=menu]"
      click_button "elsewhere"

      assert_no_selector "[role=menu]"
    end
  end
end
