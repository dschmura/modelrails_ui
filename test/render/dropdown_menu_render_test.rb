# frozen_string_literal: true

require "render_test_helper"
require "securerandom"
load_component "dropdown_menu", "dropdown_menu_component.rb.tt"

# STRUCTURE-only render specs. The `menu` controller's BEHAVIOR (open/close, roving
# tabindex, type-ahead, Escape/Tab/outside-click dismissal + focus restoration) is
# proven by the app 0b browser spec (spec/system/ui/dropdown_menu_component_spec.rb) —
# the render harness cannot exercise JS, so here we assert the static scaffolding the
# controller drives.
class DropdownMenuRenderTest < ViewComponent::TestCase
  def render_menu(**opts)
    render_inline(UI::DropdownMenuComponent.new(**opts)) do |c|
      c.with_trigger { "Actions" }
      c.with_item { "Edit" }
      c.with_item(disabled: true) { "Archive" }
      c.with_item(separator: true)
      c.with_item(href: "/x") { "Open in new tab" }
    end
  end

  def test_wrapper_wires_the_menu_controller_and_outside_click
    render_menu(id: "m1")

    assert_selector "div[data-controller='menu']" \
                    "[data-action~='click@document->menu#closeOnClickOutside']" \
                    "[style*='anchor-name: --m1']", visible: :all
  end

  def test_trigger_is_a_real_button_with_menu_aria
    render_menu(id: "m2")

    assert_selector "button[type='button'][id='m2-trigger'][aria-haspopup='menu']" \
                    "[aria-expanded='false'][aria-controls='m2'][data-menu-target='trigger']" \
                    "[data-action~='click->menu#toggle'][data-action~='keydown->menu#triggerKeydown']",
      text: "Actions", visible: :all
  end

  def test_menu_panel_is_labelled_by_the_trigger_and_hidden
    render_menu(id: "m3")

    assert_selector "div#m3[role='menu'][aria-labelledby='m3-trigger'][tabindex='-1'][hidden]" \
                    "[data-menu-target='menu'][data-action~='keydown->menu#navigate']" \
                    "[style*='position-anchor: --m3']", visible: :all
  end

  def test_items_are_menuitems_with_roving_tabindex_and_activate_action
    render_menu

    assert_selector "button[role='menuitem'][type='button'][tabindex='-1']" \
                    "[data-menu-target='item'][data-action~='click->menu#activate']",
      text: "Edit", visible: :all
  end

  def test_every_item_is_at_least_44px_high
    render_inline(UI::DropdownMenuComponent.new) do |c|
      c.with_trigger { "Actions" }
      c.with_item { "Edit" }
      c.with_item(href: "/x") { "Open" }
      c.with_item(submenu: "Share") { |sub| sub.with_item { "Email" } }
    end

    assert_selector "[role=menuitem].min-h-input", count: 4, visible: :all
  end

  def test_disabled_item_is_aria_disabled
    render_menu

    assert_selector "[role='menuitem'][aria-disabled='true']", text: "Archive", visible: :all
  end

  def test_separator_item_renders_a_separator_role
    render_menu

    assert_selector "div[role='separator']", visible: :all
  end

  def test_href_item_renders_an_anchor_menuitem
    render_menu

    assert_selector "a[role='menuitem'][href='/x'][data-menu-target='item']",
      text: "Open in new tab", visible: :all
  end

  def test_icon_only_trigger_takes_an_aria_label
    render_inline(UI::DropdownMenuComponent.new(aria_label: "Row actions")) do |c|
      c.with_trigger { "⋮" }
      c.with_item { "Edit" }
    end

    assert_selector "button[aria-haspopup='menu'][aria-label='Row actions']", visible: :all
  end

  def test_requires_a_trigger_slot
    error = assert_raises(ArgumentError) do
      render_inline(UI::DropdownMenuComponent.new) { |c| c.with_item { "Edit" } }
    end
    assert_match(/with_trigger/, error.message)
  end

  def test_fail_loud_on_unknown_side
    assert_raises(ArgumentError) { UI::DropdownMenuComponent.new(side: :diagonal) }
  end

  def test_fail_loud_on_unknown_align
    assert_raises(ArgumentError) { UI::DropdownMenuComponent.new(align: :middle) }
  end

  def test_item_merges_caller_data_without_clobbering_wiring
    render_inline(UI::DropdownMenuComponent.new) do |c|
      c.with_trigger { "Actions" }
      c.with_item(data: {turbo_frame: "modal"}) { "Edit" }
    end

    assert_selector "button[role='menuitem'][data-menu-target='item']" \
                    "[data-action~='click->menu#activate'][data-turbo-frame='modal']",
      text: "Edit", visible: :all
  end

  def test_item_cannot_override_reserved_aria_wiring
    render_inline(UI::DropdownMenuComponent.new) do |c|
      c.with_trigger { "Actions" }
      c.with_item(role: "option", tabindex: "0") { "Edit" }
    end

    assert_selector "[role='menuitem'][tabindex='-1']", text: "Edit", visible: :all
    assert_no_selector "[role='option']", visible: :all
  end

  def test_a_submenu_item_adds_the_callers_data_to_its_wiring
    render_inline(UI::DropdownMenuComponent.new) do |c|
      c.with_trigger { "Actions" }
      c.with_item(submenu: "Share") do |sub|
        sub.with_item(data: {turbo_frame: "modal", action: "click->share#track", submenu_target: "panel"}) { "Email" }
        sub.with_item("data-action": "click->share#track", href: "/copy") { "Copy link" }
      end
    end

    assert_selector "[data-submenu-target='item'][data-action='click->submenu#activate click->share#track']",
      count: 2, visible: :all
    assert_selector "button[data-submenu-target='item'][data-turbo-frame='modal']", text: "Email", visible: :all
  end

  def test_a_submenu_action_the_caller_repeats_is_wired_once
    render_inline(UI::DropdownMenuComponent.new) do |c|
      c.with_trigger { "Actions" }
      c.with_item(submenu: "Share", data: {action: "click->submenu#toggle"}) do |sub|
        sub.with_item(data: {action: "click->submenu#activate click->share#track"}) { "Email" }
      end
    end

    assert_selector "[data-action='click->submenu#activate click->share#track']", text: "Email", visible: :all
    assert_equal 1, page.find("[data-submenu-target='trigger']", visible: :all)["data-action"].scan("click->submenu#toggle").size
  end

  def test_a_submenus_button_adds_the_callers_data_to_its_wiring
    render_inline(UI::DropdownMenuComponent.new) do |c|
      c.with_trigger { "Actions" }
      c.with_item(submenu: "Share", data: {testid: "share", action: "click->share#track"}) { |sub| sub.with_item { "Email" } }
    end

    assert_selector "[data-testid='share'][data-menu-target='item'][data-submenu-target='trigger']" \
                    "[data-action~='click->submenu#toggle'][data-action$=' click->share#track']", visible: :all
  end

  # The panel gets the room beside its button. At least half the window, so it flips to the side with more.
  def test_a_long_menu_and_submenu_stay_in_the_window_and_scroll
    render_inline(UI::DropdownMenuComponent.new) do |c|
      c.with_trigger { "Actions" }
      c.with_item(submenu: "Share") { |sub| sub.with_item { "Email" } }
    end
    fitted = %w[max-h-[calc(50dvh-1.75rem)] supports-[position-area:bottom]:max-h-[max(100%-0.25rem,50dvh-anchor-size(height)/2-0.25rem)] overflow-y-auto overscroll-contain]
    panels = page.all("[role=menu]", visible: :all).map { |panel| panel[:class].split }

    assert_equal 2, panels.size
    panels.each { |classes| assert_empty fitted - classes }
  end

  def test_a_submenu_opens_upwards_when_there_is_more_room
    render_inline(UI::DropdownMenuComponent.new) do |c|
      c.with_trigger { "Actions" }
      c.with_item(submenu: "Share") { |sub| sub.with_item { "Email" } }
    end

    assert_includes page.find("[data-submenu-target=panel]", visible: :all)[:class],
      "[position-try-fallbacks:flip-inline,flip-block,flip-block_flip-inline]"
  end

  # Beside its item, the menu around it would clip it.
  def test_without_anchor_positioning_a_submenu_opens_under_its_item
    render_inline(UI::DropdownMenuComponent.new) do |c|
      c.with_trigger { "Actions" }
      c.with_item(submenu: "Share") { |sub| sub.with_item { "Email" } }
    end
    classes = page.find("[data-submenu-target=panel]", visible: :all)[:class].split

    assert_equal %w[max-h-none min-w-0 static], classes.filter_map { |name| name[/\Anot-supports-\[position-area:bottom\]:(.+)/, 1] }.sort
  end

  def test_component_data_and_style_do_not_clobber_wiring
    render_inline(UI::DropdownMenuComponent.new(id: "m9", data: {turbo_frame: "x"}, style: "color: red")) do |c|
      c.with_trigger { "Actions" }
      c.with_item { "Edit" }
    end

    assert_selector "div[data-controller='menu']" \
                    "[data-action~='click@document->menu#closeOnClickOutside']" \
                    "[data-turbo-frame='x']" \
                    "[style*='anchor-name: --m9'][style*='color: red']", visible: :all
  end

  # `trigger_class:` used to REPLACE the trigger's classes, so a caller styling the
  # trigger silently deleted its focus indicator and target-size floor — on the element
  # whose own docstring promises "a real <button> trigger". Every other class input in
  # this component merges via cn(); the trigger was the exception, on the one element
  # carrying an ARIA contract.
  def test_trigger_keeps_its_accessibility_floor_when_restyled
    render_inline(UI::DropdownMenuComponent.new(trigger_class: "text-sm text-text-muted")) do |c|
      c.with_trigger { "Open" }
      c.with_item { "Edit" }
    end

    assert_selector "button[data-menu-target='trigger'].focus-ring", visible: :all
  end

  def test_trigger_still_applies_the_callers_classes
    render_inline(UI::DropdownMenuComponent.new(trigger_class: "text-sm text-text-muted")) do |c|
      c.with_trigger { "Open" }
      c.with_item { "Edit" }
    end

    assert_selector "button.text-sm.text-text-muted", visible: :all
  end

  def test_default_trigger_is_unchanged
    render_inline(UI::DropdownMenuComponent.new) do |c|
      c.with_trigger { "Open" }
      c.with_item { "Edit" }
    end

    assert_selector "button.btn-secondary", visible: :all
  end
end
