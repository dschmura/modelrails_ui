# frozen_string_literal: true

require "render_test_helper"
load_component "metadata_list", "block_value.rb.tt"
load_component "stat", "stat_component.rb.tt"

class StatRenderTest < ViewComponent::TestCase
  def render_stat(value = "1,204", **opts)
    render_inline(UI::StatComponent.new(label: "Sign-ups", **opts)) { value }
  end

  def test_renders_the_label_and_the_value
    render_stat

    assert_selector "[data-slot='stat-label']", exact_text: "Sign-ups"
    assert_selector "[data-slot='stat-value'].tabular-nums", exact_text: "1,204"
  end

  def test_a_number_is_a_value
    render_stat(0)

    assert_selector "[data-slot='stat-value']", exact_text: "0"
  end

  def test_any_other_value_shows_as_text
    {Date.new(2026, 3, 4) => "2026-03-04", :active => "active", false => "false"}.each do |value, text|
      render_stat(value)

      assert_selector "[data-slot='stat-value']", exact_text: text
    end
  end

  def test_a_list_or_a_blank_string_is_not_a_value
    [[], " ", nil].each do |value|
      assert_raises(ArgumentError) { render_stat(value) }
    end
  end

  def test_takes_the_keywords_rails_82_passes
    html = UI::StatComponent.new(label: "Seats").render_in(vc_test_controller.view_context, locals: {}) { 3 }

    assert_includes html, ">3</div>"
  end

  def test_text_is_escaped_and_safe_html_survives
    render_inline(UI::StatComponent.new(label: "<i>a</i>", delta: "<i>b</i>", direction: :up, hint: "<i>c</i>")) { "<i>d</i>" }

    assert_no_selector "i"
    assert_selector "[data-slot='stat-delta']", exact_text: "Up <i>b</i>"

    render_stat("<abbr>4k</abbr>".html_safe)

    assert_selector "[data-slot='stat-value'] > abbr"
  end

  def test_adds_no_heading_to_the_page_outline
    render_stat(delta: "12%", direction: :up, hint: "Since last month")

    assert_no_selector "h1, h2, h3, h4, h5, h6, [role='heading']"
  end

  def test_delta_and_hint_are_absent_by_default
    render_stat

    assert_no_selector "[data-slot='stat-delta']"
    assert_no_selector "[data-slot='stat-hint']"
  end

  def test_hint_renders_when_given
    render_stat(hint: "Since last month")

    assert_selector "[data-slot='stat-hint']", exact_text: "Since last month"
  end

  # --- direction ------------------------------------------------------------

  def test_the_direction_is_a_visible_word
    {up: "Up 12%", down: "Down 12%", flat: "Flat, 12%"}.each do |direction, text|
      render_stat(delta: "12%", direction: direction)

      assert_selector "[data-slot='stat-delta']", exact_text: text
      assert_no_selector "[data-slot='stat-delta'] .sr-only"
    end
  end

  def test_the_arrow_is_decorative_and_differs_by_direction
    paths = %i[up down flat].map do |direction|
      render_stat(delta: "12%", direction: direction)

      assert_selector "[data-slot='stat-delta'] svg[aria-hidden='true']", count: 1
      page.find("svg path")[:d]
    end

    assert_equal paths.uniq, paths
  end

  def test_a_delta_without_a_direction_is_shown_as_given
    render_stat(delta: "12 this week")

    assert_selector "[data-slot='stat-delta']", exact_text: "12 this week"
    assert_no_selector "svg"
  end

  # --- sentiment is separate from direction ---------------------------------

  def test_sentiment_sets_the_color_whatever_the_direction
    colors = {neutral: "text-text-muted", positive: "text-success", negative: "text-danger"}

    %i[up down].each do |direction|
      colors.each do |sentiment, color|
        render_stat(delta: "12%", direction: direction, sentiment: sentiment)

        assert_selector "[data-slot='stat-delta'].#{color}"
      end
    end
  end

  def test_sentiment_is_neutral_by_default
    render_stat(delta: "12%", direction: :up)

    assert_selector "[data-slot='stat-delta'].text-text-muted"
    assert_no_selector "[data-slot='stat-sentiment']"
  end

  def test_good_and_bad_are_read_out_after_the_delta
    {positive: "Up 12% good", negative: "Up 12% bad"}.each do |sentiment, text|
      render_stat(delta: "12%", direction: :up, sentiment: sentiment)

      assert_equal text, page.find("[data-slot='stat-delta']").native.text
      assert_selector "[data-slot='stat-delta'] > .sr-only:last-child", count: 1
    end
  end

  def test_good_and_bad_have_icons_of_different_shapes
    shapes = %i[positive negative].map do |sentiment|
      render_stat(delta: "12%", sentiment: sentiment)

      page.find("svg[data-slot='stat-sentiment'][aria-hidden='true'] path")[:d]
    end

    refute_equal(*shapes)
  end

  # --- fails loud -----------------------------------------------------------

  def test_unknown_options_raise
    [{direction: :sideways}, {sentiment: :great}, {sentiment: nil}].each do |opts|
      error = assert_raises(ArgumentError) { UI::StatComponent.new(label: "Sign-ups", delta: "12%", **opts) }

      assert_match(/#{opts.keys.first}:/, error.message)
    end
  end

  def test_a_direction_without_a_delta_raises
    error = assert_raises(ArgumentError) { UI::StatComponent.new(label: "Sign-ups", direction: :up) }

    assert_match(/delta:/, error.message)
  end

  def test_a_sentiment_without_a_delta_raises
    [nil, ""].each do |delta|
      error = assert_raises(ArgumentError) do
        UI::StatComponent.new(label: "Sign-ups", delta: delta, sentiment: :positive)
      end

      assert_match(/sentiment: needs a delta:/, error.message)
    end
  end

  def test_a_blank_label_raises
    [nil, " "].each do |label|
      error = assert_raises(ArgumentError) { UI::StatComponent.new(label: label) }

      assert_match(/label:/, error.message)
    end
  end

  def test_no_value_raises
    error = assert_raises(ArgumentError) { render_inline(UI::StatComponent.new(label: "Sign-ups")) }

    assert_match(/value/, error.message)
  end

  def test_merges_caller_classes_and_attributes
    render_stat("class" => "p-4", :id => "sign-ups")

    assert_selector "div#sign-ups.p-4.space-y-1"
  end
end
