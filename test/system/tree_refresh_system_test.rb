# frozen_string_literal: true

require "system_test_helper"
load_component "tree", "tree_component.rb.tt"

# The page's items, each with the ones inside it.
TREE_AT_FIRST = {"Guides" => %w[Install Deploy], "People" => %w[Teams], "Contact" => []}.freeze

BrowserHarness.refreshing_scenario("refresh/tree", controllers: %w[tree], modules: %w[keyboard/keyboard_nav]) do
  view = ActionController::Base.new.view_context
  tree = UI::TreeComponent.new(label: "Handbook").render_in(view) do |t|
    (BrowserHarness.server_state || TREE_AT_FIRST).each do |label, inside|
      t.with_item(label: label, expanded: label == "People") do |item|
        inside.each { |name| item.with_item(label: name) }
        nil
      end
    end
    nil
  end
  view.safe_join([view.tag.button("Before"), tree])
end

MAIL_AT_FIRST = [
  ["Inbox (3)", {}, [["Work", {}, [["Invoices", {}, []]]], ["Home", {}, []]]],
  ["Drafts (1)", {id: "drafts"}, [["Letters", {}, []]]],
  ["Sent", {}, []]
].freeze

BrowserHarness.refreshing_scenario("refresh/mail", controllers: %w[tree], modules: %w[keyboard/keyboard_nav]) do
  add = lambda do |parent, items|
    items.each { |label, options, inside| parent.with_item(label: label, **options) { |item| add.call(item, inside) } }
    nil
  end
  items = BrowserHarness.server_state || MAIL_AT_FIRST
  UI::TreeComponent.new(label: "Mail").render_in(ActionController::Base.new.view_context) { |tree| add.call(tree, items) }
end

