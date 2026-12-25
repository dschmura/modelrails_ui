# frozen_string_literal: true

require "system_test_helper"
load_component "dropdown_menu", "dropdown_menu_component.rb.tt"

BrowserHarness.scenario("dropdown_menu_data", controllers: %w[menu submenu],
  modules: %w[overlays/top_layer keyboard/keyboard_nav]) do
  view = ActionController::Base.new.view_context
  menu = UI::DropdownMenuComponent.new.render_in(view) do |c|
    c.with_trigger { "Actions" }
    c.with_item(data: {action: "click->shop#track"}) { "Edit" }
    c.with_item("data-action": "click->shop#track") { "Copy" }
    c.with_item(checkbox: true, data: {action: "click->menu#activate click->shop#track"}) { "Pinned" }
    c.with_item(checkbox: true, data: {action: "menu#activate click->shop#track"}) { "Starred" }
    c.with_item(submenu: "Share") { |sub| sub.with_item(data: {action: "click->shop#track"}) { "Email" } }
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
  BrowserHarness.scenario("dropdown_menu_data/#{spelling}", controllers: %w[menu],
    modules: %w[overlays/top_layer keyboard/keyboard_nav]) do
    view = ActionController::Base.new.view_context
    menu = UI::DropdownMenuComponent.new(**attrs).render_in(view) do |c|
      c.with_trigger { "Actions" }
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
class DropdownMenuDataSystemTest < BrowserTestCase
  def setup
    super
    visit_scenario("dropdown_menu_data")
    find_button("Actions").execute_script("this.focus()")
    press(:Down)
  end

  {"Edit" => [], "Copy" => [:Down]}.each do |label, keys|
    define_method(:"test_choosing_#{label}_runs_the_callers_action_and_closes_the_menu") do
      keys.each { |key| press(key) }
      press(:Enter)

      assert_no_selector "[role=menu]"
      assert_equal "Actions", page.evaluate_script("document.activeElement.textContent.trim()")
      assert_equal [label], page.evaluate_script("window.tracked")
    end
  end

  def test_choosing_a_submenu_item_runs_the_callers_action
    press(:Up)
    press(:Right)
    press(:Enter)

    assert_no_selector "[data-submenu-target=panel]"
    assert_equal ["Email"], page.evaluate_script("window.tracked")
  end

  # "Starred" repeats it in Stimulus' short form, which leaves the event out.
  {"Pinned" => 2, "Starred" => 3}.each do |label, downs|
    define_method(:"test_#{label}_repeats_the_menus_action_and_switches_once") do
      downs.times { press(:Down) }
      press(:Enter)

      assert_selector "[role=menuitemcheckbox][aria-checked=true]", text: label
      assert_equal [label], page.evaluate_script("window.tracked")
    end
  end
end

# A caller's own controller and action on the menu run beside the menu's.
class DropdownMenuWrapperDataSystemTest < BrowserTestCase
  %w[nested flat].each do |spelling|
    define_method(:"test_#{spelling}_data_runs_the_callers_action_and_the_menu_still_works") do
      visit_scenario("dropdown_menu_data/#{spelling}")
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
