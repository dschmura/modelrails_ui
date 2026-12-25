# frozen_string_literal: true

require "system_test_helper"
load_component "command", "command_component.rb.tt"
load_component "context_menu", "context_menu_component.rb.tt"
load_component "dropdown_menu", "dropdown_menu_component.rb.tt"
load_component "tooltip", "tooltip_component.rb.tt"

BrowserHarness.scenario("dropdown_menu_escape/in_a_dialog", controllers: %w[menu submenu floating],
  modules: %w[overlays/top_layer keyboard/keyboard_nav]) do
  view = ActionController::Base.new.view_context
  menu = UI::DropdownMenuComponent.new.render_in(view) do |c|
    c.with_trigger { "Actions" }
    c.with_item { "Edit" }
    c.with_item(submenu: "Share") { |sub| sub.with_item { "Email" } }
    nil
  end
  tooltip = UI::TooltipComponent.new(text: "Two people can edit", id: "tip").render_in(view) { "Shared" }
  view.tag.dialog(menu + tooltip + view.tag.button("Save", type: "button") + view.tag.dialog(view.tag.button("Got it", type: "button"), id: "notice"), id: "outer")
end

BrowserHarness.scenario("dropdown_menu_escape/under_a_palette", controllers: %w[menu command],
  modules: %w[overlays/top_layer keyboard/keyboard_nav search/command_score]) do
  view = ActionController::Base.new.view_context
  menu = UI::DropdownMenuComponent.new.render_in(view) do |c|
    c.with_trigger { "Actions" }
    c.with_item { "Edit" }
    nil
  end
  menu + UI::CommandComponent.new.render_in(view) { |c| c.with_trigger { "Search" } }
end

{
  "disabled" => ->(view) {
    UI::DropdownMenuComponent.new.render_in(view) do |c|
      c.with_trigger { "Actions" }
      c.with_item(disabled: true) { "Edit" }
      nil
    end
  },
  "context_menu" => ->(view) {
    UI::ContextMenuComponent.new.render_in(view) do |c|
      c.with_trigger { "Drawing" }
      c.with_item { "Edit" }
      nil
    end
  }
}.each do |name, menu|
  BrowserHarness.scenario("dropdown_menu_escape/#{name}", controllers: %w[menu submenu],
    modules: %w[overlays/top_layer keyboard/keyboard_nav]) do
    view = ActionController::Base.new.view_context
    view.tag.dialog(menu.call(view), id: "outer")
  end
end

# Two layers side by side, and an overlay the app made itself, which Ctrl+E opens.
BrowserHarness.scenario("dropdown_menu_escape/side_by_side", controllers: %w[menu],
  modules: %w[overlays/top_layer keyboard/keyboard_nav]) do
  view = ActionController::Base.new.view_context
  menus = [
    [UI::DropdownMenuComponent, "Actions", "Edit"], [UI::ContextMenuComponent, "Drawing", "Rotate"], [UI::ContextMenuComponent, "Photo", "Crop"]
  ].map do |component, trigger, item|
    menu = component.new.render_in(view) do |c|
      c.with_trigger { trigger }
      c.with_item { item }
      nil
    end
    view.tag.div(menu, style: "height: 9rem")
  end
  view.safe_join(menus) + <<~HTML.html_safe
    <div id="editor" role="dialog" aria-modal="true" aria-label="Editor" hidden><button type="button">Bold</button></div>
    <script>
      document.addEventListener("keydown", ({ key, ctrlKey, defaultPrevented }) => {
        if (key === "e" && ctrlKey) { editor.hidden = false; editor.firstElementChild.focus() }
        if (key === "Escape" && !defaultPrevented) editor.hidden = true
      })
    </script>
  HTML
end