class TreeRefreshSystemTest < BrowserTestCase
  def guarded = ""

  # Opens Guides, closes People and stops on Deploy.
  def arrange_the_tree
    visit_scenario("refresh/tree#{guarded}")
    find("[role=tree] [tabindex='0']")
    row("People").click
    row("Guides").click
    press(:Down)
    press(:Down)
  end

  def row(text) = find("[role=treeitem]", exact_text: text)

  def rows = all("[role=treeitem]").map(&:text)

  def focused = page.evaluate_script("document.activeElement.textContent.trim()")

  def stops = all("[role=treeitem][tabindex='0']", visible: :all).map(&:text)

  def test_a_refresh_keeps_what_is_open_and_where_you_are
    arrange_the_tree
    refresh_page

    assert_equal %w[Guides Install Deploy People Contact], rows
    assert_equal %w[true false], all("[aria-expanded]").map { |item| item["aria-expanded"] }
    assert_equal ["Deploy", %w[Deploy]], [focused, stops]
    assert_no_selector "[data-start]", visible: :all
  end

  def test_what_is_open_follows_its_item_when_others_arrive_before_it
    arrange_the_tree
    refresh_page({"Archive" => %w[Minutes]}.merge(TREE_AT_FIRST).merge("Guides" => %w[Basics Install Deploy]))

    assert_equal %w[Archive Guides Basics Install Deploy People Contact], rows
    assert_equal ["Deploy", %w[Deploy]], [focused, stops]
    press(:Up)
    press(:Up)

    assert_equal "Basics", focused
  end

  # Each item that holds others: its label, what it says, and whether its list shows.
  def parents
    all("[aria-expanded]").map { |row| [row.text, row["aria-expanded"], row.sibling("ul", visible: :all).visible?] }
  end

  def open_mail(*labels)
    visit_scenario("refresh/mail#{guarded}")
    find("[role=tree] [tabindex='0']")
    labels.each { |label| row(label).click }
  end

  def mail(inbox: "Inbox (4)", **options)
    [[inbox, options, MAIL_AT_FIRST.dig(0, 2)], *MAIL_AT_FIRST.drop(1)]
  end

  def test_a_closed_item_stays_closed_when_its_label_changes
    open_mail
    refresh_page(mail)

    assert_equal [["Inbox (4)", "false", false], ["Drafts (1)", "false", false]], parents
    row("Inbox (4)").click

    assert_text "Work"
  end

  def test_an_open_item_stays_open_when_its_label_changes_and_so_do_the_items_inside
    open_mail("Inbox (3)", "Work")
    refresh_page(mail)

    assert_equal [["Inbox (4)", "true", true], ["Work", "true", true], ["Drafts (1)", "false", false]], parents
    assert_equal ["Work", %w[Work]], [focused, stops]
  end

  def test_you_stay_on_the_row_whose_label_changes
    open_mail("Inbox (3)")
    refresh_page([["Archive", {}, [["Old", {}, []]]], *mail])

    assert_equal [["Archive", "false", false], ["Inbox (4)", "true", true], ["Work", "false", false], ["Drafts (1)", "false", false]], parents
    assert_equal ["Inbox (4)", ["Inbox (4)"]], [focused, stops]
  end

  def test_an_item_that_becomes_a_link_stays_as_it_was
    open_mail("Drafts (1)")
    refresh_page(mail(inbox: "Inbox (3)", href: "#inbox"))

    assert_equal [["Inbox (3)", "false", false], ["Drafts (1)", "true", true]], parents
    refresh_page(MAIL_AT_FIRST.map { |label, _, inside| [label, {href: "#mail"}, inside] })

    assert_equal [["Inbox (3)", "false", false], ["Drafts (1)", "true", true]], parents
    assert_equal ["Drafts (1)", ["Drafts (1)"]], [focused, stops]
  end

  def test_an_item_with_its_own_id_can_move_and_change_its_label
    open_mail("Drafts (1)")
    refresh_page([["Drafts (2)", {id: "drafts"}, [["Letters", {}, []]]], *mail.values_at(0, 2)])

    assert_equal [["Drafts (2)", "true", true], ["Inbox (4)", "false", false]], parents
    assert_equal ["Drafts (2)", ["Drafts (2)"]], [focused, stops]
  end

  def test_items_with_new_labels_in_the_same_places_stay_as_they_were
    arrange_the_tree
    refresh_page({"Manuals" => %w[Install Ship], "Staff" => %w[Teams], "Contact" => []})

    assert_equal [["Manuals", "true", true], ["Staff", "false", false]], parents
    assert_equal ["Ship", %w[Ship]], [focused, stops]
  end

  def test_a_new_item_does_not_take_the_place_of_one_that_went
    arrange_the_tree
    refresh_page({"People" => %w[Teams], "Contact" => [], "Rooms" => %w[Hall], "Plans" => %w[Roof]})

    assert_equal [["People", "false", false], ["Rooms", "false", false], ["Plans", "false", false]], parents
    assert_equal %w[People], stops
  end

  def test_removing_the_row_with_the_stop_leaves_one
    arrange_the_tree
    refresh_page(TREE_AT_FIRST.merge("Guides" => %w[Install]))

    assert_equal %w[Guides], stops
  end

  def test_an_item_that_gets_its_first_items_starts_closed_and_can_be_opened
    arrange_the_tree
    refresh_page(TREE_AT_FIRST.merge("Contact" => %w[Phone]))

    assert_equal %w[Guides Install Deploy People Contact], rows
    row("Contact").click

    assert_text "Phone"
    refresh_page(TREE_AT_FIRST)

    assert_no_text "Phone"
    assert_nil row("Contact")["aria-expanded"]
    assert_no_stimulus_errors
  end

  def test_the_back_button_brings_back_what_was_open
    arrange_the_tree
    leave_and_come_back

    assert_equal %w[Guides Install Deploy People Contact], rows
    assert_equal %w[Deploy], stops
    row("People").click

    assert_text "Teams"
  end
end

class TreeRefreshBesideAGuardSystemTest < TreeRefreshSystemTest
  def guarded = "/guarded"
end
