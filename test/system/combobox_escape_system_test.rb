# frozen_string_literal: true

require "system_test_helper"
load_component "combobox", "combobox_component.rb.tt"
load_component "navigation_menu", "navigation_menu_component.rb.tt"
load_component "popover", "popover_component.rb.tt"
load_component "tooltip", "tooltip_component.rb.tt"

{
  "dialog" => ->(view, combobox) { view.tag.dialog(combobox, id: "outer") },
  "popover" => ->(view, combobox) {
    UI::PopoverComponent.new(label: "Filters", id: "outer").render_in(view) do |c|
      c.with_trigger { "Open" }
      combobox
    end
  },
  "flyout" => ->(view, combobox) {
    UI::NavigationMenuComponent.new.render_in(view) { |nav| nav.with_item(label: "Open") { view.tag.div(combobox, id: "outer") } }
  },
  "tooltip" => ->(view, combobox) { UI::TooltipComponent.new(text: "Where you live", id: "tip").render_in(view) { combobox } }
}.each do |name, around|
  BrowserHarness.scenario("combobox_escape/#{name}", controllers: %w[combobox floating navigation-menu],
    modules: %w[overlays/top_layer keyboard/keyboard_nav]) do
    view = ActionController::Base.new.view_context
    options = [{value: "ca", label: "Canada"}, {value: "mx", label: "Mexico"}]
    around.call(view, UI::ComboboxComponent.new(name: "country", label: "Country", options: options, value: "ca").render_in(view))
  end
end

# One Escape closes one layer: the list, then what the combobox is in.
class ComboboxEscapeSystemTest < BrowserTestCase
  def test_it_closes_the_list_and_then_the_dialog
    visit_scenario("combobox_escape/dialog")
    find("#outer", visible: :all).execute_script("this.showModal()")

    assert_it_closes_the_list_and_then_what_is_around_it
  end

  %w[popover flyout].each do |name|
    define_method("test_it_closes_the_list_and_then_the_#{name}") do
      visit_scenario("combobox_escape/#{name}")
      find_button("Open").execute_script("this.focus()")
      press :Enter

      assert_it_closes_the_list_and_then_what_is_around_it
    end
  end

  def test_it_dismisses_a_tooltip_and_then_closes_the_list
    visit_scenario("combobox_escape/tooltip")
    input.click

    assert_selector "[role=listbox]"
    press :Escape

    assert_selector "[data-dismissed]"
    assert_selector "[role=listbox]"
    press :Escape

    assert_no_selector "[role=listbox]"
  end

  def test_typing_after_a_choice_opens_the_list_and_escape_puts_the_choice_back
    visit_scenario("combobox_escape/dialog")
    find("#outer", visible: :all).execute_script("this.showModal()")
    input.execute_script("this.focus()")
    press :Down
    press :Enter

    assert_no_selector "[role=listbox]"
    input.send_keys("Mex")

    assert_selector "[data-combobox-target=panel]"
    press :Escape

    assert_no_selector "[data-combobox-target=panel]"
    assert_equal "Canada", input.value
    assert_selector "#outer"
  end

  private

  def assert_it_closes_the_list_and_then_what_is_around_it
    input.execute_script("this.focus()")
    press :Down

    assert_selector "[role=listbox]"
    press :Escape

    assert_no_selector "[role=listbox]"
    assert_selector "#outer"
    assert_equal "Canada", input.value
    assert input.evaluate_script("document.activeElement === this")
    press :Escape

    assert_no_selector "#outer"
  end

  def input = find("[role=combobox]")
end
