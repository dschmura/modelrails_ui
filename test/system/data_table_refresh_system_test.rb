# frozen_string_literal: true

require "system_test_helper"
load_component "data_table", "data_table_component.rb.tt"

BrowserHarness.refreshing_scenario("refresh/data_table", controllers: %w[data-table]) do
  view = ActionController::Base.new.view_context
  state = {people: %w[Cy Al Bo], sortable: true, per_page: 2}.merge(BrowserHarness.server_state || {})
  UI::DataTableComponent.new(
    caption: "People", per_page: state[:per_page],
    columns: [{key: :name, label: "Name", sortable: state[:sortable]}, {key: :link, label: "Page"}],
    rows: state[:people].map { |name| {name: name, link: view.link_to("Open #{name}", "#")} }
  ).render_in(view)
end

BrowserHarness.refreshing_scenario("refresh/data_table_ties", controllers: %w[data-table]) do
  view = ActionController::Base.new.view_context
  people = BrowserHarness.server_state.to_h.fetch(:people, ["Bo a", "Al b", "Cy b", "Ab a"])
  UI::DataTableComponent.new(
    caption: "People", per_page: 10,
    columns: %i[name status].map { |key| {key: key, label: key.to_s.capitalize, sortable: true} },
    rows: people.map(&:split).map { |name, status| {name: name, status: status} }
  ).render_in(view)
end

class DataTableRefreshSystemTest < BrowserTestCase
  def guarded = ""

  def open_table(**state)
    BrowserHarness.server_state = state
    visit_scenario("refresh/data_table#{guarded}")
  end

  def open_people
    BrowserHarness.server_state = nil
    visit_scenario("refresh/data_table_ties#{guarded}")
    find("th button", text: "Name").click
    find("th button", text: "Status").click
  end

  def names = page.all("tbody tr").map { |row| row.first("td").text }

  def page_label = find("[data-data-table-target=pageLabel]").text

  def sort_state
    page.evaluate_script(<<~JS)
      [document.querySelector("th[aria-sort]")?.getAttribute("aria-sort") ?? "none",
       Array.from(document.querySelectorAll("[data-active]"), (mark) => mark.dataset.active)]
    JS
  end

  def sort_by_name = find("th button").click

  def test_the_sort_and_the_page_stay
    open_table
    sort_by_name
    find("button[aria-label='Next page']").click
    refresh_page

    assert_equal ["Cy"], names
    assert_equal ["ascending", ["asc"]], sort_state
    assert_equal "Page 2 of 2 (3 rows)", page_label
  end

  def test_a_new_row_is_sorted_in
    open_table(per_page: 10)
    sort_by_name
    sort_by_name
    refresh_page(per_page: 10, people: %w[Cy Al Bo Bea])

    assert_equal %w[Cy Bo Bea Al], names
    assert_equal ["descending", ["desc"]], sort_state
  end

  def test_an_unsorted_table_follows_the_server
    open_table
    refresh_page(people: %w[Zed Cy Al])

    assert_equal %w[Zed Cy], names
    assert_equal "Page 1 of 2 (3 rows)", page_label
  end

  def test_the_search_stays_and_filters_the_new_rows
    open_table
    find("input[type=search]").send_keys("b")
    refresh_page(people: %w[Cy Bea Al Bo])

    assert_equal "b", find("input[type=search]").value
    assert_equal %w[Bea Bo], names
    assert_equal "2 results", find("[role=status]", visible: :all).text(:all)
  end

  def test_a_third_click_on_a_column_returns_the_servers_order
    open_table(per_page: 10)
    3.times { sort_by_name }

    assert_equal %w[Cy Al Bo], names
    assert_equal ["none", []], sort_state
  end

  def test_a_second_sort_keeps_the_first_within_ties
    open_people

    assert_equal %w[Ab Bo Al Cy], names
    find("th button", text: "Status").click

    assert_equal %w[Al Cy Ab Bo], names
    find("th button", text: "Status").click

    assert_equal %w[Bo Al Cy Ab], names
  end

  def test_both_sorts_stay_after_a_refresh
    open_people
    refresh_page(people: ["Bo a", "Cy b", "Al b", "Ab a", "Aa b"])

    assert_equal %w[Ab Bo Aa Al Cy], names
  end

  def test_a_page_that_is_gone_becomes_the_last_one
    open_table
    find("button[aria-label='Next page']").click
    refresh_page(people: %w[Cy Al])

    assert_equal %w[Cy Al], names
    assert_equal "Page 1 of 1 (2 rows)", page_label
  end

  def test_a_column_that_can_no_longer_be_sorted_drops_the_sort
    open_table
    sort_by_name
    refresh_page(sortable: false)

    assert_equal %w[Cy Al], names
    assert_equal ["none", []], sort_state
    assert_no_stimulus_errors
  end

  def test_focus_stays_in_the_row_it_was_in
    open_table
    sort_by_name
    page.execute_script(%(Array.from(document.querySelectorAll("a")).find((a) => a.textContent === "Open Bo").focus()))
    refresh_page

    assert_equal "Open Bo", page.evaluate_script("document.activeElement.textContent")
    assert_equal %w[Al Bo], names
  end

  # Writing the same count into a live region again would have it read out again.
  def test_the_count_is_not_announced_again
    open_table
    page.execute_script(<<~JS)
      window.__announcements = 0
      new MutationObserver((records) => { window.__announcements += records.length })
        .observe(document.querySelector("[role=status]"), { childList: true, characterData: true, subtree: true })
    JS
    refresh_page

    assert_equal 0, page.evaluate_script("window.__announcements")
  end
end

class DataTableRefreshBesideAGuardSystemTest < DataTableRefreshSystemTest
  def guarded = "/guarded"
end
