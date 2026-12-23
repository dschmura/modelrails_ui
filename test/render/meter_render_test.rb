# frozen_string_literal: true

require "render_test_helper"
load_component "meter", "meter_component.rb.tt"

class MeterRenderTest < ViewComponent::TestCase
  def render_meter(value: 72, **opts)
    render_inline(UI::MeterComponent.new(value: value, label: "Storage used", **opts))
  end

  def meter = page.find("[role='meter']")

  def fill_width = page.find("[role='meter'] > div")[:style]

  def test_the_meter_carries_its_values
    render_meter(value: 30, min: 10, max: 50)

    assert_selector "[role='meter'][aria-valuenow='30'][aria-valuemin='10'][aria-valuemax='50']", count: 1
    assert_equal "width: 50.0%", fill_width
  end

  def test_the_visible_label_names_it
    render_meter

    assert_selector "[data-slot='meter-label']", exact_text: "Storage used"
    assert_no_selector ".sr-only"
    assert_equal page.find("[data-slot='meter-label']")[:id], meter["aria-labelledby"]
  end

  def test_two_meters_do_not_share_a_label
    ids = Array.new(2) do
      render_meter
      meter["aria-labelledby"]
    end

    assert_equal ids.uniq, ids
  end

  def test_the_callers_id_makes_the_label_id_stable
    render_meter(id: "storage")

    assert_selector "div#storage #storage-label"
    assert_equal "storage-label", meter["aria-labelledby"]
  end

  def test_a_string_key_id_counts_and_a_blank_one_does_not
    render_meter("id" => "storage")

    assert_selector "div#storage #storage-label"

    render_meter(id: "")

    assert_match(/\Ameter-\h+-label\z/, meter["aria-labelledby"])
    assert_no_selector "[id='']"
  end

  def test_text_is_escaped
    render_inline(UI::MeterComponent.new(value: 1, label: "<i>a</i>", value_text: "<i>b</i>"))

    assert_no_selector "i"
    assert_selector "[role='meter'][aria-valuetext='<i>b</i>']"
  end

  # --- readout --------------------------------------------------------------

  def test_the_readout_is_the_value_with_its_maximum
    render_meter(value: 1200.0, max: 5000)

    assert_selector "[data-slot='meter-readout']", exact_text: "1,200 of 5,000"
    assert_no_selector "[role='meter'][aria-valuetext]"
  end

  def test_value_text_replaces_the_readout_and_is_announced
    render_meter(value_text: "7.2 GB of 10 GB")

    assert_selector "[data-slot='meter-readout']", exact_text: "7.2 GB of 10 GB"
    assert_selector "[role='meter'][aria-valuetext='7.2 GB of 10 GB']"
  end

  def test_numbers_are_rounded_and_never_use_an_exponent
    {
      {value: 0.1 + 0.2, max: 1} => ["0.3", "0.3 of 1"],
      {value: 100 / 3.0} => ["33.33", "33.33 of 100"],
      {value: 0.00002, max: 0.0001} => ["0.00002", "0.00002 of 0.0001"],
      {value: BigDecimal("1234.5"), max: BigDecimal("1e4")} => ["1234.5", "1,234.5 of 10,000"],
      {value: 10**20, max: 10**21} => ["1#{"0" * 20}", "100,000,000,000,000,000,000 of 1,000,000,000,000,000,000,000"]
    }.each do |opts, (now, readout)|
      render_meter(**opts)

      assert_equal now, meter["aria-valuenow"]
      assert_selector "[data-slot='meter-readout']", exact_text: readout
    end
  end

  def test_the_fill_is_exact_at_any_size
    render_meter(value: 0, min: -Float::MAX, max: Float::MAX)

    assert_equal "width: 50.0%", fill_width

    render_meter(value: 10**20 + 1, min: 10**20, max: (10**20 + 2).to_r)

    assert_equal "width: 50.0%", fill_width
  end

  # --- range ----------------------------------------------------------------

  def test_a_value_over_the_range_is_clamped_like_the_fill
    render_meter(value: 150)

    assert_equal "100", meter["aria-valuenow"]
    assert_equal "width: 100.0%", fill_width
    assert_selector "[data-slot='meter-readout']", exact_text: "100 of 100"
  end

  def test_a_value_under_the_range_is_clamped_like_the_fill
    render_meter(value: -5)

    assert_equal "0", meter["aria-valuenow"]
    assert_equal "width: 0.0%", fill_width
  end

  def test_integers_divide_as_fractions_and_decimals_print_plainly
    render_meter(value: 1, max: 3)

    assert_equal "width: 33.33%", fill_width

    render_meter(value: BigDecimal("2.5"), max: 5)

    assert_equal "2.5", meter["aria-valuenow"]
  end

  def test_an_empty_range_raises
    [[10, 10], [20, 10]].each do |min, max|
      error = assert_raises(ArgumentError) { render_meter(min: min, max: max) }

      assert_match(/min: must be less than max:/, error.message)
    end
  end

  def test_values_that_are_not_finite_numbers_raise
    bad_values = [nil, "72", Float::NAN, Float::INFINITY, Complex(1, 0)]

    %i[value min max].each do |option|
      bad_values.each do |bad|
        error = assert_raises(ArgumentError) { render_meter(option => bad) }

        assert_match(/#{option}:/, error.message)
      end
    end
  end

  # --- tone -----------------------------------------------------------------

  def test_each_tone_paints_the_fill_and_its_track
    {neutral: "interactive", info: "info", success: "success", warning: "warning", danger: "danger"}.each do |tone, token|
      render_meter(tone: tone)

      assert_includes meter[:class].split, "bg-#{token}/20"
      assert_includes page.find("[role='meter'] > div")[:class].split, "bg-#{token}"
    end
  end

  def test_the_track_and_fill_have_system_colors_in_forced_colors
    render_meter

    assert_includes meter[:class].split, "forced-colors:border-[CanvasText]"
    assert_includes page.find("[role='meter'] > div")[:class].split, "forced-colors:bg-[Highlight]"
  end

  def test_an_unknown_tone_raises
    [:loud, nil].each do |tone|
      error = assert_raises(ArgumentError) { render_meter(tone: tone) }

      assert_match(/tone:/, error.message)
    end
  end

  def test_a_blank_label_raises
    [nil, " "].each do |label|
      error = assert_raises(ArgumentError) { UI::MeterComponent.new(value: 1, label: label) }

      assert_match(/label:/, error.message)
    end
  end

  def test_merges_caller_classes_and_attributes
    render_meter("class" => "max-w-xs", :data => {role: "quota"})

    assert_selector "div.max-w-xs.space-y-1[data-role='quota'] > [role='meter']"
  end
end
