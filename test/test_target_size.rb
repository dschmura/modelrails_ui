# frozen_string_literal: true

require "test_helper"

# Structural guard for the WCAG 2.5.5 (Level AAA target-size, 44px) batch.
#
# These assertions read the component TEMPLATES as text (the structural lane,
# like test_shared_modal_template.rb) and pin the target-size fixes so a future
# edit that reintroduces a sub-44px control — or the Tailwind-4 `scale-95`
# rest-state regression on the modal panels — fails here without needing a full
# browser render.
class TestTargetSize < Minitest::Test
  TEMPLATES = File.expand_path(
    "../lib/generators/modelrails_ui/add/templates", __dir__
  )

  def template(rel)
    File.read(File.join(TEMPLATES, rel))
  end

  def test_tabs_trigger_meets_target_size
    assert_includes template("tabs/tabs_component.rb.tt"), "min-h-input",
      "tabs TRIGGER must carry min-h-input"
  end

  def test_modal_panels_drop_scale_95_rest_class
    # TW4 compiles scale-95 to the standalone `scale:` property, which composes
    # with (not overrides) the controller's inline transform → open panels rest
    # at 95%. The rest class must be gone from both panel constants.
    refute_includes template("dialog/dialog_component.rb.tt"), "scale-95",
      "dialog PANEL must not carry scale-95"
    refute_includes template("gallery/gallery_component.rb.tt"), "scale-95",
      "gallery PANEL_CLS must not carry scale-95"
  end

  def test_context_menu_trigger_has_button_role
    # aria-haspopup/aria-expanded on a role-less div is an axe critical.
    assert_includes template("context_menu/context_menu_component.rb.tt"), 'role: "button"'
  end

  def test_context_menu_trigger_honors_button_activation
    # role="button" is a name-role-value PROMISE — the trigger must open on
    # Enter/Space, not only Shift+F10 (2026-07 review). triggerKeydown wires
    # Enter/Space/ArrowDown.
    assert_includes template("context_menu/context_menu_component.rb.tt"),
      "keydown->menu#triggerKeydown",
      "context_menu trigger must wire triggerKeydown so role=button is truthful"
  end

  def test_range_is_a_44px_hit_box_with_a_slim_track
    src = template("range/range_component.rb.tt")

    assert_includes src, "h-11", "range must have a 44px interaction box (2.5.5)"
    assert_includes src, "bg-transparent", "range box must be transparent so the visible track stays slim"
    assert_includes src, "[&::-webkit-slider-runnable-track]:h-2",
      "range must paint a slim track on the runnable-track pseudo, not inflate the box"
    refute_includes src, "h-2 accent-interactive",
      "range must not put the slim height on the input itself (fails target size)"
  end

  def test_sidebar_toggle_is_44px
    assert_includes template("sidebar/sidebar_component.rb.tt"), "size-11",
      "sidebar TOGGLE_CLS must be size-11"
  end

  def test_combobox_sizes_all_meet_target
    src = template("combobox/combobox_component.rb.tt")

    refute_match(/h-8\b/, src, "combobox SIZES must not keep h-8")
    refute_match(/h-9\b/, src, "combobox SIZES must not keep h-9")
    refute_match(/h-10\b/, src, "combobox SIZES must not keep h-10")
    assert_includes src, "h-11", "combobox SIZES must be h-11"
  end

  def test_checkbox_and_radio_labels_are_tappable
    checkbox = template("checkbox/checkbox_component.rb.tt")

    refute_includes checkbox, "leading-none", "checkbox label must drop leading-none"
    assert_includes checkbox, "min-h-input", "checkbox label must carry min-h-input"
    assert_includes template("radio_group/radio_group_component.rb.tt"), "min-h-input",
      "radio_group label must carry min-h-input"
  end

  def test_breadcrumb_and_tooltip_targets
    assert_includes template("breadcrumb/breadcrumb_component.rb.tt"), "min-h-input"
    assert_includes template("tooltip/tooltip_component.rb.tt"), "min-h-input"
  end

  def test_navigation_and_mega_menu_row_height
    nav = template("navigation_menu/navigation_menu_component.rb.tt")

    refute_includes nav, "h-9", "navigation_menu TRIGGER/LINK must be bumped off h-9"
    assert_includes nav, "h-11"
    assert_includes template("mega_menu/mega_menu_component.rb.tt"), "h-11"
  end

  # An app that changes --form-input-height moves every control. A mega_menu link is not a control.
  def test_control_heights_use_the_named_setting
    fixed = Dir["#{TEMPLATES}/**/*.tt"].select { |path| File.read(path).match?(/\bmin-h-11\b/) }

    assert_equal ["mega_menu_component.rb.tt"], fixed.map { |path| File.basename(path) }
  end

  def test_links_in_the_table_examples_are_44px_high
    examples = Dir[File.expand_path("../lib/generators/modelrails_ui/lookbook/templates/previews/ui/table_component_preview/*.erb", __dir__)]
    links = examples.flat_map { |path| File.read(path).scan(/<a [^>]*>/) }

    refute_empty links
    assert_empty(links.reject { |link| link.include?("min-h-input") })
  end

  def test_input_otp_cells_are_44px_wide
    src = template("input_otp/input_otp_component.rb.tt")

    assert_includes src, "w-11", "input_otp CELL_CLS must be w-11"
    refute_includes src, "w-10", "input_otp CELL_CLS must not keep w-10"
  end

  def test_resizable_handle_owns_a_real_strip
    src = template("resizable/resizable_component.rb.tt")

    assert_includes src, "w-11", "resizable HANDLE_CLS must own a 44px strip"
    assert_includes src, "before:bg-border", "resizable hairline must be drawn via before:"
  end

  def test_carousel_arrow_plate_contrast_bumped
    assert_includes template("carousel/carousel_component.rb.tt"), "bg-surface-raised/95"
  end

  def test_badge_link_and_banner_dismiss_targets
    assert_includes template("badge/badge_component.rb.tt"), "min-h-input",
      "badge link variant must add min-h-input"
    assert_includes template("banner/banner_component.rb.tt"), "min-w-11",
      "banner dismiss button must be 44px"
  end

  def test_modal_controller_neutralizes_scale
    js = File.read(File.join(TEMPLATES, "dialog/modal_controller.js"))

    assert_includes js, 'style.scale = "1"',
      "modal_controller must neutralize the TW4 scale: property"
  end

  # copy composes the 44px cells rather than hand-rolling either control: the value
  # is UI::InputComponent (BASE carries min-h-input) and the
  # trigger is the button cell [:outline, :neutral] (btn-secondary carries the same).
  def test_copy_composes_the_44px_input_and_button_cells
    src = template("copy/copy_component.rb.tt")

    assert_includes src, "UI::InputComponent.new(", "copy VALUE must be UI::InputComponent"
    assert_includes src, "UI::ButtonComponent.new(variant: :outline, tone: :neutral",
      "copy TRIGGER must be the outline/neutral button cell"
  end

  # A link inside a navigation_menu flyout is a NAVIGATION LINK, not the interior
  # of a `role="menuitem"` widget, so 2.5.5 applies to it exactly as it does to
  # the bar's own TRIGGER and LINK_CLS — both of which already carry `h-11`.
  #
  # PANEL_LINK cannot use that fixed height: it stacks a title over an optional
  # description, so the row has to be able to grow. `min-h-input` sets the floor
  # without capping it, and `justify-center` centres single-line content as the
  # row grows to meet it — `items-center` would be the CROSS axis here, since the
  # container is `flex-col`, and would pull a two-line link off its left edge.
  #
  # Scoped to the constant, not the file: asserting the template merely contains
  # "min-h-input" would pass on a floor added to some other element entirely.
  def test_navigation_menu_panel_link_meets_target_size
    src = constant_value(template("navigation_menu/navigation_menu_component.rb.tt"), "PANEL_LINK")

    assert_includes src, "min-h-input", "navigation_menu PANEL_LINK must carry min-h-input (2.5.5)"
    assert_includes src, "justify-center",
      "PANEL_LINK is flex-col, so justify-center is what centres a single-line link"
  end

  def test_mega_menu_links_meet_target_size
    assert_includes constant_value(template("mega_menu/mega_menu_component.rb.tt"), "ITEM_CLS"), "min-h-11"
  end

  private

  # The full right-hand side of a constant assignment, following Ruby's `\`
  # line continuations so a multi-line class string is read whole.
  def constant_value(src, name)
    lines = src.lines
    start = lines.index { |l| l.match?(/^\s*#{name}\s*=/) }
    raise ArgumentError, "#{name} not found" if start.nil?

    taken = [lines[start]]
    taken << lines[start + taken.size] while taken.last.rstrip.end_with?("\\")
    taken.join
  end
end
