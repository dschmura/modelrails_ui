# frozen_string_literal: true

require "render_test_helper"
load_component "sparkline", "sparkline_component.rb.tt"

class SparklineRenderTest < ViewComponent::TestCase
  def points_for(values)
    render_inline(UI::SparklineComponent.new(values: values))
    page.find("svg > polyline", visible: :all)[:points].split.map { |pair| pair.split(",").map { |n| Float(n) } }
  end

  def test_draws_a_polyline_in_the_text_color_with_a_steady_stroke
    render_inline(UI::SparklineComponent.new(values: [1, 2, 3]))

    assert_selector "svg > polyline[stroke='currentColor'][fill='none'][vector-effect='non-scaling-stroke']"
    assert_no_selector "script"
  end

  # --- name -----------------------------------------------------------------

  def test_a_label_makes_it_a_named_image
    render_inline(UI::SparklineComponent.new(values: [1, 2], label: "Sign-ups rose this week"))

    assert_selector "svg[role='img'][aria-label='Sign-ups rose this week']"
    assert_no_selector "svg[aria-hidden]"
  end

  def test_without_a_label_it_is_hidden_from_screen_readers
    [nil, "", " "].each do |label|
      render_inline(UI::SparklineComponent.new(values: [1, 2], label: label))

      assert_selector "svg[aria-hidden='true']"
      assert_no_selector "svg[role], svg[aria-label]"
    end
  end

  # --- values ---------------------------------------------------------------

  def test_spreads_the_points_evenly_with_the_highest_at_the_top
    assert_equal [[2.0, 22.0], [50.0, 12.0], [98.0, 2.0]], points_for([0, 5, 10])
  end

  def test_negatives_scale_like_any_other_values
    assert_equal points_for([0, 10, 20]), points_for([-10, 0, 10])
    assert_equal points_for([10, 0]), points_for([-1, -11])
  end

  def test_equal_values_draw_a_flat_line_in_the_middle
    [[7, 7, 7], [0, 0], [-3, -3]].each do |values|
      assert_equal [12.0], points_for(values).map(&:last).uniq
    end
  end

  def test_one_value_draws_a_short_flat_line
    (x1, y1), (x2, y2) = points_for([42])

    assert_equal [12.0, 12.0], [y1, y2]
    assert_operator x2 - x1, :>, 0
    assert_operator x2 - x1, :<, 50
  end

  def test_no_values_draw_nothing_and_do_not_raise
    render_inline(UI::SparklineComponent.new(values: []))

    assert_selector "svg"
    assert_no_selector "svg *", visible: :all
  end

  def test_every_point_is_a_real_number_inside_the_box
    [
      [Float::MAX, -Float::MAX, 0], [Float::MIN, 0.0], [10**400, 1], [0.1, 0.2, 0.3],
      [BigDecimal("1.5"), 2, 3r], [0], [-0.0, 0.0]
    ].each do |values|
      points = points_for(values)

      refute_match(/NaN|Infinity/, page.native.to_html)
      assert(points.all? { |x, y| x.between?(0, 100) && y.between?(0, 24) }, "outside the box: #{points.inspect}")
    end
  end

  def test_values_that_are_not_finite_numbers_raise
    [nil, "3", [1, nil], [1, "2"], [1, Float::NAN], [1, Float::INFINITY], [1, Complex(1, 0)], {a: 1}].each do |values|
      error = assert_raises(ArgumentError) { UI::SparklineComponent.new(values: values) }

      assert_match(/values:/, error.message)
    end
  end

  def test_merges_caller_classes_and_attributes
    render_inline(UI::SparklineComponent.new(values: [1, 2], class: "w-full text-success", id: "trend"))

    assert_selector "svg#trend.w-full.text-success.h-6"
    assert_no_selector "svg.w-24"
  end
end
