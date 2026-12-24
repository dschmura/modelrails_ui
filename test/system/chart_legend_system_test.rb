# frozen_string_literal: true

require "system_test_helper"
load_component "chart", "chart_component.rb.tt"

# Each page's chart. `defaults` is what the app sets for the legend of every chart,
# and `pie_defaults` for that of every pie.
CHART_PAGES = {
  "bar" => {type: :bar},
  "pie" => {type: :pie},
  "one_hidden" => {type: :line, hidden: true},
  "no_options" => {type: :bar, options: nil},
  "legend_true" => {type: :bar, options: {plugins: {legend: true}}},
  "put_below" => {type: :bar, options: {plugins: {legend: {display: true, position: "bottom"}}}},
  "no_legend" => {type: :bar, options: {plugins: {legend: {display: false}}}},
  "on_the_right" => {type: :bar, options: {plugins: {legend: {position: "right"}}}},
  "styled" => {type: :bar, options: {plugins: {legend: {labels: {usePointStyle: true}}}}},
  "off_everywhere" => {type: :bar, defaults: {display: false}},
  "right_everywhere" => {type: :bar, defaults: {position: "right"}},
  "aligned_everywhere" => {type: :bar, defaults: {align: "start"}},
  "titled_everywhere" => {type: :bar, defaults: {title: {text: "Series", display: true}}},
  "styled_on_every_pie" => {type: :pie, pie_defaults: {labels: {padding: 4}}},
  "without_chart_js" => {type: :bar}
}.freeze

CHART_PAGES.each do |name, setup|
  BrowserHarness.refreshing_scenario("chart/#{name}", controllers: %w[chart]) do
    view = ActionController::Base.new.view_context
    revenue = {label: BrowserHarness.server_state.to_h.fetch(:revenue, "Revenue"), data: [100, 200], border_color: "rgb(0, 0, 200)"}
    costs = {label: "Costs", data: [80, 140], hidden: setup[:hidden]} unless BrowserHarness.server_state.to_h[:without_costs]
    chart = UI::ChartComponent.new(type: setup[:type], label: "Quarterly revenue", labels: %w[Jan Feb],
      options: setup.fetch(:options, {}), datasets: [revenue, costs].compact).render_in(view)
    stand_in = "data:text/javascript,#{ERB::Util.url_encode(File.read(File.expand_path("chart_js_stand_in.js", __dir__)))}"
    pin = view.tag.script({imports: {"chart.js" => stand_in}}.to_json.html_safe, type: "importmap") unless name == "without_chart_js"
    defaults = view.tag.script("window.legendDefaults = #{setup[:defaults].to_json}; window.pieLegendDefaults = #{setup[:pie_defaults].to_json}".html_safe)
    view.safe_join([defaults, pin, chart].compact)
  end
end

class ChartLegendSystemTest < BrowserTestCase
  def guarded = ""

  def open_chart(name)
    visit_scenario("chart/#{name}#{guarded}")
    Timeout.timeout(5) { sleep 0.02 until page.evaluate_script("!!window.drawn") }
  end

  # Each legend entry a person can see, and whether it says its series shows.
  def legend = all("button").to_h { |button| [button.text, button["aria-pressed"]] }

  def shown = page.evaluate_script("Object.keys(window.drawn.shown)")

  def drawn_legend? = page.evaluate_script("window.drawn.drawsItsLegend")

  def test_a_series_hides_and_shows_from_the_keyboard
    open_chart("bar")

    assert_equal({"Revenue" => "true", "Costs" => "true"}, legend)
    2.times { press(:Tab) }
    press(:Enter)

    assert_equal ["Revenue"], shown
    assert_equal({"Revenue" => "true", "Costs" => "false"}, legend)
    press(:Space)

    assert_equal %w[Revenue Costs], shown
    assert_equal({"Revenue" => "true", "Costs" => "true"}, legend)
    assert_axe_clean(within: "[data-slot=chart-legend]")
  end

  def test_a_pie_hides_one_of_its_slices
    open_chart("pie")
    click_button("Jan")

    assert_equal ["Feb"], shown
    assert_equal({"Jan" => "false", "Feb" => "true"}, legend)
  end

  def test_a_series_that_starts_hidden_says_so
    open_chart("one_hidden")

    assert_equal({"Revenue" => "true", "Costs" => "false"}, legend)
  end

  def test_the_buttons_stand_in_for_the_drawn_legend
    %w[bar no_options legend_true put_below].each do |name|
      open_chart(name)

      assert_equal %w[Revenue Costs], legend.keys, name
      refute_predicate self, :drawn_legend?, name
    end
  end

  def test_a_legend_set_up_in_a_way_the_buttons_cannot_follow_stays_drawn
    %w[on_the_right styled right_everywhere aligned_everywhere titled_everywhere styled_on_every_pie].each do |name|
      open_chart(name)

      assert_predicate self, :drawn_legend?, name
      assert_empty legend, name
    end
  end

  def test_a_chart_without_a_legend_gets_none
    %w[no_legend off_everywhere].each do |name|
      open_chart(name)

      assert_empty legend, name
      refute_predicate self, :drawn_legend?, name
    end
  end

  def test_the_colours_beside_a_name_are_those_of_its_series
    open_chart("bar")
    swatch = page.evaluate_script(<<~JS)
      (() => {
        const { backgroundColor, borderColor } = document.querySelector("button span").style
        return [backgroundColor, borderColor]
      })()
    JS

    assert_equal ["oklch(0.35 0.2 264)", "rgb(0, 0, 200)"], swatch
  end

  def test_nothing_to_press_when_there_is_no_drawing
    visit_scenario("chart/without_chart_js#{guarded}")
    sleep 0.2 # time for the import to fail

    assert_empty legend
    assert_no_stimulus_errors
  end

  def test_the_legend_still_agrees_with_the_drawing_after_a_refresh
    open_chart("bar")
    click_button("Costs")
    refresh_page(revenue: "Income")

    assert_equal({"Income" => "true", "Costs" => "false"}, legend)
    click_button("Costs")

    assert_equal %w[Income Costs], shown
    assert_no_stimulus_errors
  end

  def test_a_series_a_refresh_takes_away_leaves_the_legend_too
    open_chart("bar")
    refresh_page(without_costs: true)

    assert_equal [["Revenue"], ["Revenue"]], [legend.keys, shown]
    assert_no_stimulus_errors
  end
end

class ChartLegendBesideAGuardSystemTest < ChartLegendSystemTest
  def guarded = "/guarded"
end
