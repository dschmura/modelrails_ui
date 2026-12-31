# frozen_string_literal: true

require "system_test_helper"
load_component "calendar", "calendar_component.rb.tt"
load_component "context_menu", "context_menu_component.rb.tt"
load_component "date_picker", "date_picker_component.rb.tt"
load_component "dropdown_menu", "dropdown_menu_component.rb.tt"
load_component "hover_card", "hover_card_component.rb.tt"
load_component "navigation_menu", "navigation_menu_component.rb.tt"
load_component "popover", "popover_component.rb.tt"

# Layers inside layers, each with a button of its own beside the next one. Then layers side by side.
module EscapeOrder
  NESTINGS = [
    %w[dialog menu], %w[dialog popover menu], %w[dialog popover popover menu], %w[dialog popover date],
    %w[dialog card popover], %w[dialog card menu], %w[popover card menu], %w[card popover menu],
    %w[flyout menu], %w[flyout popover menu]
  ].freeze

  # A right-click opens an area's menu, and closes nothing else.
  SIDE_BY_SIDE = [%w[area area], %w[popover area], %w[menu area]].freeze

  BUILD = {
    "dialog" => ->(view, id, inside) { view.tag.dialog(inside, id: id) },
    "flyout" => ->(view, id, inside) {
      UI::NavigationMenuComponent.new.render_in(view) { |nav| nav.with_item(label: "Open #{id}") { view.tag.div(inside, id: id) } }
    },
    "popover" => ->(view, id, inside) {
      UI::PopoverComponent.new(label: "Panel", id: id).render_in(view) do |c|
        c.with_trigger { "Open #{id}" }
        inside
      end
    },
    "card" => ->(view, id, inside) {
      UI::HoverCardComponent.new(id: id).render_in(view) do |c|
        c.with_trigger { view.link_to("Open #{id}", "#card") }
        inside
      end
    },
    "menu" => ->(view, id, _inside) {
      UI::DropdownMenuComponent.new.render_in(view) do |c|
        c.with_trigger { "Open #{id}" }
        c.with_item { "Beside #{id}" }
        nil
      end
    },
    "area" => ->(view, id, _inside) {
      UI::ContextMenuComponent.new.render_in(view) do |c|
        c.with_trigger { "Open #{id}" }
        c.with_item { "Beside #{id}" }
        nil
      end
    },
    "date" => ->(view, id, _inside) { UI::DatePickerComponent.new(id: id, name: "day", label: "Day").render_in(view) }
  }.freeze

  def self.ids(nesting) = nesting.each_with_index.map { |kind, depth| "#{kind}#{depth}" }

  NESTINGS.each do |nesting|
    BrowserHarness.scenario("escape_order/#{nesting.join("_")}",
      controllers: %w[floating menu submenu navigation-menu date-picker calendar], modules: %w[overlays/top_layer keyboard/keyboard_nav]) do
      view = ActionController::Base.new.view_context
      nesting.zip(ids(nesting)).reverse.inject("".html_safe) do |inside, (kind, id)|
        BUILD.fetch(kind).call(view, id, inside + view.tag.button("Beside #{id}", type: "button"))
      end
    end
  end

  SIDE_BY_SIDE.each do |kinds|
    BrowserHarness.scenario("escape_order/beside_#{kinds.join("_")}",
      controllers: %w[floating menu], modules: %w[overlays/top_layer keyboard/keyboard_nav]) do
      view = ActionController::Base.new.view_context
      layers = kinds.zip(ids(kinds)).map do |kind, id|
        view.tag.div(BUILD.fetch(kind).call(view, id, "Text"), style: "height: 9rem")
      end
      view.tag.dialog(view.safe_join(layers), id: "dialog")
    end
  end
end

# Whatever is open, and wherever focus is, one Escape closes the topmost layer and nothing else.
class EscapeOrderSystemTest < BrowserTestCase
  EscapeOrder::NESTINGS.each do |nesting|
    ids = EscapeOrder.ids(nesting)
    places = ids[..-2].map { |id| "beside #{id}" } + ["on the last trigger", "on nothing", "where opening left it"]

    places.each do |place|
      define_method("test_#{nesting.join("_around_")}_with_focus_#{place.tr(" ", "_")}") do
        visit_scenario("escape_order/#{nesting.join("_")}")
        ids.each { |id| open_layer(id) }
        put_focus(place, ids.last)

        assert_escape_closes_from_the_last(ids)
      end
    end
  end

  # The one opened last has focus, so it closes first.
  EscapeOrder::SIDE_BY_SIDE.each do |kinds|
    define_method("test_#{kinds.join("_beside_")}") do
      ids = EscapeOrder.ids(kinds)
      visit_scenario("escape_order/beside_#{kinds.join("_")}")
      open_layer("dialog")
      ids.each { |id| open_layer(id) }

      assert_escape_closes_from_the_last(["dialog", *ids])
    end
  end

  private

  def assert_escape_closes_from_the_last(ids)
    assert_equal ids, open_layers(ids)
    (ids.length - 1).downto(0) do |left|
      press(:Escape)

      assert_equal ids.first(left), open_layers(ids)
    end
  end

  def open_layer(id)
    case id
    when /dialog/ then find("##{id}", visible: :all).execute_script("this.showModal()")
    when /card/
      find_link("Open #{id}").hover

      assert_selector "[data-state=open] > ##{id}"
    when /date/ then find("##{id}-trigger").click
    when /area/ then find("[data-menu-target=trigger]", text: "Open #{id}").right_click
    else find_button("Open #{id}").click
    end
  end

  # As a right-click does, which moves focus and closes nothing. The mouse itself stays, to hold a hover card open.
  def put_focus(place, last)
    case place
    when "on nothing" then page.execute_script("document.activeElement.blur()")
    when "on the last trigger" then move_focus_to(last.start_with?("date") ? find("##{last}-trigger") : find_button("Open #{last}"))
    when /beside (.+)/ then move_focus_to(find_button("Beside #{$1}"))
    end
  end

  def move_focus_to(element)
    element.execute_script("document.dispatchEvent(new MouseEvent('mousedown')); this.focus()")
  end

  # Two frames on, whatever the key closed has closed.
  def open_layers(ids)
    page.evaluate_async_script("requestAnimationFrame(() => requestAnimationFrame(arguments[0]))")
    ids.select { |id| page.evaluate_script(<<~JS) }
      (() => {
        const id = #{id.to_json}
        if (id.startsWith("date")) return document.getElementById(`${id}-popover`).dataset.open === "true"

        const element = document.getElementById(id)
        if (id.startsWith("dialog")) return element.open
        if (id.startsWith("card")) return element.closest("[data-state]").dataset.state === "open"
        if (id.startsWith("flyout")) return !element.closest("[data-navigation-menu-target=content]").hidden
        if (id.startsWith("popover")) return !element.hidden

        return [...document.querySelectorAll("[role=menu]")].some((menu) => !menu.hidden && menu.textContent.includes(id))
      })()
    JS
  end
end