# One Escape closes one layer, wherever focus is.
class DropdownMenuEscapeSystemTest < BrowserTestCase
  def setup
    super
    visit_scenario("dropdown_menu_escape/in_a_dialog")
    find("#outer", visible: :all).execute_script("this.showModal()")
    find_button("Actions").execute_script("this.focus()")
    press(:Enter)
    find_button("Edit")
  end

  # Focus is on nothing after the focused element is removed or disabled, for one.
  def test_with_focus_on_nothing_it_closes_the_menu_and_then_the_dialog
    focus_on_nothing
    press(:Escape)

    assert_no_button "Edit"
    assert_selector "#outer[open]"
    assert_equal "Actions", focused
    press(:Escape)

    assert_no_selector "#outer[open]", visible: :all
  end

  def test_with_focus_on_nothing_it_closes_the_submenu_first
    press(:Down)
    press(:Right)

    assert_button "Email"
    focus_on_nothing
    press(:Escape)

    assert_no_button "Email"
    assert_button "Edit"
    assert_equal "Share", focused
    press(:Escape)

    assert_no_button "Edit"
    assert_selector "#outer[open]"
  end

  def test_it_closes_a_submenu_the_mouse_opened_and_then_the_menu
    find_button("Share").hover

    assert_button "Email"
    press(:Escape)

    assert_no_button "Email"
    assert_button "Edit"
    assert_equal "Edit", focused
    press(:Escape)

    assert_no_button "Edit"
    assert_selector "#outer[open]"
  end

  # The tooltip under the mouse is on top, and takes the first Escape.
  def test_it_dismisses_a_tooltip_and_then_closes_the_menu
    find("[aria-describedby=tip]").hover
    press(:Escape)

    assert_selector "[aria-describedby=tip][data-dismissed]"
    assert_button "Edit"
    press(:Escape)

    assert_no_button "Edit"
    assert_selector "#outer[open]"
  end

  def test_it_dismisses_a_tooltip_and_then_closes_the_submenu
    press(:Down)
    press(:Right)

    assert_equal "Email", focused
    find("[aria-describedby=tip]").hover
    press(:Escape)

    assert_selector "[aria-describedby=tip][data-dismissed]"
    assert_button "Email"
    press(:Escape)

    assert_no_button "Email"
    assert_button "Edit"
  end

  def test_a_dialog_on_top_closes_first
    find("#notice", visible: :all).execute_script("this.showModal()")

    assert_button "Got it"
    focus_on_nothing
    press(:Escape)

    assert_no_selector "#notice[open]", visible: :all
    assert_button "Edit"
  end

  # A right-click moves focus and leaves the menu open.
  def test_with_focus_beside_the_menu_it_closes_the_menu_and_then_the_dialog
    find_button("Save").right_click

    assert_equal "Save", focused
    assert_it_closes_the_menu_and_then_the_dialog
  end

  def test_a_command_palette_on_top_closes_first
    visit_scenario("dropdown_menu_escape/under_a_palette")
    click_button "Actions"
    press([:control, "k"])

    assert_selector "input[role=combobox]"
    press(:Escape)

    assert_no_selector "input[role=combobox]"
    assert_button "Edit"
  end

  # A left click on the area gives it focus and leaves the menu open.
  def test_with_focus_on_a_context_menus_area_it_closes_the_menu_and_then_the_dialog
    show_the_dialog("context_menu")
    area = find("[data-menu-target=trigger]")
    area.right_click

    assert_button "Edit"
    area.click(x: 2, y: 2)

    assert_equal "Drawing", focused
    assert_it_closes_the_menu_and_then_the_dialog
  end

  # No item can take focus, so the button keeps it.
  def test_with_every_item_disabled_it_closes_the_menu_and_then_the_dialog
    show_the_dialog("disabled")
    find_button("Actions").execute_script("this.focus()")
    press(:Enter)

    assert_equal "Actions", focused
    assert_it_closes_the_menu_and_then_the_dialog
  end

  def test_with_every_item_disabled_and_focus_on_the_menu_it_closes_only_the_menu
    show_the_dialog("disabled")
    click_button "Actions"
    find("[role=menu]").execute_script("this.focus()")

    assert_it_closes_the_menu_and_then_the_dialog
  end

  def test_of_two_context_menus_the_one_with_focus_closes_first
    visit_scenario("dropdown_menu_escape/side_by_side")
    area("Drawing").right_click

    assert_button "Rotate"
    area("Photo").right_click

    assert_equal "Crop", focused
    assert_they_close_in_order "Crop" => "Photo", "Rotate" => "Drawing"
  end

  def test_a_context_menu_opened_beside_an_open_dropdown_closes_first
    visit_scenario("dropdown_menu_escape/side_by_side")
    click_button "Actions"

    assert_button "Edit"
    area("Drawing").right_click

    assert_equal "Rotate", focused
    assert_they_close_in_order "Rotate" => "Drawing", "Edit" => "Actions"
  end

  def test_an_overlay_of_the_apps_own_opened_over_the_menu_closes_first
    visit_scenario("dropdown_menu_escape/side_by_side")
    click_button "Actions"
    press([:control, "e"])

    assert_equal "Bold", focused
    press(:Escape)

    assert_no_selector "#editor"
    assert_button "Edit"
    press(:Escape)

    assert_no_button "Edit"
  end

  private

  def area(name) = find("[data-menu-target=trigger]", text: name)

  # Each item goes with its menu, and focus goes to that menu's own button or area.
  def assert_they_close_in_order(menus)
    until menus.empty?
      (item, trigger), *rest = *menus
      press(:Escape)

      assert_no_button item
      assert_equal trigger, focused
      rest.each { |left, _| assert_button left }
      menus = rest.to_h
    end
  end

  def show_the_dialog(name)
    visit_scenario("dropdown_menu_escape/#{name}")
    find("#outer", visible: :all).execute_script("this.showModal()")
  end

  def assert_it_closes_the_menu_and_then_the_dialog
    assert_selector "[role=menu]"
    press(:Escape)

    assert_no_selector "[role=menu]"
    assert_selector "#outer[open]"
    press(:Escape)

    assert_no_selector "#outer[open]", visible: :all
  end

  def focused = page.evaluate_script("document.activeElement.textContent.trim()")

  def focus_on_nothing = page.execute_script("document.activeElement.blur()")
end
