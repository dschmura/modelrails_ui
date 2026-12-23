# frozen_string_literal: true

require "render_test_helper"
load_component "metadata_list", "metadata_list_component.rb.tt"

class MetadataListRenderTest < ViewComponent::TestCase
  def render_list(**opts)
    render_inline(UI::MetadataListComponent.new(**opts)) do |list|
      list.with_item(label: "Owner") { "Robin Example" }
      list.with_item(label: "Closed on") { "" }
    end
  end

  def test_each_pair_is_a_div_with_a_term_and_a_value
    render_list

    assert_selector "dl > div", count: 2
    assert_selector "dl > div > dt:first-child", exact_text: "Owner"
    assert_selector "dl > div > dt + dd", exact_text: "Robin Example"
  end

  # --- empty values ---------------------------------------------------------

  def test_an_empty_value_shows_a_dash_that_reads_as_none
    render_list

    assert_selector "dl > div:last-child > dd > span[aria-hidden='true']", exact_text: "—"
    assert_selector "dl > div:last-child > dd > span.sr-only", exact_text: "None"
    assert_no_selector "dl > div:first-child > dd > span"
  end

  def test_a_missing_or_blank_block_is_an_empty_value
    render_inline(UI::MetadataListComponent.new) do |list|
      list.with_item(label: "Closed on")
      list.with_item(label: "Reviewer") { " \n " }
      list.with_item(label: "Team") { nil }
    end

    assert_selector "dd > span.sr-only", exact_text: "None", count: 3
  end

  def test_a_number_is_a_value_and_zero_is_not_empty
    render_inline(UI::MetadataListComponent.new) do |list|
      list.with_item(label: "Seats") { 0 }
    end

    assert_selector "dd", exact_text: "0"
  end

  # --- layout ---------------------------------------------------------------

  def test_every_column_count_is_one_column_on_a_phone
    {1 => [], 2 => %w[sm:grid-cols-2], 3 => %w[sm:grid-cols-2 lg:grid-cols-3]}.each do |columns, wider|
      render_list(columns: columns)
      classes = page.find("dl")[:class].split

      assert_includes classes, "grid-cols-1"
      assert_equal wider, classes.grep(/:grid-cols-/)
    end
  end

  def test_stacked_and_inline_layouts_differ
    render_list(layout: :inline)

    assert_selector "dl > div.flex.flex-wrap", count: 2

    render_list(layout: :stacked)

    assert_no_selector "dl > div.flex"
  end

  # --- fails loud -----------------------------------------------------------

  def test_unknown_options_raise
    [{columns: 4}, {columns: nil}, {layout: :sideways}, {layout: nil}].each do |opts|
      error = assert_raises(ArgumentError) { UI::MetadataListComponent.new(**opts) }

      assert_match(/#{opts.keys.first}:/, error.message)
    end
  end

  def test_a_list_with_no_items_raises
    error = assert_raises(ArgumentError) { render_inline(UI::MetadataListComponent.new) }

    assert_match(/at least one item/, error.message)
  end

  def test_a_blank_label_raises
    error = assert_raises(ArgumentError) do
      render_inline(UI::MetadataListComponent.new) { |list| list.with_item(label: " ") { "Robin" } }
    end

    assert_match(/label:/, error.message)
  end

  def test_merges_caller_classes_and_attributes
    render_inline(UI::MetadataListComponent.new(class: "mt-4", id: "facts")) do |list|
      list.with_item(label: "Owner", class: "border-t", data: {role: "owner"}) { "Robin" }
    end

    assert_selector "dl#facts.mt-4.grid > div.border-t[data-role='owner']"
  end
end
