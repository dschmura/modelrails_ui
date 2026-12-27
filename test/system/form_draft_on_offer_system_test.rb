# frozen_string_literal: true

require "system_test_helper"
require "base64"

BrowserHarness.refreshing_scenario("form_draft/on_offer", controllers: %w[form-draft]) do
  <<~HTML
    <meta name="form-draft-scope" content="digest">
    <meta name="form-draft-key" content="#{Base64.strict_encode64("\x00" * 32)}">
    <form id="article" data-controller="form-draft"
          data-action="input->form-draft#save turbo:submit-end->form-draft#submitEnd">
      <div data-form-draft-target="notice" hidden>
        <button type="button" data-action="form-draft#recover">Recover draft</button>
        <button type="button" data-action="form-draft#discard">Discard draft</button>
      </div>
      <label>Title <input name="title"></label>
    </form>
  HTML
end

class FormDraftOnOfferSystemTest < BrowserTestCase
  def guarded = ""

  def stored = page.evaluate_script("localStorage.getItem(Object.keys(localStorage).find((key) => key.startsWith('draft:')) ?? '')")

  def wait_until_stored = Timeout.timeout(5) { sleep 0.02 until stored }

  # Past the 300ms wait before a draft is written, and the writing.
  def settle = sleep(0.6)

  def come_back
    visit_scenario("form_draft/on_offer#{guarded}")
    find_button "Recover draft"
  end

  def come_back_to_a_draft
    visit_scenario("form_draft/on_offer#{guarded}")
    fill_in "Title", with: "Half a thought"
    wait_until_stored
    come_back
  end

  def assert_recovers(words)
    click_button "Recover draft"

    assert_field "Title", with: words
  end

  def test_typing_leaves_the_draft_as_it_was
    come_back_to_a_draft
    fill_in "Title", with: "Something else"
    settle

    assert_recovers "Half a thought"
  end

  def test_typing_and_leaving_the_page_leaves_the_draft_as_it_was
    come_back_to_a_draft
    fill_in "Title", with: "Something else"
    page.execute_script("Turbo.visit('/elsewhere')")

    assert_text "Another page"
    come_back

    assert_recovers "Half a thought"
  end

  def test_discard_starts_backing_up_what_was_typed_meanwhile
    come_back_to_a_draft
    fill_in "Title", with: "Something else"
    settle
    click_button "Discard draft"
    wait_until_stored
    come_back

    assert_recovers "Something else"
  end

  def test_discard_with_nothing_typed_leaves_nothing_stored
    come_back_to_a_draft
    click_button "Discard draft"
    settle

    assert_nil stored
  end

  def test_a_form_the_server_refuses_offers_the_draft_again
    come_back_to_a_draft
    page.execute_script(<<~JS)
      document.querySelector("#article").dispatchEvent(new CustomEvent("turbo:submit-end", { detail: { success: false } }))
    JS
    come_back

    assert_recovers "Half a thought"
  end

  def test_a_refresh_that_empties_the_form_still_offers_the_draft
    come_back_to_a_draft
    fill_in "Title", with: "Something else"
    refresh_page

    assert_recovers "Half a thought"
  end

  def test_a_refresh_that_keeps_the_form_goes_on_backing_it_up
    visit_scenario("form_draft/on_offer#{guarded}")
    keep_the_form_through_a_refresh
    fill_in "Title", with: "First"
    wait_until_stored
    refresh_page
    settle

    assert_no_button "Recover draft"
    fill_in "Title", with: "Second"
    settle
    come_back

    assert_recovers "Second"
  end

  def test_a_refresh_that_keeps_the_form_keeps_the_draft_on_offer
    come_back_to_a_draft
    keep_the_form_through_a_refresh
    fill_in "Title", with: "Something else"
    refresh_page
    fill_in "Title", with: "Something else again"
    settle

    assert_recovers "Half a thought"
  end

  def keep_the_form_through_a_refresh
    page.execute_script(<<~JS)
      document.addEventListener("turbo:before-morph-element", (event) => {
        if (event.target.id === "article") event.preventDefault()
      })
    JS
  end
end

class FormDraftOnOfferBesideAGuardSystemTest < FormDraftOnOfferSystemTest
  def guarded = "/guarded"
end
