# frozen_string_literal: true

require "render_test_helper"
load_component "metadata_list", "block_value.rb.tt"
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

  def test_any_other_value_shows_as_text
    {Date.new(2026, 3, 4) => "2026-03-04", :active => "active", true => "true", false => "false", 2.5 => "2.5"}.each do |value, text|
      render_inline(UI::MetadataListComponent.new) { |list| list.with_item(label: "Fact") { value } }

      assert_selector "dd", exact_text: text
    end
  end

  def test_an_erb_block_that_writes_nothing_is_empty
    [
      "<% [].each do |name| %><%= name %><% end %>",
      "<% {}.each do |name, _| %><%= name %><% end %>",
      "<% if false %>Robin<% end %>",
      "<%= nil %>",
      "\n  \n"
    ].each do |body|
      assert_equal "—None", erb_value(body), body
    end
  end

  def test_an_erb_block_shows_only_what_it_wrote
    {
      "<% %w[a b].each do |name| %><%= name %><% end %>" => "ab",
      "<% if true %>Robin<% end %>" => "Robin",
      "Robin<% 3.times { } %>" => "Robin",
      "<%= 0 %>" => "0"
    }.each { |body, text| assert_equal text, erb_value(body), body }
  end

  def test_values_and_labels_are_escaped_and_safe_html_survives
    render_inline(UI::MetadataListComponent.new) do |list|
      list.with_item(label: "<i>Owner</i>") { "<b>Robin</b>" }
      list.with_item(label: "Site") { "<em>example</em>".html_safe }
    end

    assert_no_selector "dt i, dd b"
    assert_selector "dd", exact_text: "<b>Robin</b>"
    assert_selector "dd > em", exact_text: "example"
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

  def test_the_aligned_layout_wraps_by_its_own_width_and_not_the_screens
    render_list(layout: :aligned)

    assert_selector "dl > div.flex.flex-wrap", count: 2
    assert_selector "dl > div > dt.w-32.shrink-0 + dd.grow.basis-40", count: 2
    page.all("dl > div, dl > div > *").each { |part| refute_match(/\b(sm|md|lg):/, part[:class]) }
  end

  def test_only_the_aligned_layout_sizes_its_labels_and_values
    %i[stacked inline].each do |layout|
      render_list(layout: layout)

      assert_no_selector "dt.w-32, dd.basis-40"
    end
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

  def test_an_item_takes_the_keywords_rails_82_passes
    item = UI::MetadataListComponent::ItemComponent.new(label: "Seats")

    assert_includes item.render_in(vc_test_controller.view_context, locals: {}) { 3 }, ">3</dd>"
  end

  def test_string_keys_merge_like_symbols
    render_inline(UI::MetadataListComponent.new("class" => "mt-4")) do |list|
      list.with_item(:label => "Owner", "class" => "border-t") { "Robin" }
    end

    assert_selector "dl.mt-4.grid > div.border-t.space-y-1"
  end

  def test_merges_caller_classes_and_attributes
    render_inline(UI::MetadataListComponent.new(class: "mt-4", id: "facts")) do |list|
      list.with_item(label: "Owner", class: "border-t", data: {role: "owner"}) { "Robin" }
    end

    assert_selector "dl#facts.mt-4.grid > div.border-t[data-role='owner']"
  end

  private

  # The text of the one <dd>, with `body` compiled as a real ERB template.
  def erb_value(body)
    template = "<%= render(UI::MetadataListComponent.new) do |list| %><% list.with_item(label: 'Fact') do %>#{body}<% end %><% end %>"
    Nokogiri::HTML5.fragment(vc_test_controller.view_context.render(inline: template)).at_css("dd").text
  end
end
