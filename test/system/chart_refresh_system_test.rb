# frozen_string_literal: true

require "system_test_helper"
load_component "chart", "chart_component.rb.tt"

%w[bar pie].each do |type|
  BrowserHarness.refreshing_scenario("refresh/chart_#{type}", controllers: %w[chart]) do
    view = ActionController::Base.new.view_context
    state = BrowserHarness.server_state.to_h
    series = state.fetch(:series) { {"Revenue" => [100, 200], "Costs" => [80, 140]} }
    stand_in = "data:text/javascript,#{ERB::Util.url_encode(File.read(File.expand_path("chart_js_stand_in.js", __dir__)))}"
    datasets = state.fetch(:datasets) { series.map { |label, data| {label: label, data: data} } }
    chart = UI::ChartComponent.new(type: type, labels: state.fetch(:labels, %w[Jan Feb]), datasets: datasets,
      options: state[:options]).render_in(view)
    view.safe_join([view.tag.script({imports: {"chart.js" => stand_in}}.to_json.html_safe, type: "importmap"), chart])
  end
end

class ChartRefreshSystemTest < BrowserTestCase
  def guarded = ""

  def open_chart(type)
    visit_scenario("refresh/chart_#{type}#{guarded}")
    Timeout.timeout(5) { sleep 0.02 until page.evaluate_script("!!window.drawn") }
  end

  def reduce_motion(value)
    page.driver.browser.page.command("Emulation.setEmulatedMedia", features: [{name: "prefers-reduced-motion", value: value}])
  end

  def shown = page.evaluate_script("window.drawn.shown")

  # As the legend does when someone clicks an entry.
  def hide(call) = page.execute_script("window.drawn.#{call}; window.drawn.update()")

  # A canvas that loses its width is emptied, and is 300 wide.
  def test_a_refresh_with_the_same_numbers_keeps_the_drawing
    open_chart("bar")
    refresh_page

    assert_equal 600, page.evaluate_script("document.querySelector('canvas').width")
    assert_equal({"Revenue" => [100, 200], "Costs" => [80, 140]}, shown)
    assert_no_stimulus_errors
  end

  def test_a_refresh_draws_the_new_numbers
    open_chart("bar")
    refresh_page(series: {"Revenue" => [110, 210], "Tax" => [10, 20]})

    assert_equal({"Revenue" => [110, 210], "Tax" => [10, 20]}, shown)
    refresh_page(series: {"Tax" => [30, 40]})

    assert_equal({"Tax" => [30, 40]}, shown)
    assert_no_stimulus_errors
  end

  # Chart.js draws a series it doesn't know from zero.
  def test_a_new_number_moves_the_drawing_and_does_not_start_it_over
    open_chart("bar")
    refresh_page(series: {"Costs" => [80, 150], "Revenue" => [100, 200], "Tax" => [10, 20]})

    assert_equal [80, 150], shown["Costs"]
    assert_equal ["Tax"], page.evaluate_script("window.drawn.startedOver")
  end

  def test_of_two_series_without_a_name_only_the_hidden_one_stays_hidden
    BrowserHarness.server_state = {datasets: [{data: [1, 2]}, {data: [3, 4]}]}
    open_chart("bar")
    hide("setDatasetVisibility(1, false)")
    refresh_page(datasets: [{data: [5, 6]}, {data: [7, 8]}])

    assert_equal [true, false], page.evaluate_script("[0, 1].map((i) => window.drawn.isDatasetVisible(i))")
  end

  def test_a_series_the_server_no_longer_hides_shows
    BrowserHarness.server_state = {datasets: [{label: "Costs", data: [1, 2], hidden: true}]}
    open_chart("bar")
    refresh_page(datasets: [{label: "Costs", data: [1, 2]}])

    assert_equal({"Costs" => [1, 2]}, shown)
  end

  def test_with_reduce_motion_on_nothing_in_the_drawing_moves
    reduce_motion("reduce")
    open_chart("bar")

    assert_equal 0, page.evaluate_script("window.drawn.options.animation.duration")
    BrowserHarness.server_state = {options: {animation: {duration: 500, delay: 9}, animations: {x: {duration: 500}}}}
    open_chart("bar")

    assert_equal({"animation" => {"duration" => 0, "delay" => 9}, "animations" => {}},
      page.evaluate_script("window.drawn.options").slice("animation", "animations"))
  ensure
    reduce_motion("no-preference")
  end

  def test_with_reduce_motion_on_the_box_with_the_values_does_not_move
    reduce_motion("reduce")
    open_chart("bar")

    assert_equal({"animation" => false}, page.evaluate_script("window.drawn.options.plugins.tooltip"))
    BrowserHarness.server_state = {options: {plugins: {tooltip: false}}}
    open_chart("bar")

    refute page.evaluate_script("window.drawn.options.plugins.tooltip"), "the app turned the box off"
  ensure
    reduce_motion("no-preference")
  end

  def test_with_reduce_motion_on_a_series_with_its_own_animation_does_not_move
    moving = {label: "Costs", data: [1, 2], animation: {duration: 500}, animations: {y: {duration: 500}}}
    reduce_motion("reduce")
    BrowserHarness.server_state = {datasets: [moving]}
    open_chart("bar")

    assert_nil page.evaluate_script("window.drawn.data.datasets[0].animation")
    refresh_page(datasets: [moving.merge(data: [3, 4])])

    assert_equal({"Costs" => [3, 4]}, shown)
    assert_empty page.evaluate_script("Object.keys(window.drawn.data.datasets[0])").grep(/animation/)
  ensure
    reduce_motion("no-preference")
  end

  def test_a_hidden_series_stays_hidden_wherever_it_ends_up
    open_chart("bar")
    hide("setDatasetVisibility(1, false)")
    refresh_page(series: {"Costs" => [90, 150], "Revenue" => [110, 210]})

    assert_equal({"Revenue" => [110, 210]}, shown)
  end

  def test_a_hidden_slice_stays_hidden_wherever_it_ends_up
    open_chart("pie")
    hide("toggleDataVisibility(1)")
    refresh_page(labels: %w[Feb Mar], series: {"Revenue" => [200, 300]})

    assert_equal({"Mar" => [300]}, shown)
  end
end

class ChartRefreshBesideAGuardSystemTest < ChartRefreshSystemTest
  def guarded = "/guarded"
end
