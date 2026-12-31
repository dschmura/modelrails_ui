# frozen_string_literal: true

require "system_test_helper"
load_component "autocomplete", "autocomplete_component.rb.tt"
load_component "combobox", "combobox_component.rb.tt"
load_component "command", "command_component.rb.tt"
load_component "dropdown_menu", "dropdown_menu_component.rb.tt"
load_component "input", "input_component.rb.tt"
load_component "label", "label_component.rb.tt"

cities = (1..12).map { |number| "City #{number}" }
{
  "combobox" => [%w[combobox], ->(view) {
    UI::ComboboxComponent.new(name: "city", label: "City", options: cities.map { |city| {value: city, label: city} }).render_in(view)
  }],
  "autocomplete" => [%w[autocomplete], ->(view) { UI::AutocompleteComponent.new(name: "city", label: "City", options: cities).render_in(view) }],
  "command" => [%w[command], ->(view) {
    UI::CommandComponent.new.render_in(view) do |palette|
      palette.with_trigger { "Open" }
      view.safe_join(cities.map { |city| view.tag.button(city, type: "button", data: {command_value: city}) })
    end
  }],
  "dropdown_menu" => [%w[menu], ->(view) {
    UI::DropdownMenuComponent.new.render_in(view) do |menu|
      menu.with_trigger { "Open" }
      cities.each { |city| menu.with_item { city } }
      nil
    end
  }]
}.each do |name, (controllers, component)|
  BrowserHarness.scenario("scrolling_list/#{name}", controllers: controllers,
    modules: %w[overlays/top_layer keyboard/keyboard_nav search/command_score]) do
    view = ActionController::Base.new.view_context
    short = "<style>[role=listbox], [role=menu] { max-height: 100px; overflow-y: auto } " \
      "[role=option], [role=menuitem] { display: block }</style>".html_safe
    view.safe_join([short, view.tag.button("Before"), component.call(view), view.tag.button("After")])
  end
end

# Chrome makes a list that scrolls a Tab stop of its own, which leaves the component's keys behind.
class ScrollingListTabSystemTest < BrowserTestCase
  presses = {"tab" => :tab, "shift_tab" => [:shift, :tab]}
  %w[combobox autocomplete command dropdown_menu].each do |name|
    presses.each do |press, keys|
      define_method(:"test_#{press}_never_stops_on_the_list_of_a_#{name}") do
        visit_scenario("scrolling_list/#{name}")
        open_list(name)
        page.active_element.send_keys(keys)

        refute_includes %w[listbox menu], page.evaluate_script("document.activeElement.getAttribute('role')")
      end
    end
  end

  neighbours = [["tab", :tab, "After"], ["shift_tab", [:shift, :tab], "Before"]]
  %w[combobox autocomplete].product(neighbours) do |name, (press, keys, neighbour)|
    define_method(:"test_one_#{press}_leaves_a_#{name}_for_its_neighbour") do
      visit_scenario("scrolling_list/#{name}")
      open_list(name)
      page.active_element.send_keys(keys)

      assert_equal neighbour, page.evaluate_script("document.activeElement.textContent")
    end
  end

  # Firefox makes a list that scrolls a Tab stop even when its options are Tab stops too. Chrome doesn't.
  def test_the_list_of_a_command_takes_itself_out_of_the_tab_order
    visit_scenario("scrolling_list/command")
    open_list("command")

    assert_selector "[role=listbox][tabindex='-1']"
  end

  private

  def open_list(name)
    if name == "autocomplete"
      find("[role=combobox]").send_keys("City")
    elsif name == "combobox"
      find("[role=combobox]").click
    else
      find("[data-action*='click->command#open'], [data-menu-target=trigger]").click
    end

    assert_operator find("[role=listbox], [role=menu]").evaluate_script("this.scrollHeight - this.clientHeight"), :>, 0
  end
end
