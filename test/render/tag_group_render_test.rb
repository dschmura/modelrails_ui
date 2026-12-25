# frozen_string_literal: true

require "render_test_helper"
load_component "label", "label_component.rb.tt"
load_component "form_field", "form_field_component.rb.tt"
load_component "tag_group", "tag_group_component.rb.tt"

class TagGroupRenderTest < ViewComponent::TestCase
  PEOPLE = {"Ada" => 1, "Grace" => 2}.freeze

  def render_group(people = PEOPLE, empty: nil, **opts)
    render_inline(UI::TagGroupComponent.new(label: "Reviewers", name: "article[reviewer_ids]", **opts)) do |group|
      people.each { |label, value| group.with_item(label: label, value: value) }
      group.with_empty { empty } if empty
    end
  end

  def sent = page.all("input", visible: :all).map { |input| [input[:name], input[:value]] }

  def test_it_is_a_group_named_by_its_visible_label_with_a_real_list
    render_group

    assert_selector "[role=group]#article_reviewer_ids[aria-labelledby=article_reviewer_ids-label]"
    assert_selector "span#article_reviewer_ids-label", text: "Reviewers"
    assert_equal %w[Ada Grace], page.all("ul[role=list] > li").map { |item| item.text.strip }
  end

  def test_a_hidden_label_still_names_the_group
    render_group(label_hidden: true)

    assert_selector "[role=group][aria-label=Reviewers]:not([aria-labelledby])"
    assert_no_text "Reviewers"
  end

  # The blank one is there so that removing every tag isn't read as "no change".
  def test_each_tag_sends_its_value_once
    render_group

    assert_equal [["article[reviewer_ids][]", ""], ["article[reviewer_ids][]", "1"], ["article[reviewer_ids][]", "2"]], sent
  end

  def test_the_blank_value_can_be_left_out
    render_group(name: "topics[]", include_hidden: false)

    assert_equal [["topics[]", "1"], ["topics[]", "2"]], sent
  end

  def test_without_a_name_nothing_is_sent
    render_group(name: nil, id: "reviewers")

    assert_empty sent
    assert_selector "[role=group]#reviewers"
  end

  # An id made from the label would be the same for two groups, and name one after the other.
  def test_without_a_name_or_an_id_it_raises_and_says_what_to_pass
    error = assert_raises(ArgumentError) { render_group(name: nil) }

    assert_includes error.message, "Pass name: or id:"
  end

  def test_names_in_any_alphabet_give_groups_their_own_ids
    ids = %w[担当者 話題].map { |name| render_group(name: name).at_css("[role=group]")[:id] }

    assert_equal %w[担当者 話題], ids
  end

  def test_in_a_form_field_the_hint_and_the_error_describe_the_group
    render_inline(UI::FormFieldComponent.new(label: "Reviewers", hint: "Two at most", error: "Too many", required: true, id: "people")) do |field|
      group = UI::TagGroupComponent.new(label: "Reviewers", name: "reviewers", label_hidden: true, **field.input_attrs)
      vc_test_controller.view_context.render(group) { |tags| tags.with_item(label: "Ada", value: 1) }
    end

    group = page.find("[role=group]#people[aria-invalid=true]")

    assert_equal ["Too many", "Two at most"], group["aria-describedby"].split.map { |id| page.find("##{id}").text }
    assert_nil group["required"] || group["invalid"] || group["describedby"]
  end

  def test_a_tag_can_be_a_link
    render_inline(UI::TagGroupComponent.new(label: "Topics", id: "topics")) { |group| group.with_item(label: "News", value: "news", href: "/news") }

    assert_selector "li a.focus-ring[href='/news']", text: "News"
  end

  def test_with_no_tags_it_says_none
    render_group({})

    assert_text "None"
    assert_no_selector "ul"
  end

  def test_with_no_tags_it_shows_your_own_words
    render_group({}, empty: "Nobody yet")

    assert_text "Nobody yet"
    assert_no_text "None"
  end

  def test_with_tags_the_empty_text_is_hidden
    render_group(empty: "Nobody yet")

    assert_selector "div[hidden]", text: "Nobody yet", visible: :all
  end

  # A page morph matches a tag by its id, so the id can't follow its place in the list.
  def test_a_tag_keeps_its_id_when_another_goes
    render_group
    before = page.find("li", text: "Grace")[:id]
    render_group({"Grace" => 2})

    assert_equal before, page.find("li")[:id]
  end

  def test_your_own_attributes_reach_the_group
    render_group(id: "people", class: "mt-4", data: {slot: "control", test: "x"})

    assert_selector "div#people.mt-4[data-test=x][data-slot=control]"
  end

  def test_a_controller_of_your_own_runs_beside_the_groups
    render_group(data: {"controller" => "auto-submit"})

    assert_selector "[role=group][data-controller='tag-group auto-submit']"
  end

  def test_a_blank_group_label_raises
    error = assert_raises(ArgumentError) { render_group(label: "") }

    assert_includes error.message, "label: can't be blank"
  end

  {"label" => {" " => 1}, "value" => {"Ada" => nil}}.each do |option, people|
    define_method(:"test_a_tag_with_a_blank_#{option}_raises") do
      error = assert_raises(ArgumentError) { render_group(people) }

      assert_includes error.message, "with_item #{option}: can't be blank"
    end
  end

  def test_the_same_value_twice_raises_and_names_it
    error = assert_raises(ArgumentError) { render_group({"Ada" => 1, "Ada again" => "1"}) }

    assert_includes error.message, '"1"'
  end
end
