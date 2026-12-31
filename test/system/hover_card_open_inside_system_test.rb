# frozen_string_literal: true

require "system_test_helper"
load_component "calendar", "calendar_component.rb.tt"
load_component "date_picker", "date_picker_component.rb.tt"
load_component "dropdown_menu", "dropdown_menu_component.rb.tt"
load_component "hover_card", "hover_card_component.rb.tt"
load_component "popover", "popover_component.rb.tt"
load_component "timepicker", "timepicker_component.rb.tt"

{
  popover: ->(view) {
    UI::PopoverComponent.new(label: "Note").render_in(view) do |c|
      c.with_trigger { "Open" }
      "Write a note"
    end
  },
  menu: ->(view) {
    UI::DropdownMenuComponent.new.render_in(view) do |c|
      c.with_trigger { "Open" }
      c.with_item { "Edit" }
      nil
    end
  },
  date_picker: ->(view) { UI::DatePickerComponent.new(name: "day", label: "Day").render_in(view) },
  timepicker: ->(view) { UI::TimepickerComponent.new(name: "time", label: "Time").render_in(view) }
}.each do |name, inner|
  BrowserHarness.scenario("hover_card_open_inside/#{name}", controllers: %w[floating menu submenu date-picker calendar timepicker],
    modules: %w[overlays/top_layer keyboard/keyboard_nav]) do
    view = ActionController::Base.new.view_context
    card = UI::HoverCardComponent.new(id: "card").render_in(view) do |c|
      c.with_trigger { view.link_to("Kim", "#kim") }
      view.tag.p("About Kim") + inner.call(view)
    end
    card + view.tag.button("elsewhere", type: "button")
  end
end

# A card that closes takes what is open in it off the page. The card is hidden by a class,
# and this page has no stylesheet, so these read data-state.
class HoverCardOpenInsideSystemTest < BrowserTestCase
  %w[popover menu date_picker timepicker].each do |name|
    define_method("test_the_mouse_leaving_closes_the_card_once_the_#{name}_in_it_has_closed") do
      open_with_the_mouse(name)
      leave_with_the_mouse

      assert_card "open"
      assert_expanded
      find_button("elsewhere").click

      assert_not_expanded
      assert_card "closed"
    end
  end

  # Escape gives focus to a control in the card, so the card stays until focus leaves.
  %w[popover menu date_picker timepicker].each do |name|
    define_method("test_after_escape_in_the_#{name}_a_click_elsewhere_closes_the_card") do
      close_with_escape(name)
      find_button("elsewhere").click

      assert_card "closed"
    end
  end

  def test_after_escape_in_the_popover_tabbing_away_closes_the_card
    close_with_escape("popover")
    press :Tab

    assert_card "closed"
  end

  def test_a_click_on_the_cards_text_leaves_it_open_under_the_mouse
    open_with_the_mouse("popover")
    find("#card p").click

    assert_not_expanded
    sleep 0.3 # longer than the delay before a card the mouse left closes

    assert_card "open"
    find_button("elsewhere").hover

    assert_card "closed"
  end

  def test_escape_with_focus_on_nothing_closes_the_date_picker_and_then_the_card
    open_with_the_mouse("date_picker")
    page.execute_script("document.activeElement.blur()")
    press :Escape

    assert_not_expanded
    assert_card "open"
    page.execute_script("document.activeElement.blur()")
    press :Escape

    assert_card "closed"
  end

  private

  def open_with_the_mouse(name)
    visit_scenario("hover_card_open_inside/#{name}")
    find_link("Kim").hover

    assert_card "open"
    find("#card button[aria-expanded=false]").click

    assert_expanded
  end

  def leave_with_the_mouse
    find_button("elsewhere").hover
    sleep 0.3 # longer than the delay before a card the mouse left closes
  end

  def close_with_escape(name)
    open_with_the_mouse(name)
    leave_with_the_mouse
    press :Escape

    assert_not_expanded
    sleep 0.3 # as above

    assert_card "open"
  end

  def assert_card(state) = assert_selector("[data-controller=floating][data-state=#{state}]")

  def assert_expanded = assert_selector("#card button[aria-expanded=true]")

  def assert_not_expanded = assert_no_selector("#card button[aria-expanded=true]")
end
