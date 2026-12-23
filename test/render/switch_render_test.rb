# frozen_string_literal: true

require "render_test_helper"
load_component "switch", "switch_component.rb.tt"

class SwitchRenderTest < ViewComponent::TestCase
  def test_renders_a_native_checkbox_with_switch_role
    render_inline(UI::SwitchComponent.new(name: "notifications"))

    assert_selector "input[type='checkbox'][role='switch']"
  end

  # The bug fix: a static aria-checked goes stale on toggle, so it must not exist
  # anywhere — the native checkbox `checked` conveys switch state under role=switch.
  def test_has_no_static_aria_checked_attribute
    render_inline(UI::SwitchComponent.new(name: "notifications", checked: true))

    assert_no_selector "[aria-checked]"
  end

  # STRUCTURAL CASCADE GUARD: the visual track/thumb react to the input via Tailwind
  # `peer-*` utilities, which compile to the subsequent-sibling combinator
  # (`.peer:checked ~ .x`). That only matches LATER SIBLINGS of the input — never
  # descendants of a sibling. So a span MUST appear as a later sibling of the
  # role=switch input, or peer-checked:/peer-focus-visible:/peer-disabled: silently
  # no-op and the switch renders frozen OFF with no focus ring (the bug).
  def test_track_thumb_are_later_siblings_of_the_peer_input
    render_inline(UI::SwitchComponent.new(checked: true))

    assert_selector "input[role='switch'][type='checkbox'] ~ span"
  end

  # The track's disabled fade is a CLASS on the emitted attribute, and it was
  # silently lost: a find/replace remnant ("peer-peer-") sat immediately before
  # it with no trailing space, so Ruby's literal concatenation welded the two
  # into one token and `peer-disabled:opacity-50` stopped existing (#263). The
  # structural tests above could not see it, because they assert what IS there
  # rather than that each class is whole.
  def test_track_keeps_its_disabled_fade_as_its_own_class
    render_inline(UI::SwitchComponent.new(name: "notifications"))

    track = page.find("input[role='switch'] ~ span", match: :first)

    assert_includes track[:class].split(/\s+/), "peer-disabled:opacity-50",
      "the track's disabled fade must be a whole class of its own, not welded to a neighbour"
  end

  def test_checked_sets_native_checked_on_the_input
    render_inline(UI::SwitchComponent.new(name: "notifications", checked: true))

    assert_selector "input[type='checkbox'][role='switch'][checked]"
  end

  def test_unchecked_omits_native_checked
    render_inline(UI::SwitchComponent.new(name: "notifications"))

    assert_no_selector "input[checked]"
  end

  def test_one_label_wraps_the_input_the_track_and_the_text
    render_inline(UI::SwitchComponent.new(name: "notifications", label: "Email notifications"))

    assert_equal ["Email notifications"], page.all("label").map(&:text)
    assert_selector "label input[role='switch'] ~ span"
    assert_no_selector "label[for]"
  end

  def test_a_switch_without_label_text_renders_no_label
    [nil, ""].each do |label|
      render_inline(UI::SwitchComponent.new(name: "notifications", label: label, "aria-label": "Notifications"))

      assert_no_selector "label"
      assert_selector "input[role='switch'][aria-label='Notifications']"
    end
  end

  # AAA 2.5.5: the input is the target, so it is clickable with or without a label.
  def test_the_input_is_a_44px_target
    render_inline(UI::SwitchComponent.new(name: "notifications"))

    assert_selector "input.min-h-input.min-w-11"
  end

  def test_the_callers_class_lands_on_the_outer_element
    render_inline(UI::SwitchComponent.new(name: "notifications", label: "Email notifications", class: "mt-4"))

    assert_selector "label.mt-4"

    render_inline(UI::SwitchComponent.new(name: "notifications", class: "mt-4"))

    assert_selector "div.mt-4"
  end

  def test_disabled_reaches_the_native_input
    render_inline(UI::SwitchComponent.new(name: "notifications", label: "Email notifications", disabled: true))

    assert_selector "input[role='switch'][disabled]"
  end

  def test_invalid_sets_aria_invalid_on_the_input
    render_inline(UI::SwitchComponent.new(name: "notifications", invalid: true))

    assert_selector "input[type='checkbox'][aria-invalid='true']"
  end

  def test_invalid_false_omits_aria_invalid
    render_inline(UI::SwitchComponent.new(name: "notifications"))

    assert_no_selector "input[aria-invalid]"
  end

  # The TRACK carries a peer-aria-invalid danger ring so an invalid switch is
  # visible (the peer input gets aria-invalid; the later-sibling track reacts).
  def test_track_carries_a_peer_aria_invalid_danger_border
    render_inline(UI::SwitchComponent.new(name: "notifications"))

    assert_selector "span.peer-aria-invalid\\:border-danger"
  end

  # Browser test tools treat an opacity of 0 as hidden, so a host's `check "Dark mode"` would find nothing.
  def test_the_input_paints_nothing_but_still_counts_as_visible
    render_inline(UI::SwitchComponent.new(name: "notifications"))
    classes = page.find("input[role='switch']")[:class].split

    assert_empty classes & %w[opacity-0 sr-only invisible hidden]
    assert_empty %w(appearance-none border-0 bg-transparent bg-none shadow-none focus-visible:[outline:2px_solid_transparent]) - classes
  end

  # Forced colors repaints the track and thumb in one color, so each state names its own.
  def test_the_track_names_a_system_color_for_on_and_for_disabled
    track, = part_classes

    assert_includes track, "forced-colors:peer-checked:bg-[Highlight]"
    assert_includes track, "forced-colors:peer-disabled:border-[GrayText]"
    assert_includes track, "forced-colors:peer-checked:peer-disabled:bg-[GrayText]"
  end

  def test_the_thumb_names_a_system_color_that_shows_on_each_track
    _, thumb = part_classes

    assert_includes thumb, "forced-colors:bg-[CanvasText]"
    assert_includes thumb, "forced-colors:peer-checked:bg-[HighlightText]"
  end

  def test_a_disabled_thumb_names_a_system_color_that_shows_on_each_track
    _, thumb = part_classes

    assert_includes thumb, "forced-colors:peer-disabled:bg-[GrayText]"
    assert_includes thumb, "forced-colors:peer-checked:peer-disabled:bg-[Canvas]"
  end

  def test_describedby_sets_aria_describedby_on_the_input
    render_inline(UI::SwitchComponent.new(name: "notifications", describedby: "notify_hint"))

    assert_selector "input[type='checkbox'][aria-describedby='notify_hint']"
  end

  def test_describedby_absent_omits_aria_describedby
    render_inline(UI::SwitchComponent.new(name: "notifications"))

    assert_no_selector "input[aria-describedby]"
  end

  # An empty describedby must not leak aria-describedby="" (present? guard, matching
  # the sibling components).
  def test_describedby_blank_omits_aria_describedby
    render_inline(UI::SwitchComponent.new(name: "notifications", describedby: ""))

    assert_no_selector "input[aria-describedby]"
  end

  # Component attrs win over caller **html_attrs: a caller must not be able to clobber
  # role="switch" or the aria-* the component sets (a11y guarantee, matching select).
  def test_component_attrs_win_over_caller_html_attrs
    render_inline(UI::SwitchComponent.new(name: "notifications", invalid: true, role: "checkbox"))

    assert_selector "input[role='switch']"
    assert_no_selector "input[role='checkbox']"
    assert_selector "input[aria-invalid='true']"
  end

  def test_id_falls_back_when_no_id_or_name_given
    render_inline(UI::SwitchComponent.new)

    assert_selector "input[role='switch'][id^='switch_']"
  end

  private

  def part_classes
    render_inline(UI::SwitchComponent.new(name: "notifications"))

    page.all("input[role='switch'] ~ span").map { |part| part[:class].split }
  end
end
