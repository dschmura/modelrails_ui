# frozen_string_literal: true

require "system_test_helper"
load_component "dropdown_menu", "dropdown_menu_component.rb.tt"
load_component "context_menu", "context_menu_component.rb.tt"
load_component "menubar", "menubar_menu_component.rb.tt"
load_component "menubar", "menubar_component.rb.tt"

groups = {"with_id" => {id: "x"}, "without_id" => {}}

{
  "dropdown_menu" => ->(view, id) {
    UI::DropdownMenuComponent.new(**id).render_in(view) { |c|
      c.with_trigger { "Menu" }
      c.with_item { "One" }
    }
  },
  "context_menu" => ->(view, id) {
    UI::ContextMenuComponent.new(**id).render_in(view) { |c|
      c.with_trigger { "Region" }
      c.with_item { "One" }
    }
  },
  "menubar" => ->(view, id) {
    UI::MenubarComponent.new(label: "Main").render_in(view) { |c| c.with_menu(label: "File", **id) { |m| m.with_item { "One" } } }
  }
}.each do |name, render|
  # Without an id the menu gets a new one on every render, so a refresh replaces it.
  groups.each do |group, id|
    BrowserHarness.refreshing_scenario("menu_turbo/#{name}/#{group}", controllers: %w[menu menubar],
      modules: %w[overlays/top_layer keyboard/keyboard_nav]) do
      view = ActionController::Base.new.view_context
      view.safe_join([render.call(view, id), view.tag.button("Elsewhere", type: "button")])
    end
  end
end

# What Turbo does to a page with an open menu.
class MenuTurboSystemTest < BrowserTestCase
  guards = ["", "/guarded"]
  pages = %w[with_id without_id].product(guards).map(&:join)

  %w[dropdown_menu context_menu menubar].each do |name|
    define_method(:"test_one_click_opens_a_#{name}_that_a_refresh_closed") do
      pages.each do |page_name|
        visit_scenario("menu_turbo/#{name}/#{page_name}")
        open_menu(name)

        assert_open
        refresh_page
        open_menu(name) if has_no_selector?("[role=menu]", wait: 0)

        assert_open
        assert_no_stimulus_errors
      end
    end

    define_method(:"test_a_#{name}_the_host_keeps_open_through_a_refresh_can_be_closed") do
      [-> { press(:Escape) }, -> { click_button "Elsewhere" }].product(guards).each do |close, guard|
        visit_scenario("menu_turbo/#{name}/with_id#{guard}")
        open_menu(name)
        keep_only_the_panel
        refresh_page

        assert_open
        close.call

        assert_closed
      end
    end

    define_method(:"test_a_#{name}_is_closed_when_the_back_button_returns_to_it") do
      visit_scenario("menu_turbo/#{name}/with_id")
      open_menu(name)
      leave_and_come_back

      assert_closed
      open_menu(name)

      assert_open
    end
  end

  private

  def open_menu(name)
    trigger = find("[aria-haspopup]")
    (name == "context_menu") ? trigger.right_click : trigger.click
  end

  def assert_open
    assert_selector "[aria-haspopup][aria-expanded=true]"
    assert_selector "[role=menu]", text: "One"
  end

  def assert_closed
    assert_selector "[aria-haspopup][aria-expanded=false]"
    assert_no_selector "[role=menu]"
  end

  # A host's guard may keep the panel as it is, and nothing around it.
  def keep_only_the_panel
    page.execute_script(<<~JS)
      document.addEventListener("turbo:before-morph-element", (event) => {
        if (event.target.matches("[role=menu]")) event.preventDefault()
      })
      document.addEventListener("turbo:before-morph-attribute", (event) => event.stopImmediatePropagation(), true)
    JS
  end
end
