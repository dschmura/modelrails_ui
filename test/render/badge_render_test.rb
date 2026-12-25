# frozen_string_literal: true

require "render_test_helper"
load_component "badge", "badge_component.rb.tt"

class BadgeRenderTest < ViewComponent::TestCase
  def test_default_renders_span_with_label
    render_inline(UI::BadgeComponent.new("New"))

    assert_selector "span", text: "New"
  end

  # AAA semantic tokens (the design-token guarantee), not raw Tailwind:
  def test_default_renders_with_aaa_tokens
    render_inline(UI::BadgeComponent.new("New"))

    assert_selector "span.bg-interactive"
    assert_selector "span.text-text-on-interactive"
  end

  {
    default: "variant: :solid, tone: :primary",
    secondary: "variant: :soft, tone: :primary",
    info: "variant: :soft, tone: :info",
    success: "variant: :soft, tone: :success",
    warning: "variant: :soft, tone: :warning",
    danger: "variant: :soft, tone: :danger",
    destructive: "variant: :soft, tone: :danger",
    outline: "variant: :outline, tone: :neutral",
    ghost: "variant: :ghost, tone: :neutral"
  }.each do |old, replacement|
    define_method("test_the_old_name_#{old}_raises_and_names_its_replacement") do
      error = assert_raises(ArgumentError) { UI::BadgeComponent.new("X", variant: old) }

      assert_equal "badge: use #{replacement} instead of variant: :#{old}", error.message
    end
  end

  def test_an_old_name_raises_in_production_too
    as_production do
      assert_raises(ArgumentError) { UI::BadgeComponent.new("X", variant: "danger") }
    end
  end

  def test_link_alone_is_still_a_link_styled_badge
    render_inline(UI::BadgeComponent.new("X", variant: :link))

    assert_selector "span[data-variant='link'][data-tone='primary']"
  end

  # It used to show as `:neutral`. Falling back to a filled badge would be a silent change.
  def test_a_shape_with_a_tone_it_never_had_raises_in_production_too
    as_production do
      error = assert_raises(ArgumentError) { UI::BadgeComponent.new("X", variant: :outline, tone: :danger) }

      assert_equal "badge: use variant: :outline, tone: :neutral instead of variant: :outline, tone: :danger", error.message
    end
  end

  # The canonical `danger` signal uses the TINTED treatment (soft danger-surface +
  # saturated text-danger + danger-border), not a solid fill. Never raw palette /
  # text-white. No focus-ring here — a span is not focusable (#147); see
  # test_span_badge_carries_no_focus_ring_or_invalid_ring below.
  def test_danger_uses_tinted_surface
    render_inline(UI::BadgeComponent.new("Error", variant: :soft, tone: :danger))

    assert_selector "span.bg-danger-surface.text-danger.border-danger-border"
    refute_selector "span.text-white"
  end

  # Tinted signal chips (only AAA semantic tokens, never raw palette): soft *-surface
  # background + saturated text-<level> + *-border, matching the alert + toast cards.
  def test_info_uses_tinted_surface
    render_inline(UI::BadgeComponent.new("Note", variant: :soft, tone: :info))

    assert_selector "span.bg-info-surface.text-info.border-info-border"
    refute_selector "span.text-white"
  end

  def test_success_uses_tinted_surface
    render_inline(UI::BadgeComponent.new("Done", variant: :soft, tone: :success))

    assert_selector "span.bg-success-surface.text-success.border-success-border"
    refute_selector "span.text-white"
  end

  # warning is tinted (soft amber surface + dark amber text), NOT a solid bg-warning
  # fill (amber-900 = a dark brown chip) and NOT text-text-heading (low-contrast).
  def test_warning_uses_tinted_surface
    render_inline(UI::BadgeComponent.new("Careful", variant: :soft, tone: :warning))

    assert_selector "span.bg-warning-surface.text-warning.border-warning-border"
    refute_selector "span.text-text-heading"
  end

  def test_two_axis_soft_info_renders_info_chip
    render_inline(UI::BadgeComponent.new("Note", variant: :soft, tone: :info))

    assert_selector "span.bg-info-surface.text-info.border-info-border"
  end

  def test_two_axis_ghost_neutral_renders_ghost
    render_inline(UI::BadgeComponent.new("Quiet", variant: :ghost, tone: :neutral))

    assert_selector "span.\\[a\\&\\]\\:hover\\:bg-surface-sunken"
    assert_selector "span.\\[a\\&\\]\\:hover\\:text-text-heading"
  end

  # UNPROVEN cell for badge: there's no solid-danger chip (badge danger is the soft
  # tinted treatment). The AAA combo-guard must raise in dev for an untested pairing.
  def test_solid_danger_unproven_raises
    assert_raises(ArgumentError) do
      render_inline(UI::BadgeComponent.new("X", variant: :solid, tone: :danger))
    end
  end

  def test_href_renders_anchor
    render_inline(UI::BadgeComponent.new("Docs", href: "/docs"))

    assert_selector "a[href='/docs']", text: "Docs"
  end

  def test_unknown_variant_raises
    assert_raises(ArgumentError) do
      render_inline(UI::BadgeComponent.new("X", variant: :bogus))
    end
  end

  # BASE hygiene (#147): a span is not focusable and must not carry focus-ring
  # or the aria-invalid box-shadow ring (both are agent-rules violations —
  # forced-colors/overflow failure modes; focus-ring belongs only on focusables).
  def test_span_badge_carries_no_focus_ring_or_invalid_ring
    render_inline(UI::BadgeComponent.new("Draft", variant: :soft, tone: :success))

    refute_selector "span.focus-ring"
    refute_selector "span[class*='aria-invalid:ring']"
  end

  # Link badges (href:) ARE focusable, so they keep focus-ring explicitly via
  # the href branch's @extra_class, alongside the existing min-h-input target size.
  def test_link_badge_carries_focus_ring
    render_inline(UI::BadgeComponent.new("Docs", variant: :soft, tone: :success, href: "/docs"))

    assert_selector "a.focus-ring.min-h-input"
  end

  # Contract hooks (#149): every badge emits data-variant/data-tone reflecting the
  # axes it was given, so host specs can assert on the two-axis contract instead of
  # reaching into private class internals.
  def test_badge_emits_variant_and_tone_hooks
    render_inline(UI::BadgeComponent.new("Active", variant: :soft, tone: :success))

    assert_selector "span[data-variant='soft'][data-tone='success']"
  end

  def test_link_badge_emits_hooks_too
    render_inline(UI::BadgeComponent.new("Docs", variant: :soft, tone: :success, href: "/docs"))

    assert_selector "a[data-variant='soft'][data-tone='success']"
  end

  # The 10th cell (#146): a muted chip for draft-style pills, distinct from the
  # signal-tinted soft chips — no colored border/text, just surface + muted text,
  # with the same [:ghost, :neutral] hover-to-heading precedent.
  def test_soft_neutral_cell_renders_muted_chip
    render_inline(UI::BadgeComponent.new("Draft", variant: :soft, tone: :neutral))

    assert_selector "span.bg-surface.text-text-muted.border-border[data-variant='soft'][data-tone='neutral']"
  end
end
