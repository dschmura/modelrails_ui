# frozen_string_literal: true

require "render_test_helper"
require "securerandom"
load_component "skeleton", "skeleton_component.rb.tt"
load_component "button", "button_component.rb.tt"
load_component "deferred", "deferred_component.rb.tt"
load_component "hover_card", "hover_card_component.rb.tt"

# STRUCTURE-only render specs. The hover-intent BEHAVIOR (open/close with delay across
# the trigger→card gap, Escape + focus return) is proven by the app 0b browser spec —
# the render harness cannot exercise JS, so here we assert the static scaffolding the
# `floating` controller drives.
class HoverCardRenderTest < ViewComponent::TestCase
  def render_card(**opts)
    render_inline(UI::HoverCardComponent.new(**opts)) do |c|
      c.with_trigger { "@dave" }
      "Profile details"
    end
  end

  def test_wrapper_wires_hover_intent_pointer_actions
    render_card

    assert_selector "span.group[data-controller='floating']" \
                    "[data-action~='mouseenter->floating#hoverOpen']" \
                    "[data-action~='mouseleave->floating#hoverClose']", visible: :all
  end

  def test_wrapper_wires_focus_and_escape_actions
    render_card

    assert_selector "span[data-action~='focusin->floating#hoverOpen']" \
                    "[data-action~='focusout->floating#hoverClose']" \
                    "[data-action~='keydown.esc->floating#hoverEscape']", visible: :all
  end

  def test_card_is_the_panel_target_shown_by_open_state
    render_card

    assert_selector "div[data-floating-target='panel']",
      class: ["invisible", "opacity-0", "group-data-[state=open]:visible", "group-data-[state=open]:opacity-100"],
      visible: :all
  end

  def test_label_sets_role_group_and_aria_label
    render_card(label: "User card")

    assert_selector "div[role='group'][aria-label='User card']", visible: :all
  end

  def test_omits_role_without_a_label
    render_card

    assert_no_selector "div[role='group']", visible: :all
  end

  def test_requires_a_trigger_slot
    error = assert_raises(ArgumentError) { render_inline(UI::HoverCardComponent.new) }
    assert_match(/with_trigger/, error.message)
  end

  def test_src_leaves_the_content_out_of_the_page
    render_inline(UI::HoverCardComponent.new(id: "kim", src: "/kim")) { |c| c.with_trigger { "@kim" } }

    assert_selector "#kim > template[data-floating-target='later']", visible: :all
    assert_no_selector "#kim > :not(template)", visible: :all
  end

  def test_src_needs_an_id
    error = assert_raises(ArgumentError) { UI::HoverCardComponent.new(src: "/kim") }
    assert_match(/id:/, error.message)
  end

  def test_src_takes_no_content_of_its_own
    error = assert_raises(ArgumentError) { render_card(id: "kim", src: "/kim") }
    assert_match(/src:/, error.message)
  end

  def test_corner_placement_maps_to_a_position_area_corner
    render_card(side: :top_right)

    assert_selector "[data-floating-target='panel']",
      class: ["supports-[position-area:bottom]:[position-area:top_right]"], visible: :all
  end

  def test_fail_loud_on_unknown_side
    assert_raises(ArgumentError) { UI::HoverCardComponent.new(side: :diagonal) }
  end

  # A caller's `data:` used to replace the wrapper's whole data hash, taking
  # data-controller with it — the hover card silently stopped working.
  def test_caller_data_does_not_displace_the_controller_wiring
    render_card(data: {testid: "profile-card"})

    assert_selector "[data-controller=floating][data-testid='profile-card']", visible: :all
    assert_selector "[data-controller=floating][data-action*='floating#hoverOpen']", visible: :all
  end
end
