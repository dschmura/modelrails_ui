# frozen_string_literal: true

require "system_test_helper"
load_component "tag_group", "tag_group_component.rb.tt"

BrowserHarness.refreshing_scenario("refresh/tag_group", controllers: %w[tag-group]) do
  view = ActionController::Base.new.view_context
  state = {people: %w[Ada Grace Joan]}.merge(BrowserHarness.server_state || {})
  sleep state[:slow] if state[:slow]
  group = UI::TagGroupComponent.new(label: "Reviewers", name: "reviewers").render_in(view) do |tags|
    state[:people].each { |person| tags.with_item(label: person, value: person.downcase) }
  end
  view.tag.form(view.safe_join([group, view.tag.button("Save")]), action: "/save/#{state[:path]}", method: "post")
end

# A page that refreshes itself after someone removed a tag and before they saved.
class TagGroupRefreshSystemTest < BrowserTestCase
  def guarded = ""

  def open_page(**state)
    BrowserHarness.server_state = {path: "refresh/tag_group#{guarded}", **state}
    visit_scenario("refresh/tag_group#{guarded}")
  end

  def refresh(**state) = refresh_page(BrowserHarness.server_state.merge(state))

  def remove(name)
    find("button[aria-label='Remove #{name}']").execute_script("this.focus()")
    press(:Enter)

    assert_no_selector "li", text: name
  end

  def tags = all("li", minimum: 0).map(&:text)

  def sent = page.evaluate_script("new FormData(document.querySelector('form')).getAll('reviewers[]')")

  def focused = page.evaluate_script("document.activeElement.ariaLabel ?? document.activeElement.role")

  def test_a_removed_tag_stays_removed_and_focus_stays_put
    open_page
    remove "Ada"
    2.times { refresh }

    assert_equal [%w[Grace Joan], ["", "grace", "joan"], "Remove Grace"], [tags, sent, focused]
    press(:Enter)

    assert_no_selector "li", text: "Grace"
    assert_equal %w[Joan], tags
    assert_no_stimulus_errors
  end

  def test_a_tag_someone_else_added_shows_with_its_button
    open_page
    remove "Ada"
    refresh(people: %w[Ada Grace Joan Mary])

    assert_equal %w[Grace Joan Mary], tags
    assert_selector "li button", count: 3
  end

  def test_a_group_emptied_by_hand_stays_empty
    open_page(people: %w[Ada])
    remove "Ada"
    refresh

    assert_no_selector "ul"
    assert_text "None"
    assert_equal "group", focused
  end

  def test_an_empty_group_shows_the_tags_it_gets
    open_page(people: [])
    refresh(people: %w[Ada])

    assert_no_text "None"
    assert_equal %w[Ada], tags
  end

  # Writing the same words again would have them read out again.
  def test_the_removal_is_not_announced_again
    open_page
    remove "Ada"
    page.execute_script(<<~JS)
      window.__announcements = 0
      new MutationObserver((records) => { window.__announcements += records.length })
        .observe(document.querySelector("[role=status]"), { childList: true, characterData: true, subtree: true })
    JS
    refresh

    assert_equal 0, page.evaluate_script("window.__announcements")
  end

  def test_once_the_server_has_let_go_of_a_tag_it_can_send_it_again
    open_page
    remove "Ada"
    refresh(people: %w[Grace])
    refresh(people: %w[Ada Grace])

    assert_equal %w[Ada Grace], tags
  end

  # Here the server refused the change, and says so by sending the tag again.
  def test_after_a_save_the_tags_follow_the_server
    open_page
    remove "Ada"
    expect_a_morph
    click_button "Save"
    wait_for_the_morph

    assert_equal %w[Ada Grace Joan], tags
  end

  # The form was sent with Grace in it, so the server keeps her and still sends her.
  def test_a_tag_removed_while_the_form_is_saving_stays_removed
    open_page
    remove "Ada"
    BrowserHarness.server_state = BrowserHarness.server_state.merge(people: %w[Grace Joan], slow: 0.5)
    expect_a_morph
    click_button "Save"

    assert_selector "form[aria-busy]"
    remove "Grace"
    wait_for_the_morph

    assert_equal [%w[Joan], ["", "joan"]], [tags, sent]
    refresh(people: %w[Ada Grace Joan], slow: nil)

    assert_equal %w[Ada Joan], tags
  end

  # The refused form comes back without Ada, as it was sent. The server still has her.
  def test_a_removed_tag_stays_removed_when_the_save_was_refused
    open_page
    remove "Ada"
    save(people: %w[Grace Joan], refuse: true)

    assert_equal %w[Grace Joan], tags
    refresh(people: %w[Ada Grace Joan], refuse: nil)

    assert_equal [%w[Grace Joan], ["", "grace", "joan"]], [tags, sent]
    save(people: %w[Grace Joan])
    refresh(people: %w[Ada Grace Joan])

    assert_equal %w[Ada Grace Joan], tags
  end

  # Turbo drops the save's answer when a refresh starts, but the server has stored it.
  def test_a_tag_that_was_added_back_shows_after_a_refresh_cut_the_save_short
    open_page
    remove "Ada"
    BrowserHarness.server_state = BrowserHarness.server_state.merge(people: %w[Grace Joan], slow: 0.5)
    click_button "Save"

    assert_selector "form[aria-busy]"
    refresh(slow: nil)

    assert_equal %w[Grace Joan], tags
    refresh(people: %w[Ada Grace Joan])

    assert_equal %w[Ada Grace Joan], tags
  end

  def save(**state)
    BrowserHarness.server_state = BrowserHarness.server_state.merge(state)
    expect_a_morph
    click_button "Save"
    wait_for_the_morph
  end

  def test_a_removed_tag_stays_removed_after_the_back_button_and_a_refresh
    open_page
    remove "Ada"
    leave_and_come_back

    assert_equal %w[Grace Joan], tags
    assert_equal "", find("[role=status]", visible: :all).text(:all)
    refresh

    assert_equal %w[Grace Joan], tags
  end
end

class TagGroupRefreshBesideAGuardSystemTest < TagGroupRefreshSystemTest
  def guarded = "/guarded"
end
