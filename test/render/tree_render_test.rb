# frozen_string_literal: true

require "render_test_helper"
load_component "tree", "tree_component.rb.tt"

class TreeRenderTest < ViewComponent::TestCase
  def render_tree(**opts, &block)
    block ||= lambda do |tree|
      tree.with_item(label: "Guides") do |guides|
        guides.with_item(label: "Install", href: "/install")
        guides.with_item(label: "Deploy") { |deploy| deploy.with_item(label: "Backups") }
      end
      tree.with_item(label: "Contact", href: "/contact", "aria-current": "page")
      nil
    end
    render_inline(UI::TreeComponent.new(label: "Handbook", **opts), &block)
  end

  def item(label) = page.find("[role='treeitem']", exact_text: label)

  def place(label) = %w[aria-level aria-posinset aria-setsize].map { |name| item(label)[name].to_i }

  def test_it_is_a_tree_named_by_its_label
    render_tree

    assert_selector "ul[role='tree'][aria-label='Handbook']", count: 1
  end

  def test_each_item_says_its_level_its_position_and_how_many_are_beside_it
    render_tree

    assert_equal [[1, 1, 2], [1, 2, 2]], [place("Guides"), place("Contact")]
    assert_equal [[2, 1, 2], [2, 2, 2]], [place("Install"), place("Deploy")]
    assert_equal [3, 1, 1], place("Backups")
  end

  def test_an_items_own_items_are_a_group_beside_it
    render_tree

    assert_selector "[role='treeitem'] + ul[role='group'] [role='treeitem']", text: "Backups"
    assert_equal %w[Install Deploy Backups], page.all("li:first-child > ul[role='group'] [role='treeitem']").map(&:text).uniq
  end

  # Without JavaScript nothing could open a closed item, so everything has to be there to read.
  def test_the_server_shows_every_item_and_says_the_parents_are_open
    render_tree

    assert_equal %w[Guides Deploy], page.all("[aria-expanded='true']").map(&:text)
    assert_no_selector "[hidden], [aria-expanded='false']", visible: :all
  end

  def test_only_the_items_the_app_opens_are_marked_to_start_open
    render_tree do |tree|
      tree.with_item(label: "Guides", expanded: true) do |guides|
        guides.with_item(label: "Deploy") { |deploy| deploy.with_item(label: "Backups") }
      end
      nil
    end

    assert_no_selector "[role='treeitem'] + ul[data-start='closed']", text: "Deploy"
    assert_selector "[role='treeitem'] + ul[data-start='closed']", text: "Backups"
  end

  # Pressing its text follows the link, so on the page it leads to its own items are already showing.
  def test_a_link_with_items_starts_open_on_its_own_page_and_the_pages_inside_it
    render_tree do |tree|
      tree.with_item(label: "Own page", href: "/own", aria: {current: "page"}) { |own| own.with_item(label: "Child") }
      tree.with_item(label: "Around it", href: "/around") do |around|
        around.with_item(label: "Between") { |between| between.with_item(label: "Here", "aria-current": "page") }
      end
      tree.with_item(label: "Elsewhere", href: "/else") { |other| other.with_item(label: "Not here", "aria-current": "false") }
      nil
    end

    assert_equal %w[Between Elsewhere], page.all("ul[data-start='closed']").map { |list| list.sibling("[role='treeitem']").text }
  end

  def test_an_item_with_an_address_is_a_link_and_can_be_the_current_page
    render_tree

    assert_equal "/install", item("Install")[:href]
    assert_selector "a[role='treeitem'][aria-current='page']", exact_text: "Contact"
    assert_selector "span[role='treeitem']", exact_text: "Guides"
  end

  def test_only_a_row_that_does_something_reacts_to_the_mouse
    render_tree

    assert_includes item("Install")[:class].split, "hover:bg-surface-sunken"
    refute_includes item("Backups")[:class], " hover:"
  end

  def test_the_ids_are_the_same_every_time_and_never_shared
    twins = lambda do |tree|
      2.times { tree.with_item(label: "Notes") { |notes| notes.with_item(label: "Notes") } }
      nil
    end
    first, second = Array.new(2) do
      render_tree(&twins)
      page.all("[id]").map { |element| element[:id] }
    end

    assert_equal first, second
    assert_equal 5, first.uniq.size
  end

  def test_the_callers_id_is_used_for_the_tree_and_its_items
    render_tree(id: "files")

    assert_selector "ul#files"
    assert page.all("[role='treeitem']").all? { |element| element[:id].start_with?("files-") }
  end

  def test_a_long_name_wraps_instead_of_widening_the_page
    render_tree

    assert_no_selector "[role='treeitem'] > span:last-child:not(.min-w-0.wrap-anywhere)"
  end

  def test_a_tree_with_no_items_renders_nothing
    render_tree { nil }

    assert_no_selector "*"
  end

  def test_a_blank_label_raises
    [UI::TreeComponent, UI::TreeComponent::ItemComponent].each do |component|
      error = assert_raises(ArgumentError) { component.new(label: " ") }

      assert_match(/label: can't be blank/, error.message)
    end
  end

  def test_the_callers_attributes_reach_the_tree_and_the_item
    render_tree(class: "max-w-sm", data: {test: "tree"}) do |tree|
      tree.with_item(label: "Guides", id: "guides", class: "italic", data: {test: "row"})
      nil
    end

    assert_selector "ul.max-w-sm[data-test='tree'] #guides.italic[data-test='row']"
  end

  def test_the_callers_data_runs_beside_the_wiring
    mine = {data: {controller: "shop", action: "shop#save", tree_target: "row"}}
    render_tree(**mine) do |tree|
      tree.with_item(label: "Guides", "data-controller": "shop", "data-tree-target": "row")
      nil
    end
    tree = page.find("[role='tree']")

    assert_equal %w[tree shop], tree["data-controller"].split
    assert_equal %w[keydown->tree#move focusin->tree#remember click->tree#press shop#save], tree["data-action"].split
    assert_selector "[role='treeitem'][data-tree-target='item'][data-controller='shop']"
  end
end
